import 'package:latlong2/latlong.dart';

import 'package:e_go/core/mock_pricing.dart';
import 'package:e_go/features/drivers/domain/models/driver_profile.dart';
import 'package:e_go/features/drivers/domain/models/nearby_driver.dart';

/// Data boundary for the nearby-driver map layer.
abstract interface class NearbyDriverRepository {
  Future<List<NearbyDriver>> getNearbyDrivers();
}

/// Jhargram demo fixtures anchored to verified town corridors around
/// `22.454, 86.998` (Station Road, Bus Stand, Bachurdoba, Chandipur,
/// Nutandihi, and Medical College Road).
///
/// Coordinates and patrol paths are illustrative and must never be treated as
/// live driver or real-time telemetry.
class MockNearbyDriverRepository implements NearbyDriverRepository {
  const MockNearbyDriverRepository();

  // Station Road -> Panchmatha -> Station loop (East-West core corridor)
  static const _totoStationRoad = [
    LatLng(22.4544, 86.9982),
    LatLng(22.4535, 86.9960),
    LatLng(22.4508, 86.9936),
    LatLng(22.4525, 86.9958),
  ];

  // Central Bus Stand -> Main Road South -> Kumud Kumari loop
  static const _totoMarketMain = [
    LatLng(22.4508, 86.9936),
    LatLng(22.4482, 86.9932),
    LatLng(22.4465, 86.9930),
    LatLng(22.4492, 86.9942),
  ];

  // Bachurdoba -> Station Chowk loop
  static const _bikeBachurdoba = [
    LatLng(22.4605, 86.9990),
    LatLng(22.4576, 86.9986),
    LatLng(22.4544, 86.9982),
    LatLng(22.4572, 86.9994),
  ];

  // Nutandihi <-> Chandipur loop
  static const _bikeChandipur = [
    LatLng(22.4540, 86.9865),
    LatLng(22.4510, 86.9850),
    LatLng(22.4512, 86.9902),
    LatLng(22.4536, 86.9888),
  ];

  // Kumud Kumari -> Medical College Rd loop
  static const _bikeMedicalRoad = [
    LatLng(22.4465, 86.9930),
    LatLng(22.4445, 86.9875),
    LatLng(22.4425, 86.9810),
    LatLng(22.4450, 86.9868),
  ];

  @override
  Future<List<NearbyDriver>> getNearbyDrivers() async => const [
        NearbyDriver(
          id: 'demo-toto-01',
          vehicleType: VehicleType.toto,
          driverProfile: DemoDriverProfiles.totoOne,
          coordinate: LatLng(22.4544, 86.9982),
          patrolRoute: _totoStationRoad,
          headingDegrees: 246,
          etaMinutes: 3,
        ),
        NearbyDriver(
          id: 'demo-toto-02',
          vehicleType: VehicleType.toto,
          driverProfile: DemoDriverProfiles.totoTwo,
          coordinate: LatLng(22.4508, 86.9936),
          patrolRoute: _totoMarketMain,
          headingDegrees: 188,
          etaMinutes: 4,
        ),
        NearbyDriver(
          id: 'demo-bike-01',
          vehicleType: VehicleType.bike,
          driverProfile: DemoDriverProfiles.bikeOne,
          coordinate: LatLng(22.4605, 86.9990),
          patrolRoute: _bikeBachurdoba,
          headingDegrees: 187,
          etaMinutes: 2,
        ),
        NearbyDriver(
          id: 'demo-bike-02',
          vehicleType: VehicleType.bike,
          driverProfile: DemoDriverProfiles.bikeTwo,
          coordinate: LatLng(22.4540, 86.9865),
          patrolRoute: _bikeChandipur,
          headingDegrees: 205,
          etaMinutes: 3,
        ),
        NearbyDriver(
          id: 'demo-bike-03',
          vehicleType: VehicleType.bike,
          driverProfile: DemoDriverProfiles.bikeThree,
          coordinate: LatLng(22.4465, 86.9930),
          patrolRoute: _bikeMedicalRoad,
          headingDegrees: 248,
          etaMinutes: 4,
        ),
      ];
}
