# E-GO Mapbox-only platform implementation plan

**Status:** Proposed for owner review; implementation has not started  
**Date:** 2026-11-26  
**Decision:** Mapbox is the only map ecosystem. No Google integration and no runtime provider selector.  
**Scope:** Passenger Flutter, Rider Flutter, Admin Flutter, customer web, Go backend, PostgreSQL/PostGIS, Redis, and WebSocket tracking.

## 1. Goal

Turn E-GO from a set of passenger demo screens and a Stage 0 backend into one connected ride-booking platform. Mapbox provides rendering, compatible address geocoding and routes where coverage is verified. E-GO owns the Jhargram landmarks and pickup points that require reliable local coverage. The Go API remains the authority for places, routes, prices, bookings, dispatch, and tracking authorization.

Use one Mapbox implementation, configured by environment (development, staging, production). Do not add Google packages, Google keys, provider switching, cross-provider fallback, or a second map stack.

## 2. Current repository findings

This plan is based on the checked-in code plus the current working tree. The tree is already dirty; the complete file list is in `git status --short` and includes unrelated passenger auth/booking work. Preserve it as owner work. Do not reset, clean, stash, or replace existing modules.

| Area | Actual state | Plan consequence |
|---|---|---|
| `E-go/` passenger Flutter | Uses `flutter_map`/`latlong2`; home, pickup, route summary, and tracking map widgets exist. Current work adds one-shot Geolocator, MapTiler geocoding, configurable OSM tiles, OSRM routing, and a local Jhargram road graph. AppState still defaults to `MockBookingRepository` and a composite demo route service. | Add Mapbox behind the existing map/search/route seams. Migrate incrementally and preserve current manual pickup/map-picker behavior and all uncommitted changes. Remove demo fallbacks only after equivalent production behavior exists and tests pass. |
| `E-go-web/` | Next.js 16 customer demo; `RideMapInner` renders Leaflet + OSM tiles and straight-line illustrative geometry; repositories and ride state are mocks. | Replace the actual map renderer with Mapbox GL JS and connect it to the same Go API. Treat current route/driver graphics as demo-only until backend data is wired. |
| `E-go-rider/`, `E-go-admin/` | Empty/scaffold directories; no Flutter manifest or app entry point found. | Build these after the backend contracts and shared client boundaries exist. Rider and admin maps use the same Mapbox client package/config. |
| `backend/` | Go 1.27 module, Chi router, Supabase JWT verifier, pgx pool, health/readiness and `/v1/me`. Config has no Mapbox, Redis, or WebSocket settings. `location.Fix` validation and ETA calculation packages exist but are not wired into handlers or storage. | Extend the modular monolith; add small modules and explicit construction in `cmd/api/main.go`, following existing middleware/config/response patterns. |
| Database | One Supabase migration has PostGIS, service areas, `driver_locations`, booking intents, fare quotes, offers, trips, event log, cash ledger and outbox; GiST indexes and RLS exist. There is no E-GO-owned landmark table or operational query layer. | Add additive migrations only: curated places, any required location history/heartbeat fields, and constraints/indexes required by implemented flows. Validate RLS and migration behavior before claiming complete. |
| Redis/WebSocket | No Redis dependency, service configuration, WebSocket gateway, or location event pipeline found. Supabase Realtime is described in current docs as a future channel. | Build Redis and authenticated WebSocket as requested; revise architecture/contracts that currently describe Supabase Realtime. Keep Postgres/outbox as durable truth and Redis as ephemeral operational state. |
| Pricing/booking | Client `AppState` owns booking flow, mock pricing and mock repositories. Backend business routes and state transitions are absent. Blueprint FSM/schema/API define a canonical server lifecycle, but pricing assumption A4 currently says driver-proposed fare and D4 is open. | Treat the new owner decision for server-authoritative pricing as overriding A4, update the contract/schema/docs first, and do not invent rates, caps, or fees. |
| Tooling | `go version` returned Go 1.27.4. Flutter and Dart binaries are installed, but `flutter --version` did not return before timeout. Docker, Supabase CLI, `psql`, and `redis-server` were not found. | Go module tests are locally runnable. Flutter/native, PostGIS/RLS, Redis, and end-to-end checks need toolchain/service setup; report each gate independently. |

