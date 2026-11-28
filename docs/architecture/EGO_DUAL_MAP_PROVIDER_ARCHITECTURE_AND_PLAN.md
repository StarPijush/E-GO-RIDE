# E-GO dual map-provider architecture and implementation plan — superseded

> **Superseded by the owner’s 2026-11-26 decision:** E-GO will use Mapbox only. Do not implement Google Maps or runtime provider switching. See [EGO_MAPBOX_ONLY_IMPLEMENTATION_PLAN_2026-11-26.md](EGO_MAPBOX_ONLY_IMPLEMENTATION_PLAN_2026-11-26.md) for the current proposal.

**Status:** Proposed for owner review  
**Date:** 2026-11-26  
**Scope:** Google Maps and Mapbox ecosystems, switchable by configuration  
**Implementation:** Not started; this document is the approval artifact

## 1. Objective and operating rule

E-GO will contain two complete, independently configurable mapping ecosystems:

1. **Google:** Google Maps renderer, Places, Routes, and Geocoding.
2. **Mapbox:** Mapbox renderer, compatible search/geocoding, and compatible routing.

One ecosystem is active for a booking session. The selected ecosystem owns the renderer, search results, place details, route geometry, and reverse-geocoding result for that session. Google data is never rendered on Mapbox, and Mapbox data is never rendered on Google Maps. No provider fallback or result blending crosses ecosystems.

The API, normalized E-GO domain models, pricing policy, ride lifecycle, dispatch, GPS ingestion, Redis, realtime delivery, and PostGIS remain provider-independent.

## 2. Proposed component architecture

```mermaid
flowchart LR
  subgraph Clients[Passenger, Rider, Admin and Web clients]
    CFG[GET active maps config]
    PM[Client Maps Facade]
    GM[Google renderer and Google result UI]
    MB[Mapbox renderer and Mapbox result UI]
    GPS[OS GPS services]
    PM --> GM
    PM --> MB
  end

  CFG --> API[Go Maps API]
  PM -->|search, details, reverse, route| API
  GPS -->|authenticated location fixes| API

  subgraph Manager[Go Map Provider Manager]
    MGR[Active ecosystem selector]
    GI[Google provider bundle]
    MI[Mapbox provider bundle]
    MGR --> GI
    MGR --> MI
  end
  API --> MGR
  GI --> G[Google Places, Routes, Geocoding]
  MI --> B[Mapbox Search/Geocoding, Directions]

  API --> CORE[Provider-neutral ride, pricing and dispatch services]
  CORE --> DB[(PostgreSQL + PostGIS)]
  CORE --> R[(Redis)]
  CORE --> RT[Authorized realtime gateway]
  RT --> Clients
```

### Backend boundary

Add a Maps module around a `MapProviderManager`. The manager is the only component that resolves the configured active ecosystem. It returns a complete provider bundle rather than selecting search, route, and geocoding providers independently.

Provider interfaces should normalize into E-GO-owned values while retaining provenance:

- `PlaceSearchProvider.Search(query, locale, bias)`
- `PlaceDetailsProvider.Get(placeRef)`
- `ReverseGeocoder.Lookup(coordinate, locale)`
- `RoutingProvider.Route(origin, destination, travelMode)`
- `MapProviderManager.Active()` and `MapProviderManager.Config()`

Normalized place and route values carry `provider_id`, provider reference, attribution, calculation time, and a provider/config version. Provider-specific fields remain opaque and are not used by pricing or dispatch. Route geometry is tagged with its ecosystem so the client can reject a response that does not match its renderer.

The manager validates configuration at startup and fails readiness for an incomplete active bundle. It does not silently fall back to the other ecosystem. Timeouts, bounded retries, rate limits, safe errors, and provider metrics are implemented inside each adapter or shared outbound-client helper.

### Client boundary

Each client gets a `MapsFacade` and two renderer implementations. Startup loads a versioned active-provider config from the Go API. The facade selects exactly one renderer and routes all map search/route actions through the same provider ID. Shared UI receives E-GO models only.

