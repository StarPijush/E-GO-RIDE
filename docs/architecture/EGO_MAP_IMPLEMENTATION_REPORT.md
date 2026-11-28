# E-GO Map Implementation Report

**Date:** 2026-11-24  
**Overall status:** PARTIALLY_IMPLEMENTED — current-location action and actual tiled map surface were improved; MapLibre/Android milestone is not complete. Stage 0 backend verification remains FAIL.

## Discovery summary

- Passenger Flutter has existing map selection, picker, ride tracking and mini-map screens built with `flutter_map`/`latlong2`, plus a custom home-map painter. Preserve these screens during renderer migration.
- GPS now uses a Geolocator-backed one-shot adapter by default; continuous updates are not implemented.
- Search uses `MockData`. Routing uses `RouteService`, public OSRM and a local Jhargram road-network fallback. Fare state is owned by client `AppState`/mock pricing.
- Go has Stage 0 health/readiness, auth, config, pgx pool, migration and SQLC health query only. It has no location, geocoding, routing, ETA, fare, spatial, driver-ingestion or Realtime modules.
- Supabase migration includes PostGIS, 18 application tables, indexes, RLS, limited grants and append-only audit/event/ledger triggers. Runtime DB/RLS validation remains blocked (see backend Stage 0 report).
- Flutter's declared SDK is Dart `>=3.11.4`; pubspec lock records Flutter `>=3.41.0`. The installed Flutter/Dart commands did not return version output during this session, so installed runtime compatibility is **NOT RUN**.

## Technology decision

The current published `maplibre` package is the MapLibre-hosted Flutter package supporting Android/web and desktop; it differs from `maplibre_gl`. Its current release is 0.4.0, published recently. `maplibre_gl` 0.28.0 currently states Flutter 3.44+/Dart 3.12+, above this project's declared minimum. The new `maplibre` package is the more compatible candidate, but package resolution/build could not be verified here. No renderer dependency or widget migration was made; existing `flutter_map` remains active. OpenFreeMap is documented as initial tile host, not configured in code.

Geolocator 14.1.2 is declared in `pubspec.yaml`; its lockfile was not regenerated. The one-shot adapter requests foreground permission and checks service state, but no Android manifest/platform folder exists, which blocks verifying native permissions. Continuous stream, battery profiles and filtering are incomplete.

## Deliverables created

- `docs/architecture/EGO_MAP_LOCATION_STACK.md` — component roles, current-vs-target architecture, Mermaid overview and seven data-flow diagrams.
- `docs/architecture/EGO_LOCATION_DATA_FLOW.md` — device/search/route/driver/tracking flows and failure behavior.
- `docs/architecture/EGO_MAP_PROVIDER_STRATEGY.md` — provider seams and self-hosting migration.
- `docs/architecture/EGO_ROUTING_AND_ETA.md` — Valhalla/Toto policy, ETA/fare boundaries and contract status.
- `docs/architecture/EGO_LOCATION_SECURITY.md` — trust boundaries, access and privacy controls.
- This implementation report.

## Implementation inventory

| Area | Status |
|---|---|
| MapLibre renderer | BLOCKED pending Flutter package resolution and Android build verification; `flutter_map` remains as safe fallback |
| Real tiled Jhargram map, pan/zoom, OSM attribution, recenter and pickup/destination/route layers in home map | PARTIALLY_IMPLEMENTED |
| Geolocator one-shot location and permission request | PARTIALLY_IMPLEMENTED |
| GPS stream, filters and battery profiles | NOT_IMPLEMENTED |
| Provider-based search/reverse geocoding and Jhargram catalog | NOT_IMPLEMENTED |
| Valhalla service, regional extract, Toto routing validation | NOT_IMPLEMENTED |
| Go route, ETA and fare modules/endpoints | NOT_IMPLEMENTED; contracts documented only |
| Go/PostGIS spatial repository and nearby endpoint | NOT_IMPLEMENTED |
| Driver fix ingestion and ride-scoped Realtime | NOT_IMPLEMENTED |
| Driver simulator | NOT_IMPLEMENTED |
| Flutter current-location action through existing AppState/picker | PARTIALLY_IMPLEMENTED |
| Flutter route/tracking integration | NOT_IMPLEMENTED |
| Database changes for this task | NONE |

The Go location domain includes a configurable GPS-fix validator for bounds, finite values, accuracy, staleness/future time, ordering, duplicate movement, speed and heading, with unit cases in `backend/internal/modules/location`. It is not wired to an HTTP handler, config loader or database and is not a complete location engine.

A Go ETA domain function now scales a routing provider's duration by remaining road distance, rejects stale fixes, and labels freshness confidence. Unit cases are in `backend/internal/modules/eta`; the function is not wired to a routing provider or endpoint and has not been executed.

## Milestone 1 — Real map and Android GPS (2026-11-24)

Changed `E-go/pubspec.yaml`, `E-go/lib/app/app_state.dart`, `E-go/lib/features/location/data/current_location_service.dart`, `E-go/lib/features/home/presentation/widgets/home_map_view.dart`, and added `E-go/lib/features/home/data/map_tile_config.dart`.

The home map now uses geographic tiles without placing the custom painter beneath them, shows OSM attribution, exposes a configurable tile URL, draws confirmed pickup/destination markers and accepts route geometry for a polyline, reports tile failures, and provides a user-triggered recenter action using the existing AppState GPS path. Geolocator is declared at `^14.1.2`; the current-location adapter checks service/permission, fetches one fix, and validates coordinate bounds, accuracy and staleness. Manual pickup selection remains intact. No MapLibre package was added because this environment cannot resolve/build Flutter packages; no Android platform files were generated. The renderer remains `flutter_map`, so the MapLibre-specific completion criterion is not met.

Validation attempted: `flutter pub get` via the installed `flutter.bat` produced no output and hung for 30 seconds, then was interrupted. `flutter --version` and `dart --version` did the same in discovery. Therefore lockfile resolution, analyzer, Flutter tests, Android build, and device verification are **NOT RUN**. No successful test/build is claimed. Android SDK/JDK/Gradle availability could not be confirmed; `E-go/android` is absent.

## Validation and blockers

- Repository discovery, static code review and provider-documentation review: completed.
- `flutter --version` and `dart --version`: **NOT RUN** successfully; processes hung without output and were interrupted.
- `flutter pub get`, `flutter analyze`, `flutter test`, Android build/device rendering: **NOT RUN**.
- Go formatting, vet, tests and build: **BLOCKED**; Go is absent. Do not count prior Stage 0 tests as passed.
- SQLC generation, migrations, PostGIS/pgTAP/RLS tests: **BLOCKED**; sqlc, Docker, Supabase CLI and psql are absent.
- Valhalla health, route integration, map-data extract and Toto-road validation: **NOT RUN**; no Valhalla instance or regional extract is configured.
- Realtime authorization, location privacy, offline/reconnect and battery tests: **NOT RUN**.

No external service was called from the app, no paid provider was added, and no production deployment was attempted. The implementation must not be presented as a complete mapping platform. Complete the implementation milestones only after choosing/testing compatible packages and provisioning the local mobile/database/routing toolchains. Open fare policy D4 remains owner-controlled; no fare prices were invented.