There are already uncommitted changes under passenger, backend, and documentation paths. All future edits must be narrow and reviewed against the baseline diff. No live Mapbox API request or paid service was activated for this plan.

## 3. Target architecture

```mermaid
flowchart LR
  subgraph Clients[Passenger, Rider, Admin Flutter and Customer Web]
    UI[Map/search/route UI]
    SDK[Mapbox Maps SDK / Mapbox GL JS]
    GPS[Android GPS + foreground service]
    UI --> SDK
  end

  subgraph Go[Go modular monolith]
    AUTH[AuthN/AuthZ + rate limits]
    MAPS[Maps module: Mapbox Geocoding + Directions adapters]
    PLACE[Verified E-GO Jhargram places]
    BOOK[Booking lifecycle + idempotency]
    FARE[Server pricing]
    DISPATCH[Matching + atomic assignment]
    LOC[Location ingestion + heartbeat]
    WS[Authenticated WebSocket gateway]
    OUT[Transactional outbox worker]
  end

  UI -->|JWT HTTPS| AUTH
  GPS -->|batched fixes| LOC
  AUTH --> MAPS
  AUTH --> PLACE
  AUTH --> BOOK
  BOOK --> FARE
  BOOK --> DISPATCH
  MAPS --> MBX[Mapbox Geocoding / Directions APIs]
  PLACE --> PG[(PostgreSQL + PostGIS)]
  BOOK --> PG
  DISPATCH --> PG
  LOC --> PG
  LOC --> REDIS[(Redis: latest GPS, heartbeat, availability, dispatch coordination)]
  BOOK --> OUT
  LOC --> OUT
  OUT --> REDIS
  REDIS --> WS
  WS -->|ride-scoped authorized events| Clients
```

### Map and location boundaries

- Flutter renders through `mapbox_maps_flutter`; web uses a Mapbox web renderer. App code depends on E-GO map/location/route models, not Mapbox response objects or map controllers outside adapter/widget boundaries.
- Geocoding and Directions calls go through authenticated Go endpoints. No Mapbox server secret is shipped in a Flutter or web bundle. The SDK uses a public token restricted by platform and application identity; the backend uses a separate least-privilege server token.
- E-GO place results come from PostGIS and carry `source=ego_verified`; Mapbox results carry `source=mapbox` plus provider reference/attribution. Keep source visible in domain data; do not mislabel or fabricate coordinates.
- The Go maps module returns route geometry, road distance, duration, provider version and attribution. Booking and pricing validate route provenance and use road distance, never straight-line distance as a fare substitute.
- Provider outages produce explicit retry/manual-map-selection states. There is no silent second geocoder/router.

### Backend reliability boundaries

- Verified JWT identity determines the passenger, rider, or admin. Request-supplied user/driver IDs are never authoritative.
- PostgreSQL owns ride state, assignment, revisions, idempotency results, events, outbox, and curated locations. Unique/partial indexes and transaction/CAS checks prevent duplicate active driver assignments.
- Redis stores expiring latest GPS/heartbeat/availability and dispatch coordination. It is not the ride-state source of truth. On Redis loss, dispatch fails closed or recovers from validated database state; it must not invent freshness.
- Rider fixes are authenticated, ordered, timestamped, accuracy/speed checked, rate limited and freshness checked before writes. Location history is retention-limited.
- Database state changes and outbox rows commit atomically. An outbox worker delivers to Redis/WebSocket; reconnecting clients resume by revision and fetch an authorized snapshot. WebSocket is delivery, not durable truth.
- WebSocket subscriptions are scoped to a trip, the owning driver, or permitted admin role. No global passenger feed of precise driver locations.

## 4. Mapbox and Jhargram data plan

### Rendering

Use the official Mapbox Flutter SDK for every Flutter map surface (Passenger, Rider, Admin) and Mapbox's web renderer for `E-go-web`. Keep one design style, token source, attribution handling, marker layer model, and map loading/error UX across apps. Select current package/platform versions only after checking the existing Flutter/Dart minimum and Android build compatibility.