Google and Mapbox SDK dependencies may both be built into a client, but only the selected renderer is instantiated. Client credentials are public/restricted SDK tokens only; Google web-service credentials and other server secrets stay in Go environment/secret configuration.

The existing passenger `flutter_map` work, MapTiler adapter, OSRM adapter, local Jhargram road-network adapter, tests, and map screens remain intact during migration. Provider adapters are added alongside current adapters; changes to existing user edits require review and an additive diff.

## 3. Configuration and switching

Proposed backend configuration:

```text
MAPS_ACTIVE_ECOSYSTEM=google|mapbox
MAPS_CONFIG_VERSION=<operator-managed version>
GOOGLE_MAPS_API_KEY=<server-side restricted key>
GOOGLE_MAPS_MAP_ID=<optional style/map id>
MAPBOX_SERVER_TOKEN=<server-side scoped token>
MAPBOX_PUBLIC_TOKEN=<client build-time restricted token>
MAPBOX_STYLE_URI=<approved style>
MAPS_REQUEST_TIMEOUT=<duration>
```

Google mobile/web SDK keys and the Mapbox public token are separately supplied to the respective application build flavors and restricted by package/signing certificate or web origin as supported. Secret values are never returned by the config endpoint.

`GET /v1/maps/config` returns only the active ecosystem, config version, renderer/style identifier, non-secret client initialization values, supported features, and attribution requirements. Provider selection is server-controlled; clients cannot request a different ecosystem on an individual API call.

**Switch policy:** configuration changes are staged. Stop issuing new route quotes/bookings, allow existing rides and provider-bound quotes to reach terminal/expired state, verify the target bundle, then atomically change the active provider and config version. This avoids a period where old Google content or route geometry is paired with a Mapbox renderer (or vice versa). Rollback uses the same drain-and-switch process. If the owner instead wants per-session provider selection or a zero-drain transition, that is a separate product/operations decision.

Provider-scoped caches include ecosystem, API/service version, locale, normalized input, and configuration version. Google caching follows the relevant service-specific terms; data is not copied into Mapbox caches. No cross-provider cache reads or search-result merging are allowed.

## 4. Provider bundles

| Concern | Google bundle | Mapbox bundle |
|---|---|---|
| Renderer | Google Maps SDK for Flutter; Google Maps JavaScript renderer for the web portal | Mapbox Maps SDK for Flutter; Mapbox web renderer for the web portal |
| Search/autocomplete | Places API (New), backend-mediated | Mapbox Geocoding API v6, backend-mediated; use an E-GO-maintained, verified local landmark catalog for Jhargram POIs if provider coverage is insufficient |
| Place details | Google Places details | Mapbox Geocoding response / provider reference; local catalog details remain E-GO-owned |
| Road routes | Google Routes API | Mapbox Directions API or another Mapbox-approved compatible route service |
| Reverse geocoding | Google Geocoding API | Mapbox Geocoding API reverse lookup |
| Results shown on map | Google results/geometry only with Google renderer | Mapbox results/geometry only with Mapbox renderer |
| Attribution, caching, storage | Per current Google service terms and response requirements | Per current Mapbox service/product terms and response requirements |

Before implementation, verify package/platform support for Android and web, current APIs and policies, geographic coverage, response-field availability, pricing SKUs, storage/caching rights, and required attribution. A provider bundle is incomplete until the renderer and all required services pass that review.

**Mapbox India coverage caveat:** the current Mapbox Search Box API documentation lists supported geographies as the United States, Canada, and Europe, so it is not the proposed Jhargram autocomplete/POI service. The current Geocoding API v6 provides forward/reverse address geocoding but no POI data. The comparison phase must test its India/Jhargram address quality; local POIs may be shown only from an independently verified E-GO catalog, clearly sourced as E-GO data and never represented as Mapbox results. If the required coverage is not met, identify and review a Mapbox-compatible search provider before enabling that bundle.

