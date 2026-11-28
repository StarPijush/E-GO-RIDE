# E-GO Map Provider Strategy

## Provider seams

- Flutter map style is configuration, not a tile URL embedded in widgets.
- Go owns `GeocodingProvider`, `ReverseGeocodingProvider`, `PlaceSearchProvider`, and `RoutingProvider` interfaces. Provider responses normalize to E-GO models and retain attribution/source metadata.
- Cache keys include normalized query/locale or route endpoints/policy version. Timeouts, quotas and provider errors stay behind adapters.

## Initial development

MapLibre is the intended renderer. OpenStreetMap supplies data and OpenFreeMap is the initial public vector tile host. Public infrastructure has no assumed SLA or unlimited usage; configure a clear style URL and attribution. Do not use OSM raster tile servers as an unmetered production CDN. Public Nominatim forbids client-side autocomplete and limits aggregate use to one request/second; it is not the E-GO autocomplete backend. Use curated Jhargram data for local suggestions and a deliberately selected compliant provider/proxy for development lookups.

Valhalla is a separate HTTP service with a Jhargram-area OSM extract, never a library embedded in Go. Pin the extract date/checksum and engine version, build/test in a controlled environment, and publish an update/rollback process. The laptop has not been resource-tested; do not require a planet extract.

## Self-hosting path

1. Replace OpenFreeMap style URL with a self-hosted vector tile endpoint, preserving style schema and attribution.
2. Move geocoding behind a Go proxy/cache to a self-hosted Nominatim/Photon/Pelias or another approved source; migrate by provider config only.
3. Host Valhalla with the same versioned routing contract; stage an extract update and compare representative Toto routes before switching.
4. Keep PostgreSQL/PostGIS as storage and spatial-query boundary; migrate hosting without changing clients.
5. Monitor latency, errors, usage and data age. Have a rollback config for every provider.

All OSM-derived data must comply with ODbL attribution/share-alike obligations. Open-source software can still incur compute, storage, bandwidth and operations costs. No paid provider is made mandatory by this design.
