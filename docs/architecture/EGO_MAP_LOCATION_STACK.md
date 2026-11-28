# E-GO Map and Location Stack

## Status at 2026-11-24

This is the target architecture and a snapshot of what exists. The passenger app currently uses `flutter_map`/OpenStreetMap raster tiles, a custom painted map background, an unavailable-location adapter, mock place search, a public OSRM route adapter with a local fallback, and mock pricing. The Go service has a Stage 0 foundation only; its quality gate is still FAIL. MapLibre, Geolocator, Valhalla, production geocoding, GPS ingestion, Realtime tracking, and PostGIS spatial repositories are not implemented. Do not read the target diagrams as shipped behavior.

## Components and boundaries

| Technology | What/why and responsibility | Runs / communicates with; input → output | License, restrictions, hosting, failure and replacement |
|---|---|---|---|
| MapLibre | Open renderer for interactive vector styles; paints roads and overlays, not data. | Flutter passenger/driver → tile style and GeoJSON → map pixels/events. | BSD-style OSS; no renderer fee. Needs compatible device GPU and style/tile source. Tile provider replaceable by style URL. |
| OpenStreetMap | Community geographic dataset, not a renderer or tile server. | Extract/build pipeline → tile and routing systems → roads/places. | ODbL; attribution and share-alike obligations may apply. Data can be refreshed or replaced with another OSM extract. |
| OpenFreeMap | Initial public vector tile host for development. | MapLibre fetches style/vector tiles → map. | Open source/public service; no assumed SLA or unlimited traffic. Public-host outage/throttling → switch style URL to self-hosted tiles/another approved host. |
| Geolocator | Flutter device location/permission plugin. | Device OS location services → app location service → validated fixes. | OSS; OS permissions, platform setup, battery/GPS availability apply. Replace behind `CurrentLocationService`. |
| Geocoding provider interface | E-GO-owned abstraction for search and reverse lookup; avoids provider lock-in. | Go API → provider adapter → normalized place/coordinate/attribution. | Interface is E-GO code. Each provider has distinct license, quota and hosting. Timeout/cache/fallback required. |
| Valhalla | Self-hostable routing and map-matching engine. | Go routing adapter → Valhalla HTTP → route, shape, distance, duration, instructions. | OSS; needs regional OSM data, CPU/RAM/disk and update pipeline. Unavailable/unreachable route is an explicit error; replace behind `RoutingProvider`. |
| Go | Backend language for trusted validation, location, routing, ETA and fare policy. | API process → providers/database. | BSD-style OSS; E-GO hosts it. External timeouts and safe errors; another implementation can retain OpenAPI contracts. |
| Chi | Go HTTP router already used by Stage 0. | HTTP server → middleware/handlers. | OSS, runs in Go process. Router failure is API failure; replace without changing domain services. |
| pgx/v5 | Go PostgreSQL driver/pool already used by Stage 0. | Go repositories → PostgreSQL transactions/results. | OSS. Connection/pool outage blocks DB-dependent endpoints; repository interface permits another driver. |
| sqlc | Generates typed Go query bindings from SQL and schema. | Build-time schema + query SQL → Go package. | OSS/build tool; generated code belongs in repo. Generation/parser failure blocks build, not runtime; SQL remains portable. |
| PostgreSQL | Durable relational store and transactional source of truth. | Go via pgx; Supabase Auth/Realtime integration. | OSS; hosted by Supabase initially. Backup, migration and connection availability are operator responsibilities. |
| PostGIS | PostgreSQL spatial types, operators and indexes. | SQL repository → geography points, radius/nearest calculations → candidates/distances. | OSS extension; requires compatible PostgreSQL host. Keep spatial SQL isolated for portability. |
| Supabase | Managed PostgreSQL, Auth, migrations and Realtime platform. | Go uses verified Auth tokens and pgx; clients use authorized ride subscriptions. | OSS core plus plan/host limits. Network/plan failures need polling fallback; platform services have adapters. |
| Supabase Realtime | Change/event delivery, not authoritative storage. | Authorized client subscription ↔ database changes for one ride. | OSS component; hosted usage subject to plan limits. Disconnects are expected; reconnect and status polling recover. |

