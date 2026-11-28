import 'package:latlong2/latlong.dart';
import 'package:maplibre/maplibre.dart' show LngLatBounds;

/// Pure-Dart geographic bounding box replacing `flutter_map`'s `LatLngBounds`.
class EGoGeoBounds {
  const EGoGeoBounds(this.southWest, this.northEast);

  /// Computes the tightest bounding box enclosing [points].
  factory EGoGeoBounds.fromPoints(List<LatLng> points) {
    if (points.isEmpty) {
      return const EGoGeoBounds(LatLng(0, 0), LatLng(0, 0));
    }
    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLon = points.first.longitude;
    var maxLon = points.first.longitude;
    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLon) minLon = p.longitude;
      if (p.longitude > maxLon) maxLon = p.longitude;
    }
    return EGoGeoBounds(LatLng(minLat, minLon), LatLng(maxLat, maxLon));
  }

  final LatLng southWest;
  final LatLng northEast;

  double get south => southWest.latitude;
  double get west => southWest.longitude;
  double get north => northEast.latitude;
  double get east => northEast.longitude;

  LatLng get center => LatLng(
        (south + north) / 2.0,
        (west + east) / 2.0,
      );

  bool contains(LatLng point) {
    return point.latitude >= south &&
        point.latitude <= north &&
        point.longitude >= west &&
        point.longitude <= east;
  }

  /// Converts to MapLibre's [LngLatBounds] with slight padding if degenerate.
  LngLatBounds toLngLatBounds() {
    const minSpan = 0.0005;
    final latSpan = north - south;
    final lonSpan = east - west;
    final dLat = latSpan < minSpan ? (minSpan - latSpan) / 2 : 0.0;
    final dLon = lonSpan < minSpan ? (minSpan - lonSpan) / 2 : 0.0;
    return LngLatBounds(
      longitudeWest: west - dLon,
      longitudeEast: east + dLon,
      latitudeSouth: south - dLat,
      latitudeNorth: north + dLat,
    );
  }
}
