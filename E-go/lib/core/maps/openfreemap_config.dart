/// Centralized OpenFreeMap + MapLibre configuration.
///
/// OpenFreeMap provides free hosted vector map tiles with OpenMapTiles schema.
/// MapLibre is the client-side map renderer.
/// OpenStreetMap is the underlying geographic data source.
///
/// These are separate components:
///   • OpenFreeMap → tile hosting and style JSON.
///   • MapLibre    → GPU-accelerated map renderer.
///   • OSM         → geographic data.
///
/// **Terms:**
///   OpenFreeMap is free to use with no API key.
///   Attribution for OSM and OpenMapTiles is mandatory.
///
/// **Tile endpoint:**   `https://tiles.openfreemap.org/planet`
/// **Style endpoint:**  `https://tiles.openfreemap.org/styles/{name}`
/// **Max native zoom:** 14 (over-zoom renders beyond this cleanly).
library;

/// Available OpenFreeMap map styles.
enum OpenFreeMapStyle {
  /// Light, clean style designed for data overlays. 55 layers.
  positron('Positron', 'https://tiles.openfreemap.org/styles/positron'),

  /// Colourful, detailed OSM-based style. 119 layers.
  /// Best road hierarchy, buildings, parks, and POI coverage.
  bright('Bright', 'https://tiles.openfreemap.org/styles/bright'),

  /// Balanced style with clean road hierarchy. 111 layers.
  liberty('Liberty', 'https://tiles.openfreemap.org/styles/liberty');

  const OpenFreeMapStyle(this.displayName, this.url);

  final String displayName;
  final String url;
}

/// Central configuration singleton for the E-GO map stack.
class OpenFreeMapConfig {
  const OpenFreeMapConfig._();

  /// The active basemap style for the passenger app.
  ///
  /// Selected after visual comparison at Jhargram.
  /// - **Bright**: 119 layers, richest detail, closest to Reference 2 quality.
  /// - Easily switchable by changing this constant.
  static const OpenFreeMapStyle activeStyle = OpenFreeMapStyle.bright;

  /// Style URL for the active basemap.
  static String get styleUrl => activeStyle.url;

  /// Unlike Mapbox/Google Maps, OpenFreeMap needs no API key.
  /// The map is always configured.
  static bool get isConfigured => true;

  /// Mandatory attribution per OpenFreeMap and OSM terms.
  ///
  /// Visible on every map surface, small but readable,
  /// positioned to avoid the bottom sheet.
  static const String attribution =
      '© OpenStreetMap contributors · OpenMapTiles · OpenFreeMap';

  /// HTML attribution for web surfaces.
  static const String htmlAttribution =
      '<a href="https://openfreemap.org" target="_blank">OpenFreeMap</a> '
      '<a href="https://www.openmaptiles.org/" target="_blank">© OpenMapTiles</a> '
      'Data from '
      '<a href="https://www.openstreetmap.org/copyright" target="_blank">OpenStreetMap</a>';

  /// Approximate centre of Jhargram town (Railway Station area).
  /// Corrected from the legacy `22.4529, 86.9003` which was ~10 km west.
  static const double jhargramLat = 22.4544;
  static const double jhargramLon = 86.9982;

  /// Default zoom level for initial Jhargram camera.
  static const double defaultZoom = 14.0;
}
