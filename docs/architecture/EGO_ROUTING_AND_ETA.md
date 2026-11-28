# E-GO Routing, ETA and Fare Boundaries

## Status

Flutter currently has `RouteService`, an OSRM adapter, a cache/dedup wrapper and a local Jhargram road-network fallback. This is not Valhalla and is not a Toto-validated production route stack. Go has no route/ETA/fare domain module yet. No route preview/recalculate/match or fare quote API is implemented. Existing mock fare calculations are demo-only.

## Routing contract

`RoutingProvider` accepts validated WGS84 endpoints, costing policy/version and optional prior route/current fixes. It returns snapped endpoints, route geometry, road distance metres, duration seconds, instructions, alternatives, provider/version and calculation time. Unreachable routes return typed errors. Callers must not replace missing road distance with haversine distance.

Valhalla runs as a separately hosted service with a bounded HTTP client. Start with a Jhargram-area OSM extract and document extract date, checksum, license, engine version, CPU/RAM/disk, and update rollback. Validate one-ways, motor access, private/restricted ways, connectivity and missing roads against local Toto knowledge. Do not claim default `auto` is Toto-safe. Until the vehicle access policy is reviewed, route results are previews only and must not direct a vehicle onto a known prohibited road.

Map matching takes timestamped observations and an optional route; it emits matched positions/confidence/route progress. Keep raw GPS separate. Off-route detection triggers a rate-limited recalculation, never an unbounded request per fix.

## ETA

Initial ETA may use Valhalla duration and remaining route fraction. Later adjustments may use recent valid speed and locally measured travel times. There is no live traffic source, so report an estimate without traffic-accuracy claims. Reject out-of-order observations, smooth changes with a bounded update, and mark stale/low-confidence results. ETA is a separate domain service, not map widget logic.

## Fare

The Go fare engine is not implemented. Its future policy must be configuration/versioned and use integer currency units with explicit rounding, expiry and currency. Inputs include approved road distance and only owner-approved base/minimum/rate/wait/cancellation rules. Do not set Jhargram prices or fare caps here: blueprint D4 remains open. Preserve driver-proposed fare and passenger acceptance as distinct events. No fare quote is valid without a route and policy version.

## API contract state

| Endpoint | Status |
|---|---|
| `POST /api/v1/routes/preview` | CONTRACT_ONLY |
| `POST /api/v1/routes/recalculate` | CONTRACT_ONLY |
| `POST /api/v1/routes/match` | CONTRACT_ONLY |
| `GET /api/v1/routes/health` | CONTRACT_ONLY |
| `POST /api/v1/fare/quote` | CONTRACT_ONLY; pricing policy blocked on owner decision |

Stage 0 verification remains FAIL. No route/fare tests or Jhargram route integration tests have run.
