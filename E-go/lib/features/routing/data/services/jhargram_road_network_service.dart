import 'dart:math' as math;
import 'package:latlong2/latlong.dart';
import 'package:e_go/core/maps/ego_geo_bounds.dart';
import 'package:e_go/core/mock_pricing.dart';
import '../../domain/models/route_result.dart';
import '../../domain/services/route_service.dart';

/// Demo road-network route simulator over Jhargram town junctions (`22.44–22.465 N, 86.979–87.001 E`).
/// Computes Dijkstra shortest paths across road intersections so simulated routes
/// follow street corridors rather than diagonal straight lines.
///
/// Output is explicitly marked `isSimulated: true` and is never real navigation telemetry.
class JhargramRoadNetworkService implements RouteService {
  const JhargramRoadNetworkService();

  static const _providerName = 'Development route simulator';

  @override
  String get cacheIdentity => 'jhargram-route-simulator:v2';

  // ── Jhargram Town Road Network Graph ───────────────────────────
  // Node indices:
  // 0: Bachurdoba North (22.4605, 86.9990)
  // 1: Jhargram Bazar (22.4562, 86.9942)
  // 2: Kendua Market (22.4638, 86.9945)
  // 3: Station North Approach (22.4576, 86.9986)
  // 4: Jhargram Railway Station (22.4544, 86.9982)
  // 5: Station Road Mid / Ghoradhara (22.4535, 86.9960)
  // 6: Central Bus Stand / Panchmatha More (22.4508, 86.9936)
  // 7: Main Road Vishal / Court Turn (22.4482, 86.9932)
  // 8: Kumud Kumari / College Rd (22.4465, 86.9930)
  // 9: Raghunathpur Link (22.4475, 87.0010)
  // 10: Nutandihi Chowk (22.4540, 86.9865)
  // 11: Station Rd West Crossing (22.4512, 86.9902)
  // 12: Chandipur Crossing (22.4510, 86.9850)
  // 13: Rajbari Entrance (22.4500, 86.9818)
  // 14: Jhargram Palace (22.4495, 86.9795)
  // 15: Hospital Link Rd (22.4445, 86.9875)
  // 16: Jhargram Medical College (22.4425, 86.9810)

  static const List<LatLng> _nodes = [
    LatLng(22.4605, 86.9990), // 0 Bachurdoba
    LatLng(22.4562, 86.9942), // 1 Jhargram Bazar
    LatLng(22.4638, 86.9945), // 2 Kendua
    LatLng(22.4576, 86.9986), // 3 Station North
    LatLng(22.4544, 86.9982), // 4 Jhargram Railway Station
    LatLng(22.4535, 86.9960), // 5 Station Rd Mid
    LatLng(22.4508, 86.9936), // 6 Bus Stand / Panchmatha
    LatLng(22.4482, 86.9932), // 7 Main Rd Vishal
    LatLng(22.4465, 86.9930), // 8 Kumud Kumari / College
    LatLng(22.4475, 87.0010), // 9 Raghunathpur
    LatLng(22.4540, 86.9865), // 10 Nutandihi
    LatLng(22.4512, 86.9902), // 11 Station Rd West
    LatLng(22.4510, 86.9850), // 12 Chandipur
    LatLng(22.4500, 86.9818), // 13 Rajbari Gate
    LatLng(22.4495, 86.9795), // 14 Jhargram Palace
    LatLng(22.4445, 86.9875), // 15 Hospital Link
    LatLng(22.4425, 86.9810), // 16 Medical College
  ];

  static const Map<int, List<int>> _edges = {
    0: [3, 2, 1],
    1: [2, 0, 5, 6, 10],
    2: [0, 1],
    3: [0, 4, 1],
    4: [3, 5, 9],
    5: [4, 1, 6],
    6: [5, 1, 11, 7, 9],
    7: [6, 8, 9],
    8: [7, 15, 9],
    9: [4, 6, 7, 8],
    10: [1, 11, 12],
    11: [6, 10, 12, 15],
    12: [10, 11, 13, 15],
    13: [12, 14, 16],
    14: [13, 16],
    15: [8, 11, 12, 16],
    16: [15, 13, 14],
  };

