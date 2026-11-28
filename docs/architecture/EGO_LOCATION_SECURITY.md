# E-GO Location Security and Privacy

## Trust boundaries

Device fixes and client-selected coordinates are untrusted input. Validate finite latitude/longitude bounds, accuracy, timestamp ordering, staleness, update rate and plausible movement. Authenticated subject—not a request field—identifies a driver. Driver status, availability, assignment and trip state come from server data.

The Go API is the only intended ingestion path for authoritative driver positions. Database writes run in a short authenticated, transaction-scoped context. PostGIS RLS/policies must scope private rows; do not grant passenger clients broad location table reads. Stage 0 migration enables RLS but currently withholds driver-location app access pending trusted handlers. Do not bypass that protection with service-role credentials in Flutter.

Realtime channels are scoped to one ride and authorize the passenger and assigned driver. Never broadcast the fleet to all passenger clients. Realtime can drop events; authorize a trip snapshot endpoint and use reconnect/polling. Record only needed events, avoid logging full coordinates, and bound any historical location retention by a documented product need and deletion policy.

## Controls

- HTTPS outside local development; JWT signature, issuer, audience, expiry, role and UUID subject verification.
- Server-derived user identity; ownership/assignment checks before every read or write.
- Request bounds, rate limits, external provider timeouts and safe error responses.
- Accuracy/freshness thresholds centralized by passenger/driver mode; raw and display-smoothed coordinates stay separate.
- Restrict retention, access audit, backups and operator access; redact coordinates from routine logs.
- Provider keys remain backend secrets. Tile attribution and provider usage limits remain visible and respected.

## Not yet verified

The Stage 0 quality gate is FAIL. No local database/RLS integration test, JWT runtime suite, penetration test, rate-limit test, retention job or Realtime authorization test has passed. The Go driver location endpoint, PostGIS repository and Realtime publisher do not exist yet.