### Search and local places

Mapbox Search Box is not the initial Jhargram autocomplete choice: its current documentation lists supported geographies as the United States, Canada, and Europe. Geocoding API v6 supports forward/reverse address geocoding, but does not return POI data. It is the Mapbox address adapter to evaluate for Jhargram; do not assume its local address precision without tests.

Create an E-GO-owned, curated Jhargram place catalog in PostgreSQL/PostGIS for verified landmarks and pickup points. Use a small set of additive tables/columns, including stable ID, localized display names, aliases/search tokens, category, WGS84 geography point, address notes, service-area relation, source, verification status/evidence, active state, timestamps, and audit actor. Add GiST and text-search indexes. Add admin-only create/update/approve workflows; ordinary clients can only search/read active verified entries. Never seed unverified demo coordinates as production truth.

Search flow: debounced request to Go; query verified E-GO places and Mapbox Geocoding v6 address candidates; normalize, deduplicate by stable/source-qualified identity, retain source and attribution, and rank local verified pickup places above approximate generic address candidates. Keep Mapbox response cache/storage behavior aligned with current Mapbox terms: temporary responses are not a persistent place database. Store only user-confirmed locations and first-party E-GO catalog records under the applicable data policy.

### Routing

Use Mapbox Directions API through Go for road route previews and measured distance/duration, after validating availability and profile behavior for Jhargram roads. Mapbox car profiles are not Toto-specific by default; route validation must cover narrow roads, access restrictions, one-ways, road connectivity, and representative Toto trips with local drivers. If a safe/usable route cannot be returned, booking cannot receive a route-based quote. Do not silently fall back to OSRM or the local demo road graph in production.

Mapbox Geocoding API documentation says results are for use with a Mapbox map; the chosen single-renderer architecture meets that pairing. Apply required Mapbox attribution and review current retention, temporary/permanent geocoding, rate and billing rules before implementation.

## 5. Incremental implementation phases

Each phase is a small reviewable change set. Preserve existing dirty work. Before modifying a file that is already modified, inspect its diff and integrate around it; never overwrite the user’s version. Update API contract/OpenAPI and migration docs before implementing a new backend operation.

### Phase 0 — Owner plan approval and baselines

- Approve this Mapbox-only architecture and phase order.
- Capture `git status` and review existing diffs for every touched path; keep unrelated user changes untouched.
- Confirm target launch platforms (Android-first is current blueprint; web is already a demo) and Mapbox token restrictions.
- Resolve fare policy values and record that latest server-authoritative pricing decision supersedes the old driver-proposed A4 model.
- Establish a non-production Mapbox project, quota/spend alerts and test budget before any live provider call. No live calls now.

**Gate:** plan approved; no ambiguity over scope, pricing model, and allowed test credentials/costs.

### Phase 1 — Passenger Mapbox renderer

- Resolve and pin SDK versions compatible with the actual Flutter toolchain and Android configuration.
- Add Mapbox map widget as a sibling adapter to the current `flutter_map` screen; preserve map picker, markers, camera behavior, manual selection and accessibility.
- Configure public restricted token at build time; keep empty-token and network failure UX explicit.
- Verify initial render, map gestures, camera, marker/polyline layers, attribution and Android permissions without calling billable search/routing APIs.

**Tests:** widget/unit tests with fake map facade, Android build, physical device renderer check when available. Keep current tests passing.

### Phase 2 — E-GO Jhargram locations + Mapbox address geocoding

- Agree local catalog ownership and verification workflow; add a migration and seed only verified entries/coordinates.
- Add Go maps/place contracts, repository query, validation, auth, rate limits, request timeout, safe errors and text/spatial indexes.
- Add Mapbox Geocoding v6 adapter behind a Go interface; use query debounce/minimum length, India/Jhargram bias/bounds and current language needs. Keep local catalog search usable during provider outage.
- Add passenger search, detail and reverse-geocode flow using Go responses. Reverse lookup only after a user confirms a map pin; never call on every pan.

**Tests:** migration/RLS checks, place repository tests, adapter fixtures, handler validation/auth/rate tests, Bengali/English alias tests and local catalog search tests. Real Jhargram provider results require owner-approved credentials/spend cap.

