# E-GO mapping and location repository audit

**Date:** 2026-11-26  
**Scope:** Phase 0 audit requested by the mapping implementation roadmap  
**Code changes during audit:** None

## Executive summary

The workspace is an MVP/demo monorepo, not yet a connected passenger, rider, admin, and backend platform. It contains a substantial passenger Flutter app, a customer web demo, a Go/Supabase Stage 0 foundation, and empty rider/admin/shared-package scaffolds. Mapping-related client/backend edits are already present as uncommitted working-tree changes; preserve them as user-owned work.

The passenger app has a map/picker/trip map, one-shot GPS integration, provider seams, and route adapters. Search still has local/mock fallback behavior, route selection can use public OSRM and a local road graph, and fare/booking remain client-side demo flows. The Go backend has isolated location-fix validation and ETA calculations, but no maps/location business endpoints or persistence pipeline. The database already has PostGIS and a latest-location table, but runtime migration/RLS validation is not recorded as passing. Rider, admin, background GPS, driver ingestion, dispatch, WebSockets/Realtime, and live operations are absent.

## Existing architecture and inventory

| Component | Present implementation | Mapping/ride status |
|---|---|---|
| `E-go/` passenger Flutter | Flutter app using Provider/AppState, `flutter_map`, `latlong2`, Geolocator dependency, location/routing features, tests | Interactive maps and manual selection exist. Current-location is one-shot. Search and pricing remain demo/local; continuous tracking and backend booking integration are absent. |
| `E-go-web/` customer portal | Next.js/React demo with Leaflet map and mock repositories | UI/simulation only; no live mapping/backend integration. |
| `E-go-rider/` | Directory scaffold, no Flutter manifest/app entry point found | No driver map, availability, foreground/background tracking, offers, or ride flow. |
| `E-go-admin/` | Directory scaffold, no Flutter manifest/app entry point found | No admin map, fleet monitoring, or role-gated operations. |
| `backend/` | Go/Chi API, Supabase JWT verification, pgx, health/readiness, profile endpoints | No maps, geocoding, route, fare, booking, dispatch, driver-location ingestion, or realtime endpoints. Location and ETA packages are isolated domain helpers only. |
| `backend/supabase/` | Stage 0 migration, local Supabase configuration, seed, schema/RLS tests | PostgreSQL/PostGIS foundation includes driver locations, service areas and ride records with spatial indexes/RLS. Live DB and pgTAP execution is not verified. |
| `packages/`, `infrastructure/` | Scaffolds/placeholders | No shared map/client package or operational Redis/WebSocket deployment found. |
| `toto-go-blueprint/` | Product, API, state machine, data, security and operational requirements | Contract-first source of truth. D2 (map + route provider) remains open; its proposed default is `flutter_map + OSRM`. |

## Mapping implementation classification

| Area | Classification | Evidence / gap |
|---|---|---|
| Passenger map rendering and selection | Partially implemented | Existing `flutter_map` screens, tile config, map picker, pickup/destination markers and route line support; no Mapbox SDK migration. |
| Passenger current location | Partially implemented | Geolocator-backed one-shot path is present; no continuous tracking. Native config/build verification is incomplete. |
| Search and place details | Partially implemented | Provider interfaces and a MapTiler adapter are present in the current worktree. Local mock catalog remains a fallback; backend proxy, provider attribution policy, session handling and live Jhargram verification are absent. |
| Reverse geocoding | Partially implemented | Adapter exists; configuration and production backend boundary are incomplete. |
| Routing | Partially implemented | Route abstraction, public OSRM development adapter, local Jhargram fallback and cache are present. Public OSRM has no production SLA; no Go routing provider or backend route endpoint exists. |
| Fare integration | Missing | Fare state/pricing remain client/mock-owned; no approved server fare policy or route-based quote service is wired. Blueprint D4 remains owner-controlled. |
| Rider GPS/background service | Missing | Rider app is not bootstrapped; no foreground service, background permissions, sampling policy, reconnect, battery validation or device test. |
| Location ingestion and validation | Partially implemented | Go fix validator and unit tests exist, but no authenticated handler, rate/freshness config, persistence, heartbeat, or broadcast wiring. |
| ETA | Partially implemented | Go route-relative ETA function and unit cases exist, but no route provider or API integration. |
| Redis and WebSocket/live tracking | Missing | No Redis dependency/service, WebSocket gateway, Supabase Realtime authorization or polling endpoint found. |
| PostGIS nearby-driver search | Partially implemented at schema level | Geography fields and GiST indexes exist; no query/repository, dispatch eligibility, freshness or atomic assignment workflow. |
| Booking and dispatch lifecycle | Missing in backend | Passenger booking screens use local/demo state. Database structures exist, but authoritative handlers/workers are absent. |
| Admin operations map | Missing | Admin app is a scaffold. No monitoring API or UI. |
| Provider/config security | Partially implemented | Backend `.env.example` is placeholder-only. Existing passenger provider configuration uses a client-side MapTiler key seam; there are no backend provider credentials/endpoints or environment validation yet. |
| Documentation | Partially implemented | Existing map stack, data-flow, provider, routing/ETA and security docs plus an implementation report are in the worktree. The report identifies the same unverified implementation gaps. |
| Tests/device verification | Not verified | Tests are present in the working tree, but no fresh Flutter, Go, database, physical-device, provider, battery or latency results were produced by this audit. |