  /// Splits a route polyline at [progress01] (`0.0..1.0`) into `(completed, remaining)`
  /// so live trip tracking can render traveled vs upcoming segments.
  static ({List<LatLng> completed, List<LatLng> remaining, LatLng currentPosition, double heading})
      splitRouteAtProgress(List<LatLng> route, double progress01) {
    if (route.isEmpty) {
      const fallback = LatLng(22.4544, 86.9982);
      return (
        completed: const [],
        remaining: const [],
        currentPosition: fallback,
        heading: 0.0,
      );
    }
    if (route.length == 1) {
      return (
        completed: [route.first],
        remaining: [route.first],
        currentPosition: route.first,
        heading: 0.0,
      );
    }

    final clamped = progress01.clamp(0.0, 1.0);
    final total = _calculatePolylineDistance(route);
    if (total <= 0) {
      return (
        completed: [route.first],
        remaining: route,
        currentPosition: route.first,
        heading: 0.0,
      );
    }

    final targetDist = total * clamped;
    double covered = 0.0;
    for (int i = 0; i < route.length - 1; i++) {
      final a = route[i];
      final b = route[i + 1];
      final seg = _distanceMeters(a, b);
      if (covered + seg >= targetDist || i == route.length - 2) {
        final localT = seg <= 0 ? 1.0 : ((targetDist - covered) / seg).clamp(0.0, 1.0);
        final pos = LatLng(
          a.latitude + (b.latitude - a.latitude) * localT,
          a.longitude + (b.longitude - a.longitude) * localT,
        );
        final completed = [...route.sublist(0, i + 1), pos];
        final remaining = [pos, ...route.sublist(i + 1)];
        final heading = _bearingDegrees(a, b);
        return (
          completed: completed,
          remaining: remaining,
          currentPosition: pos,
          heading: heading,
        );
      }
      covered += seg;
    }

    return (
      completed: route,
      remaining: [route.last],
      currentPosition: route.last,
      heading: _bearingDegrees(route[route.length - 2], route.last),
    );
  }

  @override
  Future<RouteResult> calculateRoute({
    required LatLng pickup,
    required LatLng destination,
    VehicleType? vehicleType,
  }) async {
    if (pickup.latitude == destination.latitude &&
        pickup.longitude == destination.longitude) {
      return RouteResult.failed(
        errorMessage: 'Pickup and destination cannot be identical.',
        pickup: pickup,
        destination: destination,
        providerName: _providerName,
      );
    }

    final points = _shortestRoadPath(pickup, destination);
    final distanceMeters = _calculatePolylineDistance(points);
    final isBike = vehicleType == VehicleType.bike;
    final speedKmH = isBike ? 21.0 : 15.0;
    final durationSeconds =
        math.max(90, ((distanceMeters / 1000.0) / speedKmH * 3600).round() + 45);

    return RouteResult(
      geometry: points,
      distanceMeters: distanceMeters,
      durationSeconds: durationSeconds,
      bounds: EGoGeoBounds.fromPoints(points),
      isSuccess: true,
      providerName: _providerName,
      timestamp: DateTime.now(),
      isFromCache: false,
      isSimulated: true,
    );
  }

  List<LatLng> _shortestRoadPath(LatLng pickup, LatLng destination) {
    final startIdx = _nearestNodeIndex(pickup);
    final endIdx = _nearestNodeIndex(destination);

    // Dijkstra shortest path over town graph
    final n = _nodes.length;
    final dist = List<double>.filled(n, double.infinity);
    final prev = List<int>.filled(n, -1);
    final visited = List<bool>.filled(n, false);
    dist[startIdx] = 0.0;

    for (int step = 0; step < n; step++) {
      int u = -1;
      double best = double.infinity;
      for (int i = 0; i < n; i++) {
        if (!visited[i] && dist[i] < best) {
          best = dist[i];
          u = i;
        }
      }
      if (u == -1 || u == endIdx) break;
      visited[u] = true;

      for (final v in _edges[u] ?? const <int>[]) {
        final w = _distanceMeters(_nodes[u], _nodes[v]);
        if (dist[u] + w < dist[v]) {
          dist[v] = dist[u] + w;
          prev[v] = u;
        }
      }
    }

    final chain = <int>[];
    int cur = endIdx;
    while (cur != -1) {
      chain.add(cur);
      if (cur == startIdx) break;
      cur = prev[cur];
    }
    final orderedNodes = chain.reversed.map((idx) => _nodes[idx]).toList();

    final raw = <LatLng>[pickup, ...orderedNodes, destination];
    final deduped = <LatLng>[];
    for (final pt in raw) {
      if (deduped.isEmpty || _distanceMeters(deduped.last, pt) > 6.0) {
        deduped.add(pt);
      }
    }
    if (deduped.length < 2) {
      return [pickup, destination];
    }
    return deduped;
  }

  static int _nearestNodeIndex(LatLng point) {
    int bestIdx = 0;
    double bestDist = double.infinity;
    for (int i = 0; i < _nodes.length; i++) {
      final d = _distanceMeters(point, _nodes[i]);
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  static double _bearingDegrees(LatLng from, LatLng to) {
    final lat1 = from.latitudeInRad;
    final lat2 = to.latitudeInRad;
    final dLon = to.longitudeInRad - from.longitudeInRad;
    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    return (math.atan2(y, x) * 180.0 / math.pi + 360.0) % 360.0;
  }

  static double _distanceMeters(LatLng from, LatLng to) {
    const r = 6371000.0;
    final lat1 = from.latitudeInRad;
    final lat2 = to.latitudeInRad;
    final dLat = to.latitudeInRad - from.latitudeInRad;
    final dLon = to.longitudeInRad - from.longitudeInRad;

    final a = math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLon / 2), 2);
    final c = 2 * math.asin(math.sqrt(a));
    return r * c;
  }

  static double _calculatePolylineDistance(List<LatLng> points) {
    if (points.length < 2) return 0.0;
    double total = 0.0;
    for (int i = 0; i < points.length - 1; i++) {
      total += _distanceMeters(points[i], points[i + 1]);
    }
    return total;
  }
}
