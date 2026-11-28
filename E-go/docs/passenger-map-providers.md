# Passenger map provider setup

## Development configuration

The app reads Flutter compile-time defines. Copy `map-config.example.json` to a
local file such as `map-config.local.json`, replace the example value, then
run/build with:

```powershell
flutter run --dart-define-from-file=map-config.local.json
flutter build apk --release --dart-define-from-file=map-config.local.json
```

Do not commit a populated local config. MapTiler's mobile key is an app-visible
key, not a server secret; restrict it with the `E-GO-Passenger/0.1` User-Agent
substring, monitor usage, and rotate it if exposed outside the intended app.

## Provider status and constraints

- **Geocoding:** MapTiler Cloud Search & Geocoding API is the configured live
  adapter. It supports forward and reverse geocoding; search is restricted to
  India and biased toward Jhargram. The provider key is optional at build time:
  without it, search uses the bundled catalog and reverse geocoding returns no
  label (the selected coordinates remain available). MapTiler's current Free
  plan is for testing, personal, or non-commercial use. Commercial use requires
  a paid plan; the pricing page lists Flex at USD $30/month and overage rates,
  which may change. Confirm the current plan, quotas, data terms, and privacy
  terms before production. See [MapTiler pricing](https://www.maptiler.com/cloud/pricing/),
  [API docs](https://docs.maptiler.com/cloud/api/geocoding/), and
  [terms](https://www.maptiler.com/terms/cloud/).
- **Local catalog:** existing Jhargram suggestions remain a fallback. Their
  coordinates are not independently verified and are labelled that way in
  search results; do not use them as verified pickup addresses.
- **Routing:** the current debug adapter calls OSRM's `driving` or `bike`
  profile, configured with `EGO_OSRM_BASE_URL`. The default public demo is for
  development only: it has no app SLA, traffic-aware ETA, or Toto-specific
  access restrictions. The app refuses to construct this demo adapter outside
  debug mode. Production requires an E-GO Go routing API or a contracted,
  managed routing provider. Do not use these car/bike results to imply that a
  road is safe or legally accessible to an e-rickshaw.
- **Map tiles:** development defaults to the public OSM raster service. It is
  best-effort and not an unrestricted production CDN. Production requires both
  `EGO_MAP_TILE_URL` and visible `EGO_MAP_ATTRIBUTION`. OSM tiles require a
  clear app User-Agent, visible attribution, normal viewport-only access, and
  cache behavior that follows the tile policy; no bulk prefetch or offline
  download is implemented. See the [OSM tile policy](https://operations.osmfoundation.org/policies/tiles/).

The MapTiler geocoder uses `bbox` and `proximity` to bias results, not to prove
that all features are within Jhargram or that a returned location is suitable
for a Toto. Geocoder and OSRM output has not been live-verified for the town in
this checkout. No credentials are committed.
