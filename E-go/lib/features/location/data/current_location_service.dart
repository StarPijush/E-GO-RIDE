// Current-location access for the customer app.
//
// GPS access stays behind this service so widgets and booking state do not
// depend directly on Geolocator.

import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';

enum CurrentLocationStatus { available, unavailable, permissionDenied, error }

class CurrentLocationResult {
  const CurrentLocationResult._({
    required this.status,
    this.coordinate,
    this.accuracy,
    this.speed,
    this.heading,
    this.timestamp,
    this.message,
  });

  const CurrentLocationResult.available(
    LatLng coordinate, {
    double? accuracy,
    double? speed,
    double? heading,
    DateTime? timestamp,
  }) : this._(
         status: CurrentLocationStatus.available,
         coordinate: coordinate,
         accuracy: accuracy,
         speed: speed,
         heading: heading,
         timestamp: timestamp,
       );

  const CurrentLocationResult.unavailable([
    String message =
        'Current location is not available. Choose your pickup manually.',
  ]) : this._(
         status: CurrentLocationStatus.unavailable,
         message: message,
       );

  const CurrentLocationResult.permissionDenied([
    String message =
        'Location permission was denied. Choose your pickup manually.',
  ]) : this._(
         status: CurrentLocationStatus.permissionDenied,
         message: message,
       );

  const CurrentLocationResult.error([
    String message = 'Could not get your current location. Try again.',
  ]) : this._(
         status: CurrentLocationStatus.error,
         message: message,
       );

  final CurrentLocationStatus status;
  final LatLng? coordinate;
  final double? accuracy;
  final double? speed;
  final double? heading;
  final DateTime? timestamp;
  final String? message;

  bool get isAvailable =>
      status == CurrentLocationStatus.available && coordinate != null;
}

abstract class CurrentLocationService {
  Future<CurrentLocationResult> getCurrentLocation();
}

class UnavailableCurrentLocationService implements CurrentLocationService {
  const UnavailableCurrentLocationService();

  @override
  Future<CurrentLocationResult> getCurrentLocation() async =>
      const CurrentLocationResult.unavailable();
}

class GeolocatorCurrentLocationService implements CurrentLocationService {
  const GeolocatorCurrentLocationService({
    this.accuracy = LocationAccuracy.high,
    this.maxAccuracyMeters = 100,
    this.maxAge = const Duration(minutes: 2),
    this.futureLeeway = const Duration(seconds: 30),
  });

  final LocationAccuracy accuracy;
  final double maxAccuracyMeters;
  final Duration maxAge;
  final Duration futureLeeway;

  @override
  Future<CurrentLocationResult> getCurrentLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const CurrentLocationResult.unavailable(
        'Turn on device location services, then try again.',
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return CurrentLocationResult.permissionDenied(
        permission == LocationPermission.deniedForever
            ? 'Allow location access in app settings, or choose your pickup manually.'
            : 'Location permission was denied. Choose your pickup manually.',
      );
    }
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      return const CurrentLocationResult.permissionDenied();
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: accuracy,
          timeLimit: const Duration(seconds: 12),
        ),
      );
      if (!position.latitude.isFinite ||
          !position.longitude.isFinite ||
          position.latitude < -90 ||
          position.latitude > 90 ||
          position.longitude < -180 ||
          position.longitude > 180 ||
          !position.accuracy.isFinite ||
          position.accuracy <= 0 ||
          position.accuracy > maxAccuracyMeters ||
          position.timestamp.isBefore(DateTime.now().subtract(maxAge)) ||
          position.timestamp.isAfter(DateTime.now().add(futureLeeway))) {
        return const CurrentLocationResult.error(
          'The location fix is inaccurate or out of date. Try again or choose your pickup manually.',
        );
      }
      return CurrentLocationResult.available(
        LatLng(position.latitude, position.longitude),
        accuracy: position.accuracy,
        speed: position.speed,
        heading: position.heading,
        timestamp: position.timestamp,
      );
    } catch (_) {
      return const CurrentLocationResult.error();
    }
  }
}