Provider documentation checked for this plan: [Mapbox Search Box API](https://docs.mapbox.com/api/search/search-box/), [Mapbox Geocoding API v6](https://docs.mapbox.com/api/search/geocoding/), [Mapbox Geocoding/Search data coverage](https://docs.mapbox.com/help/dive-deeper/mapbox-data/), and [Mapbox Directions API](https://docs.mapbox.com/api/navigation/directions/).

## 5. Provider-independent systems

The following modules consume normalized coordinates or E-GO models and do not depend on provider SDK types:

- Booking and ride state machine: keeps the existing server-authoritative state transitions.
- Fare/pricing: consumes validated road distance and duration plus the existing approved policy; it does not receive provider-specific content or calculate straight-line fares.
- Dispatch: uses availability, freshness, service-area checks, and PostGIS/Redis; it does not depend on map rendering.
- Rider GPS: OS-derived fixes are provider-neutral and authenticated to the driver identity.
- Tracking: Redis remains ephemeral operational cache; PostgreSQL/PostGIS remains durable/geospatial source of truth; realtime messages are ride-scoped and provider-neutral.
- Admin monitoring: receives authorized E-GO driver/ride data, then renders it in the selected ecosystem.

Persist provider ID, config version, route distance/duration, and a permitted route snapshot/reference with the quote or request so audit and recalculation provenance is clear. Respect retention and provider content restrictions; do not store provider geometry longer or more broadly than licensed.

## 6. Phased implementation plan

### Phase 0 — Approval and provider compliance

- Approve this architecture and switching behavior.
- Review current Google, Mapbox, SDK, Search, Routes, Geocoding, attribution, and caching terms.
- Confirm target platforms and whether client web is in this rollout.
- Define staging credentials, spend caps/alerts, and the permission for any billable live requests.
- Freeze API contract additions before implementing endpoints, in line with the E-GO contract-first guidance.

**Gate:** both bundles have a supported renderer + compatible services for every target platform; credentials and cost guardrails are documented.

### Phase 1 — Backend provider manager and contracts

- Add config parsing/validation for both complete bundles and one active ecosystem.
- Add normalized provider interfaces, Google adapters, Mapbox adapters, manager selection, typed errors, request timeouts, quotas/rate limits, and redacted observability.
- Add config/search/details/reverse-geocode/route endpoints and OpenAPI contracts; ensure handlers never accept client-selected provider IDs.
- Add provider provenance and renderer-compatibility validation to normalized responses.

**Gate:** configuration tests prove incomplete active bundles fail readiness; API contract tests run once against each provider adapter using deterministic fixtures.

### Phase 2 — Passenger and web client renderer/search integration

- Add the two renderer adapters behind one client facade.
- Preserve the existing Flutter map/picker/screens and uncommitted changes; migrate screen-by-screen with reviewable diffs.
- Make config version changes trigger a clean map-session reset; prevent stale route geometry from being drawn by the newly selected renderer.
- Connect autocomplete, details, reverse-geocoding and route display only to the selected ecosystem.
- Keep manual pin selection, permission-denied, offline, empty-result and provider-failure states.

**Gate:** passenger and web flows each pass independently with Google config and Mapbox config.

### Phase 3 — Rider/admin client foundations

- Bootstrap rider/admin Flutter apps only after preserving existing scaffold intent.
- Reuse the same provider facade, renderer selection, and normalized map models.
- Keep rider GPS capture independent from map SDKs; connect the admin fleet view to authorized E-GO operational endpoints.

**Gate:** both apps render and search under each provider configuration, with GPS and monitoring access tests separate from map-provider tests.

### Phase 4 — Ride, route, tracking and dispatch integration

- Integrate selected-provider route estimates with backend booking/quote contracts while preserving the canonical ride FSM and approved pricing rules.
- Keep assignment, GPS ingestion, PostGIS spatial search, Redis freshness, and ride-scoped realtime provider-neutral.
- Bind each booking/quote to the active provider/config version; reject stale or mismatched route submissions.
- Add polling/reconnect behavior without broadcasting locations across tenants or rides.

**Gate:** switching provider configuration does not change dispatch decisions, ride transitions, fare policy, or location authorization.

### Phase 5 — Independent verification and Jhargram comparison

- Run the same test suite against Google and Mapbox configurations in isolated staging environments.
- With approved test credentials and an explicit spend cap, collect real provider responses for a frozen Jhargram evaluation set.
- Compare coverage, search quality, route plausibility, measured latency, rendered-map performance, error rates, and current provider pricing.
- Obtain local driver/operator review of representative road routes; compare route distance to measured reference trips.
- Record sample size, dates, API versions, region, configuration, and measured results. Do not infer or invent results.

**Gate:** both configurations meet agreed product thresholds; differences and actual projected operating costs are recorded for the active-provider decision.

### Phase 6 — Release and operations

- Document secret rotation, key restrictions, config approval, drain/switch/rollback, quotas, alerts, provider outage response, attribution, and data retention.
- Verify no provider payloads or keys appear in logs, crash reports, analytics, or the other provider's caches.
- Complete Android physical-device foreground/background GPS verification; map-provider tests alone do not satisfy this gate.

## 7. Comparison test design

Use the same controlled inputs and device/network profiles for each ecosystem:

- **Address search:** Jhargram Railway Station, Bus Stand, Raj Palace, hospital, local roads, residential locations, spelling variants, and operator-verified addresses. Record top-result acceptability, correct feature type, pin error, empty/error rate, and latency.
- **Road coverage/routing:** fixed origin-destination pairs covering central roads, outer neighborhoods, narrow/local roads, and representative Toto trips. Record route availability, inaccessible/restricted road flags, driver review, distance/time deviation from measured trips, and geometry continuity.
- **Performance:** cold map first-render, warm render, search P50/P95, route P50/P95, API error/timeout rate, marker update smoothness, network bytes, and device battery impact under matched conditions.
- **Pricing:** record the exact current SKU and region-specific rates at test time; use observed request counts and projected monthly volume to estimate operating cost. Separate map loads, autocomplete/session details, geocoding, routes, and web/mobile billing where providers meter them differently.

Agree acceptance thresholds before collecting the comparison data. Until then, the study reports measurements without declaring a winner.

## 8. Security, licensing and reliability constraints

- No Google content or route geometry on a Mapbox map, and no Mapbox content on Google Maps.
- No cross-provider fallback, merged suggestions, or cross-provider cache reuse in an active session.
- Server secrets stay in secret storage/environment; public SDK keys/tokens are restricted and separated by platform/environment.
- Clients cannot select an inactive provider, pass driver IDs as authority, submit trusted fares, or bypass backend coordinate validation.
- Google and Mapbox responses preserve attribution and obey provider-specific storage/caching limits.
- Provider outage produces an explicit retry/manual selection state; it does not silently switch the active ecosystem.
- Location permissions and consent remain explicit. Tracking authorization and retention do not change when the map provider changes.

## 9. Acceptance checklist

- [ ] Google config activates only Google renderer/search/details/routes/geocoding.
- [ ] Mapbox config activates only Mapbox renderer/search/details/routes/reverse-geocoding.
- [ ] Switching is atomic, versioned, and follows the approved drain policy.
- [ ] Route and place payloads with the wrong provider ID are rejected by clients.
- [ ] Booking, pricing, dispatch, GPS tracking, Redis, WebSockets, and PostGIS have no Google/Mapbox SDK dependency.
- [ ] Both configs pass the same automated contract suite independently.
- [ ] Jhargram comparison uses a frozen sample and measured results with timestamps and pricing references.
- [ ] Passenger worktree edits remain preserved and are reviewed before edits.
- [ ] Physical-device and deployment gates are reported separately from automated provider tests.
- [ ] No paid service is enabled before explicit approval and test spend controls are in place.

## 10. Review decisions requested

1. Approve or revise the architecture and phased plan.
2. Confirm the proposed drain-before-switch behavior for active rides/quotes.
3. Confirm whether `E-go-web` joins the first rollout with passenger, rider, and admin apps.
4. After plan approval, separately authorize staging credentials/live provider calls and their spend cap before billable comparison testing.