## Do not conflate these jobs

- Rendering turns style/data into pixels. OSM is data; OpenFreeMap hosts tiles.
- GPS reports device fixes; geocoding turns text into places; reverse geocoding labels a coordinate.
- Routing computes a road path. Map matching relates noisy fixes to roads/a route. Neither is ETA by itself.
- ETA estimates time from route duration and observations. Spatial SQL filters candidates by geography.
- Live tracking delivers authorized updates; PostgreSQL remains authoritative.
- Fare policy consumes approved road distance and owner-approved pricing. It must never use straight-line distance or floating-point money.

## Architecture

```mermaid
flowchart LR
  P[Passenger Flutter] --> M[MapLibre renderer]
  D[Driver Flutter] --> M
  P --> G[Geolocator]
  D --> G
  M --> T[OpenFreeMap tiles]
  O[OpenStreetMap extracts] --> T
  O --> V[Valhalla]
  P -->|HTTPS| API[Go + Chi API]
  D -->|HTTPS| API
  API --> GEO[Geocoding adapter]
  API --> V
  API --> L[Location / tracking engine]
  API --> ETA[ETA engine]
  API --> F[Fare policy engine]
  API --> R[Spatial repository]
  R --> PG[(PostgreSQL + PostGIS)]
  API --> RT[Supabase Realtime]
  RT --> P
  RT --> D
```

### A. Passenger location
```mermaid
sequenceDiagram
  participant OS as Device OS
  participant G as Geolocator
  participant L as Location service
  participant UI as Passenger map
  OS->>G: permission and position fix
  G->>L: coordinates, accuracy, timestamp
  L->>L: validate, suppress duplicates, classify stale/poor fix
  L->>UI: current-location state
  UI->>UI: update marker; move camera only on explicit recenter
```

### B. Pickup/destination selection
```mermaid
sequenceDiagram
  participant UI as Flutter search/map picker
  participant API as Go location API
  participant GEO as Geocoding adapter
  UI->>API: normalized query or selected coordinate
  API->>GEO: bounded, cached search/reverse request
  GEO-->>API: provider result + attribution
  API-->>UI: normalized candidates/label
  UI->>UI: user confirms pickup and destination
```

### C. Route calculation
```mermaid
sequenceDiagram
  participant UI as Flutter
  participant API as Go API
  participant V as Valhalla
  UI->>API: confirmed endpoints
  API->>V: Toto policy + coordinates
  V-->>API: snapped endpoints, shape, metres, seconds, instructions
  API-->>UI: route preview or explicit unreachable error
```

### D. Driver GPS ingestion and E. passenger tracking
```mermaid
sequenceDiagram
  participant D as Driver app
  participant API as Go API
  participant DB as PostGIS
  participant RT as Supabase Realtime
  participant P as Assigned passenger
  D->>API: fix + accuracy + timestamp (JWT identity)
  API->>API: validate ownership, freshness, plausibility and rate
  API->>DB: transactionally update latest location
  API->>RT: publish ride-scoped authorized event
  RT-->>P: assigned ride update only
  P->>API: poll after reconnect if needed
  API-->>P: authorized current trip snapshot
```

### F. Nearby candidates and G. fare
```mermaid
flowchart LR
  A[Authorized request] --> S[PostGIS radius + eligibility query]
  S --> C[Restricted candidate response]
```
```mermaid
flowchart LR
  R[Valhalla road distance] --> Q[Go fare policy]
  P[Owner-approved policy version] --> Q
  Q -->|integer INR paise/rupees, expiry| UI[Passenger estimate / quote]
  UI -->|driver proposes separately| D[Driver proposal]
  D -->|passenger confirms| T[Server-authoritative trip]
```

For full flows and hosting migration, see [data flow](EGO_LOCATION_DATA_FLOW.md), [provider strategy](EGO_MAP_PROVIDER_STRATEGY.md), [routing and ETA](EGO_ROUTING_AND_ETA.md), and [location security](EGO_LOCATION_SECURITY.md).