### Phase 3 — Mapbox Directions + route model

- Define OpenAPI route-preview contract and normalized route response before the Go handler.
- Add Mapbox Directions adapter, finite/bounds coordinate validation, timeout/quota handling, response distance/geometry checks and provenance.
- Integrate route display into passenger map; preserve route cache isolation by endpoints, mode, provider/API/config version and terms-compliant TTL.
- Verify Jhargram/Toto route feasibility with a fixed local route set; no live fare quote until fare rules are approved.

**Tests:** route adapter response/error fixtures, no-route and malformed geometry cases, cache isolation, API security/limits, map polyline and off-line endpoints.

### Phase 4 — Booking API, fare engine and passenger lifecycle

- Update canonical blueprint/API/schema from old client mock + driver-proposed quote assumptions to owner-approved server-computed pricing.
- Implement idempotent booking intent, server route validation, fare quote version/expiry, booking create/read/cancel, ride transitions, revision checks, failure recovery and outbox writes in transactions.
- Persist route source/version/distance/duration with the quote; never accept client fare or distance as authority.
- Connect Flutter `AppState` and repositories through interfaces, retaining the existing visual flow and reconciling with server state after app restart/network loss.

**Tests:** pricing unit/property boundary checks, request idempotency, duplicate submission, concurrent cancel/accept, expiry, revision conflict, server restart restore and state-machine conformance. Exact fare rate/cap/fee values block production quote activation until owner decision.

### Phase 5 — Driver app + GPS ingestion/heartbeat

- Bootstrap Rider Flutter app with Mapbox renderer and authenticated backend API client.
- Add foreground/active-ride background location service, Android foreground-service notification and least permissions, online/idle/offline sampling configuration, accuracy checks, monotonic timestamps, batching, retry queue and battery instrumentation.
- Add Go driver location/heartbeat endpoints; derive driver identity from JWT; validate approved state, plausible movement, stale and duplicate fixes, and rate limits.
- Store latest durable location in PostGIS and expiring operational state in Redis; define recovery if either dependency is unavailable.

**Tests:** fake clock/location tests, offline/out-of-order/batch/retry tests, auth/ownership/rate tests, Android foreground/background/screen-lock/GPS-off/permission-revoke physical tests. No claim of background reliability without device runs.

### Phase 6 — Redis, WebSocket and realtime recovery

- Add Redis URL/timeout/pool configuration, health/readiness and expiring key model for heartbeat, latest GPS, availability and dispatch coordination.
- Add durable outbox worker with retry/backoff/idempotent event IDs, then authenticated WebSocket gateway and role/ride authorization.
- Use revisioned events, ping/pong, reconnect, bounded backpressure, duplicate suppression and status snapshot/poll fallback.
- Keep ride state and event log in PostgreSQL; reconnect after server restart from stored revisions/outbox.

**Tests:** disconnect/reconnect, duplicate/out-of-order events, Redis outage, worker replay, server restart, unauthorized subscription, stale-location warnings, slow-consumer and bounded queue cases.

### Phase 7 — Dispatch and atomic matching

- Add spatial candidate query in PostGIS using active service area, approved driver/vehicle, Redis/DB freshness, availability and configured radius.
- Rank by approved policy (distance/ETA); ensure single driver assignment via transaction/CAS and existing partial unique index, not a Redis lock alone.
- Implement offer creation/expiry, acceptance races, retries/expansion, offline driver withdrawal, no-driver response and passenger cancellation behavior against the canonical FSM.

**Tests:** PostGIS query plans/index use, stale and unapproved exclusions, simultaneous request race, simultaneous driver accept, duplicate offer/idempotency, timeout/retry, Redis failure and dispatch recovery after process restart.

### Phase 8 — Admin console and operations

- Bootstrap Admin Flutter Web with Mapbox; build authorized fleet map with viewport filtering, online/stale states, active rides, selection detail and marker updates.
- Apply admin role hierarchy only after blueprint Q-9/staff permission decision; audit every sensitive mutation.
- Add health/metrics for provider errors/latency, API, DB, Redis, outbox lag, WS connections, stale drivers and dispatch outcomes. Redact keys, phone numbers and precise location from ordinary logs.

