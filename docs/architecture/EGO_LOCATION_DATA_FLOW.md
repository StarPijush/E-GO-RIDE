# E-GO Location Data Flow

## Current versus target

Current Flutter behavior: saved/mock places feed the selection UI; the default location service always reports unavailable; route calculation calls a public OSRM adapter then a local Jhargram mock-network fallback; route/fare state lives in client `AppState`. Current map widgets use `flutter_map` and public OSM raster tiles. No Go location endpoints, Valhalla, PostGIS location repository, or Realtime tracking path are implemented. The flows below describe the target; no client should infer production readiness from them.

## Device fix to passenger map

1. Ask for foreground permission in response to a user action. Explain the use and keep manual map selection available after denial.
2. Check the OS location service and permission state. A denied-forever result offers app settings; GPS-off offers settings; neither fabricates a coordinate.
3. Geolocator provides latitude/longitude, accuracy metres, speed, heading and device timestamp. The app adds source and validity metadata.
4. Validate WGS84 bounds, non-future timestamp, stale age and accuracy. Suppress duplicate fixes and impossible jumps; keep raw and display-smoothed fixes distinct.
5. Update the current-location marker. Camera follows only during an explicit locate action or follow mode; manual map browsing disables follow.

## Search, route, fare

Search text goes through a Go provider interface. Normalize and cache by query/locale/area; rate-limit and timeout each provider. Return attribution and provider metadata with results. Reverse lookup is triggered for a confirmed map pin, not on every camera movement. User confirmation controls pickup/destination state.

Confirmed endpoints go to the Go routes API. The Valhalla adapter applies a reviewed Toto road-access policy, returns snapped points, GeoJSON/encoded shape, road metres and provider duration. An unreachable result is an error, never a straight-line substitute. ETA is derived separately and labelled estimated. Fare preview uses route metres plus a versioned owner-approved policy; driver proposal and passenger acceptance remain separate events. No local price is invented here.

## Driver fix to passenger map

Driver app sends an authenticated fix with timestamp, accuracy, speed and heading. Go derives driver identity from verified auth, checks approved/online/assigned status, freshness, coordinate bounds, throttling and plausible movement. A short transaction writes the latest location to PostGIS and optionally a retention-bounded observation. Only assigned ride participants can subscribe to that ride's events. Client interpolation is bounded between plausible observations; stale or off-route states are shown honestly. On disconnect, reconnect and poll the authorized trip snapshot; Realtime is delivery, not source of truth.

## Nearby candidates

An authorized backend workflow filters active, fresh, eligible drivers inside the service area and radius using indexed geography predicates. The handler does not expose arbitrary raw coordinates to passengers; it returns only the restricted data required by the approved product flow. Candidate search is not dispatch or offer acceptance.

## Failures and recovery

| Failure | Behavior |
|---|---|
| Permission denied / GPS off | Keep manual pin/search usable; show actionable recovery. |
| Poor accuracy / stale fix | Mark low confidence and do not silently overwrite a confirmed pickup. |
| Geocoder timeout/quota | Serve valid cache/local place catalog, or show retry/manual pin. |
| Valhalla unreachable | Explicit route unavailable; do not quote a route-based fare. |
| Realtime disconnect | Reconnect then fetch authorized snapshot; use bounded polling. |
| PostGIS/API unavailable | Do not report nearby drivers or accept client-supplied location as authoritative. |
