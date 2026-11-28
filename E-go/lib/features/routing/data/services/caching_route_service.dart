import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';
import 'package:e_go/core/mock_pricing.dart';
import '../../domain/models/route_result.dart';
import '../../domain/services/route_service.dart';
import 'jhargram_road_network_service.dart';
import 'osrm_route_service.dart';
import 'platform_env.dart';

/// Route service wrapper featuring:
/// - In-memory LRU route cache
/// - Request deduplication (in-flight request sharing)
/// - Debug-only fallback to the local Jhargram route simulator
/// - Explicit route-unavailable results when providers fail
class CompositeRouteService implements RouteService {
  CompositeRouteService({
    RouteService? primaryService,
    RouteService? fallbackService,
    bool? allowSyntheticFallback,
  }) : _primary = primaryService ?? _defaultPrimaryService(),
       _fallback = fallbackService ?? const JhargramRoadNetworkService(),
       _allowSyntheticFallback = allowSyntheticFallback ?? kDebugMode;

  final RouteService _primary;
  final RouteService _fallback;
  final bool _allowSyntheticFallback;

  @override
  String get cacheIdentity =>
      'composite:${_primary.cacheIdentity}:synthetic=$_allowSyntheticFallback';

  final Map<String, RouteResult> _cache = {};
  final Map<String, Future<RouteResult>> _inFlight = {};

  static const int _maxCacheEntries = 64;

  String _cacheKey(
    LatLng pickup,
    LatLng destination,
    VehicleType? vehicleType,
  ) {
    return '${pickup.latitude.toStringAsFixed(6)},${pickup.longitude.toStringAsFixed(6)}->'
        '${destination.latitude.toStringAsFixed(6)},${destination.longitude.toStringAsFixed(6)}'
        ':${vehicleType?.name ?? 'default'}'
        '|primary:${_primary.cacheIdentity}|fallback:${_fallback.cacheIdentity}'
        '|synthetic:$_allowSyntheticFallback';
  }

  @override
  Future<RouteResult> calculateRoute({
    required LatLng pickup,
    required LatLng destination,
    VehicleType? vehicleType,
  }) async {
    final key = _cacheKey(pickup, destination, vehicleType);

    // 1. Check in-memory cache
    if (_cache.containsKey(key)) {
      final cached = _cache[key]!;
      final age = DateTime.now().difference(cached.timestamp);
      if (!age.isNegative && age < const Duration(minutes: 30)) {
        _cache.remove(key);
        _cache[key] = cached;
        return RouteResult(
          geometry: cached.geometry,
          distanceMeters: cached.distanceMeters,
          durationSeconds: cached.durationSeconds,
          bounds: cached.bounds,
          isSuccess: cached.isSuccess,
          errorMessage: cached.errorMessage,
          providerName: '${cached.providerName} (Cached)',
          timestamp: cached.timestamp,
          isFromCache: true,
          isSimulated: cached.isSimulated,
        );
      }
      _cache.remove(key);
    }

    // 2. In-flight request deduplication
    if (_inFlight.containsKey(key)) {
      return _inFlight[key]!;
    }

    final future = _executeRouting(
      pickup: pickup,
      destination: destination,
      vehicleType: vehicleType,
    );

    _inFlight[key] = future;

    try {
      final result = await future;
      if (result.isSuccess) {
        if (_cache.length >= _maxCacheEntries) {
          _cache.remove(_cache.keys.first);
        }
        _cache[key] = result;
      }
      return result;
    } finally {
      _inFlight.remove(key);
    }
  }

  Future<RouteResult> _executeRouting({
    required LatLng pickup,
    required LatLng destination,
    VehicleType? vehicleType,
  }) async {
    // In flutter test environments, immediately route via local road network
    if (_allowSyntheticFallback && isFlutterTest()) {
      return await _fallback.calculateRoute(
        pickup: pickup,
        destination: destination,
        vehicleType: vehicleType,
      );
    }

    try {
      return await _primary.calculateRoute(
        pickup: pickup,
        destination: destination,
        vehicleType: vehicleType,
      );
    } catch (_) {
      if (_allowSyntheticFallback) {
        try {
          return await _fallback.calculateRoute(
            pickup: pickup,
            destination: destination,
            vehicleType: vehicleType,
          );
        } catch (_) {
          // Fall through to one explicit unavailable result.
        }
      }
      return RouteResult.failed(
        errorMessage: 'Live route service is unavailable. Please try again.',
        pickup: pickup,
        destination: destination,
        providerName: 'Live route service',
      );
    }
  }

  /// Clears route cache.
  void clearCache() => _cache.clear();
}

RouteService _defaultPrimaryService() =>
    kDebugMode ? OsrmRouteService() : const UnavailableRouteService();

class UnavailableRouteService implements RouteService {
  const UnavailableRouteService();

  @override
  String get cacheIdentity => 'routing-not-configured';

  @override
  Future<RouteResult> calculateRoute({
    required LatLng pickup,
    required LatLng destination,
    VehicleType? vehicleType,
  }) async => RouteResult.failed(
    errorMessage: 'Live route service is not configured for this build.',
    pickup: pickup,
    destination: destination,
    providerName: 'Unavailable',
  );
}
