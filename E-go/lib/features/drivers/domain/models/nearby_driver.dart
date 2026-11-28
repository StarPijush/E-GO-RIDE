import 'package:latlong2/latlong.dart';

import 'package:e_go/core/mock_pricing.dart';
import 'package:e_go/features/drivers/domain/models/driver_profile.dart';

/// Availability & trip status of a mock driver in the shared simulation engine.
enum NearbyDriverStatus {
  available,
  assigned,
  arriving,
  arrived,
  onTrip,
}

/// A demo-only driver shown on the passenger map and tracked during active rides.
class NearbyDriver {
  const NearbyDriver({
    required this.id,
    required this.vehicleType,
    required this.driverProfile,
    required this.coordinate,
    required this.patrolRoute,
    this.segmentIndex = 0,
    this.segmentProgress = 0,
    this.headingDegrees = 0,
    this.etaMinutes = 3,
    this.status = NearbyDriverStatus.available,
  });

  final String id;
  final VehicleType vehicleType;
  final MockDriver driverProfile;
  final LatLng coordinate;
  final List<LatLng> patrolRoute;
  final int segmentIndex;
  final double segmentProgress;

  /// Clockwise compass heading in degrees (`0°` = North, `90°` = East).
  final double headingDegrees;

  /// Estimated arrival time to pickup or current target in whole minutes.
  final int etaMinutes;

  final NearbyDriverStatus status;

  bool get isAvailable => status == NearbyDriverStatus.available;

  NearbyDriver copyWith({
    LatLng? coordinate,
    int? segmentIndex,
    double? segmentProgress,
    double? headingDegrees,
    int? etaMinutes,
    NearbyDriverStatus? status,
  }) =>
      NearbyDriver(
        id: id,
        vehicleType: vehicleType,
        driverProfile: driverProfile,
        coordinate: coordinate ?? this.coordinate,
        patrolRoute: patrolRoute,
        segmentIndex: segmentIndex ?? this.segmentIndex,
        segmentProgress: segmentProgress ?? this.segmentProgress,
        headingDegrees: headingDegrees ?? this.headingDegrees,
        etaMinutes: etaMinutes ?? this.etaMinutes,
        status: status ?? this.status,
      );
}