## Provider compatibility finding

The requested combination of Google Places content and a Mapbox-rendered map is incompatible with Google's current default Maps Platform terms for a customer application. Section 3.2.3(e) says Google Maps Core Services may not be used with or near a non-Google map, and explicitly gives displaying Places content on a non-Google map as an example. A Google Routes response rendered as route geometry over Mapbox also needs service-specific policy review before use. Do not wire this combination into the same map view without written authorization or a policy basis that permits it.

Sources checked on 2026-11-26:

- [Google Maps Platform Terms, sections 3.2.3 and 4.4](https://cloud.google.com/maps-platform/terms)
- [Google Routes API documentation](https://developers.google.com/maps/documentation/routes/)
- [Mapbox Maps SDK for Flutter](https://docs.mapbox.com/flutter/maps/guides/install/)

## Recommendation and consequences

**Recommended for this repository:** follow the existing E-GO provider strategy and D2 default: keep the current `flutter_map` renderer for now, use an approved OSM-compatible geocoder, and replace public OSRM with a controlled Valhalla deployment for production routing. Keep provider interfaces so a later decision can replace these components. This avoids mixing Google content with a non-Google renderer and is consistent with the existing map architecture notes.

Consequences: this does not satisfy the requested Mapbox renderer; OSM coverage and route quality must be field-checked in Jhargram; self-hosted routing/geocoding requires data-update, hosting, monitoring, attribution and ODbL operations. Public OSRM and public tile services are development dependencies only, not assumed production services.

If Mapbox is a hard product requirement, use Mapbox-compatible geocoding/routing or another expressly compatible provider, and make a new owner decision for D2. If Google Places/Routes is a hard requirement, use Google Maps as the map renderer where Google content is displayed. Do not silently choose between these options.

## Risks and sequencing

1. Protect the existing uncommitted worktree: map-related and unrelated files are already modified/untracked. Do not reset, checkout, clean, or overwrite those files.
2. Resolve D2/provider choice before provider-dependent implementation. The user request explicitly prohibits silent provider substitution, and the project instructions require owner decisions for open D-series items.
3. Preserve the existing server-authoritative ride FSM and API contract. Add map endpoints through the blueprint/API contract process; do not create a second booking lifecycle.
4. Backend location APIs require authenticated driver identity, validation, rate limiting, authorization, and ride-scoped tracking before broadcasting precise positions.
5. Do not treat the presence of PostGIS schema or local unit cases as proof of runtime DB, RLS, service, device, or production behavior.
6. Physical Android background tracking, provider coverage/terms, actual API credentials, staging services, and device access are not available from repository inspection alone.

## Suggested implementation order after D2 confirmation

1. Lock map/geocoder/router providers and document licensing, attribution, storage and cache rules.
2. Finish one client map provider seam and validate passenger Android build/current-location/manual pickup.
3. Implement provider-backed search/reverse-geocode and road routing behind authenticated Go APIs, with timeout and input validation.
4. Connect route estimates to the existing server-owned pricing/booking contracts only after the fare-policy decision is resolved.
5. Bootstrap the rider app and implement foreground/background GPS with a configurable policy and physical-device checks.
6. Wire validated location ingestion to PostGIS/Redis and authenticated, ride-scoped realtime delivery; add polling recovery.
7. Implement geospatial discovery/atomic dispatch and admin monitoring against the canonical state machine.
8. Run unit, integration, RLS, staging, device and performance checks; report unavailable checks as blocked rather than passed.