**Tests:** role matrix/RLS, viewport and paging, location redaction, admin audit atomicity, operational alert conditions and map marker update tests.

### Phase 9 — End-to-end pilot verification

- Execute passenger → route → server fare → booking → driver offer/accept → live tracking → start → complete → cash ledger across staging.
- Test poor network, app background/termination, server restart, Redis interruption, GPS disabled, permission revoked, duplicate booking, booking races and stale rider fixes.
- Compare Jhargram address quality and route accuracy against a frozen operator-verified place list and measured local trips. Report test date, sample count and errors; do not invent results.
- Record API/search/route/WebSocket latency, map render performance, network use, battery, provider request counts and current Mapbox billing assumptions. Do not make paid requests without explicit approved credentials and spend cap.

**Gate:** security, reliability, data, device and performance evidence documented; unresolved business/provider coverage items remain explicit launch blockers.

## 6. Test and verification matrix

| Layer | Required checks |
|---|---|
| Go unit | provider adapters/normalizers, coordinate/fix validation, fare arithmetic, FSM guards, idempotency and retry decisions |
| Go handler/integration | JWT role checks, unknown fields, limits/timeouts, route/search errors, DB transactions, atomic assignment and error envelopes |
| PostgreSQL/PostGIS | clean migration, RLS, curated place search, spatial index query, concurrency constraints, outbox and retention |
| Redis/WebSocket | TTL/freshness, reconnect, replay, authorization, Redis loss, WS backpressure and restart recovery |
| Flutter passenger | map render, pickup pin/search/manual fallback, route, permission denial, request duplicate/offline restore, assigned driver updates |
| Flutter rider | online/idle/active tracking policies, background service, heartbeat, queued fix replay, acceptance and ride transitions |
| Flutter admin | role-gated operations map, viewport loading, driver status and active ride selection |
| Web | Mapbox map initialization, configured token failure, responsive map/search and API integration |
| Field | physical Android foreground/background/lock/GPS/network/permission scenarios; operator-verified Jhargram coverage |

## 7. Known decisions and blockers

1. **Fare policy:** the latest request calls for server-authoritative pricing, overriding blueprint A4. D4 still leaves fare floors/caps/regulatory limits open; exact base/distance/time rates, minimum fare, rounding, and any cancellation/waiting charges require owner-approved values before fare quotes are enabled.
2. **Jhargram POI data:** Mapbox Search Box is not documented for India and Mapbox Geocoding v6 omits POIs. The E-GO-owned catalog needs a named operational owner and verified source/coordinates before production population.
3. **Mapbox/Toto route fit:** Mapbox driving profiles are not inherently Toto-aware. Need local access policy and rider/operator validation; do not assert route safety from API success alone.
4. **Runtime/tooling:** Go is installed. Flutter command stalled during version check. Docker/Supabase CLI/psql/Redis server are absent, blocking local PostGIS/RLS/Redis integration until provided or installed.
5. **Credentials/cost:** no live Mapbox credentials or approved spend cap was used. Real search/routing comparisons remain blocked until explicitly approved.
6. **Admin authority:** staff role limits remain open in blueprint Q-9; admin reads/writes need an approved matrix before operational controls go live.
7. **Current database:** driver-location tables and indexes exist, but migration/RLS behavior was not verified against a running local database. Add migrations, never replace existing schema wholesale.

## 8. Review and approval requested

- Approve this Mapbox-only implementation plan and incremental phase order.
- Confirm whether address search may combine Mapbox Geocoding results with verified E-GO-owned Jhargram catalog results (both remain Mapbox-rendered; source labels are retained). This is the recommended search design.
- Provide or approve the pricing policy inputs: base fare, per-distance/per-time rule, minimum, rounding, and any fare cap/regulatory source. If unresolved, implementation can build the configurable engine and tests, but cannot enable production quotes.
- Approve when to provision restricted Mapbox credentials and a staging spend cap for live Jhargram comparison calls. No billable service is enabled before that approval.

