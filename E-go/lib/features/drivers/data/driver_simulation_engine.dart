import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import 'package:e_go/core/mock_pricing.dart';
import 'package:e_go/features/drivers/data/nearby_driver_repository.dart';
import 'package:e_go/features/drivers/domain/models/nearby_driver.dart';

/// Deterministic, presentation-independent movement & tracking engine for
/// shared demo map drivers.
class DriverSimulationEngine extends ChangeNotifier {
  DriverSimulationEngine({
    required NearbyDriverRepository repository,
    this.tickInterval = const Duration(milliseconds: 450),
    this.segmentStep = 0.025,
    DateTime Function()? clock,
  })  : _repository = repository,
        _clock = clock ?? DateTime.now;

  final NearbyDriverRepository _repository;
  final Duration tickInterval;
  final double segmentStep;
  final DateTime Function() _clock;
  final List<NearbyDriver> _drivers = [];
  Timer? _timer;
  bool _loaded = false;
  bool _isRunning = false;
  DateTime? _lastTickAt;

  List<NearbyDriver> get drivers => List.unmodifiable(_drivers);
  bool get isRunning => _isRunning;
  DateTime? get lastTickAt => _lastTickAt;

  /// Computes clockwise compass bearing from [from] to [to] in `[0, 360)`.
  static double computeBearingDegrees(LatLng from, LatLng to) {
    if (from.latitude == to.latitude && from.longitude == to.longitude) {
      return 0.0;
    }
    final lat1 = from.latitudeInRad;
    final lat2 = to.latitudeInRad;
    final dLon = to.longitudeInRad - from.longitudeInRad;
    final y = math.sin(dLon) * math.cos(lat2);
    final x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLon);
    final radians = math.atan2(y, x);
    return (radians * 180.0 / math.pi + 360.0) % 360.0;
  }

  /// Estimates pickup arrival ETA in whole minutes for [driver] heading to [target].
  static int etaMinutesFor(NearbyDriver driver, LatLng target) {
    const distance = Distance();
    final meters = distance.as(LengthUnit.Meter, driver.coordinate, target);
    final speedKmh = driver.vehicleType == VehicleType.bike ? 21.0 : 15.0;
    final mins = ((meters / 1000.0) / speedKmh * 60.0).ceil();
    return mins.clamp(2, 18);
  }

  /// Estimates arrival ETA across the nearest available driver of [vehicleType].
  int estimatedPickupEta(VehicleType vehicleType, LatLng? pickup) {
    final nearest = nearestDriver(vehicleType, pickup);
    if (nearest == null || pickup == null) {
      return vehicleType == VehicleType.bike ? 3 : 4;
    }
    return etaMinutesFor(nearest, pickup);
  }

  NearbyDriver? nearestDriver(VehicleType vehicleType, LatLng? pickup) {
    final candidates = _drivers
        .where(
          (driver) =>
              driver.vehicleType == vehicleType &&
              driver.status == NearbyDriverStatus.available,
        )
        .toList();
    // Fall back to any matching type if all are temporarily busy
    final pool = candidates.isNotEmpty
        ? candidates
        : _drivers.where((d) => d.vehicleType == vehicleType).toList();
    if (pool.isEmpty || pickup == null) {
      return pool.isEmpty ? null : pool.first;
    }
    const distance = Distance();
    pool.sort(
      (a, b) => distance
          .as(LengthUnit.Meter, pickup, a.coordinate)
          .compareTo(distance.as(LengthUnit.Meter, pickup, b.coordinate)),
    );
    return pool.first;
  }

  NearbyDriver? driverById(String? id) {
    if (id == null) return null;
    for (final driver in _drivers) {
      if (driver.id == id) return driver;
    }
    return null;
  }

  Future<void> start() async {
    if (_isRunning) return;
    _isRunning = true;
    if (!_loaded) {
      final fixtures = await _repository.getNearbyDrivers();
      if (!_isRunning) return;
      _drivers
        ..clear()
        ..addAll(fixtures);
      _loaded = true;
      _lastTickAt = _clock();
      notifyListeners();
    }
    _timer = Timer.periodic(tickInterval, (_) => tick());
  }

  /// Advances every available patrolling driver once.
  /// Drivers currently assigned to an active trip hold their explicit trip coordinates.
  void tick() {
    if (!_isRunning || _drivers.isEmpty) return;
    _lastTickAt = _clock();
    for (var index = 0; index < _drivers.length; index++) {
      final driver = _drivers[index];
      if (!driver.isAvailable) continue;

      final path = driver.patrolRoute;
      if (path.length < 2) continue;

      var nextProgress = driver.segmentProgress + segmentStep;
      var nextSegment = driver.segmentIndex;
      if (nextProgress >= 1) {
        nextProgress -= 1;
        nextSegment = (nextSegment + 1) % path.length;
      }
      final start = path[nextSegment];
      final end = path[(nextSegment + 1) % path.length];
      final nextCoordinate = LatLng(
        start.latitude + (end.latitude - start.latitude) * nextProgress,
        start.longitude + (end.longitude - start.longitude) * nextProgress,
      );
      _drivers[index] = driver.copyWith(
        coordinate: nextCoordinate,
        segmentIndex: nextSegment,
        segmentProgress: nextProgress,
        headingDegrees: computeBearingDegrees(start, end),
      );
    }
    notifyListeners();
  }

  /// Marks [driverId] with an active ride [status], optional [coordinate], and [headingDegrees].
  void updateDriverState({
    required String driverId,
    NearbyDriverStatus? status,
    LatLng? coordinate,
    double? headingDegrees,
    int? etaMinutes,
  }) {
    final index = _drivers.indexWhere((d) => d.id == driverId);
    if (index < 0) return;
    final current = _drivers[index];
    final nextCoord = coordinate ?? current.coordinate;
    final nextHeading = headingDegrees ??
        (coordinate != null && coordinate != current.coordinate
            ? computeBearingDegrees(current.coordinate, coordinate)
            : current.headingDegrees);
    _drivers[index] = current.copyWith(
      status: status ?? current.status,
      coordinate: nextCoord,
      headingDegrees: nextHeading,
      etaMinutes: etaMinutes ?? current.etaMinutes,
    );
    notifyListeners();
  }

  /// Releases all drivers back to patrolling `available` state after trip completion/cancellation.
  void releaseAllDrivers() {
    var changed = false;
    for (var i = 0; i < _drivers.length; i++) {
      if (_drivers[i].status != NearbyDriverStatus.available) {
        _drivers[i] = _drivers[i].copyWith(
          status: NearbyDriverStatus.available,
        );
        changed = true;
      }
    }
    if (changed) notifyListeners();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
