import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

import 'package:e_go/core/mock_pricing.dart';
import 'package:e_go/features/drivers/data/driver_simulation_engine.dart';
import 'package:e_go/features/drivers/data/nearby_driver_repository.dart';
import 'package:e_go/features/drivers/domain/models/nearby_driver.dart';

void main() {
  test('Jhargram mock fixtures include nearby Toto and bike drivers in town', () async {
    final drivers = await const MockNearbyDriverRepository().getNearbyDrivers();

    expect(
      drivers.where((driver) => driver.vehicleType == VehicleType.toto),
      hasLength(2),
    );
    expect(
      drivers.where((driver) => driver.vehicleType == VehicleType.bike),
      hasLength(3),
    );
    expect(drivers.map((driver) => driver.id).toSet(), hasLength(5));
    // All town drivers sit around verified Jhargram coords (~22.45°N, ~86.99°E)
    for (final driver in drivers) {
      expect(driver.coordinate.latitude, inInclusiveRange(22.44, 22.47));
      expect(driver.coordinate.longitude, inInclusiveRange(86.97, 87.01));
    }
  });

  test(
    'simulation tick moves drivers with bearing heading and injectable clock',
    () async {
      var now = DateTime(2026, 11, 28, 9, 0, 0);
      final engine = DriverSimulationEngine(
        repository: const MockNearbyDriverRepository(),
        tickInterval: const Duration(hours: 1),
        segmentStep: 0.5,
        clock: () => now,
      );
      addTearDown(engine.dispose);

      await engine.start();
      final before = engine.drivers.first.coordinate;
      now = now.add(const Duration(seconds: 2));
      engine.tick();
      final after = engine.drivers.first.coordinate;

      expect(after, isNot(equals(before)));
      // demo-toto-01 moves from (22.4544, 86.9982) midpoint toward (22.4535, 86.9960)
      expect(after.latitude, closeTo(22.45395, 0.0001));
      expect(after.longitude, closeTo(86.9971, 0.0001));
      expect(engine.drivers.first.headingDegrees, inInclusiveRange(200, 270));
      expect(engine.lastTickAt, now);
    },
  );

  test('stopped simulation does not advance positions', () async {
    final engine = DriverSimulationEngine(
      repository: const MockNearbyDriverRepository(),
      tickInterval: const Duration(hours: 1),
      segmentStep: 0.5,
    );
    addTearDown(engine.dispose);

    await engine.start();
    engine.stop();
    final before = engine.drivers.first.coordinate;
    engine.tick();

    expect(engine.drivers.first.coordinate, before);
  });

  test(
    'matching selects closest available vehicle, locks on trip, and computes ETA',
    () async {
      final engine = DriverSimulationEngine(
        repository: const MockNearbyDriverRepository(),
        tickInterval: const Duration(hours: 1),
      );
      addTearDown(engine.dispose);

      await engine.start();
      // Near Central Bus Stand (22.4508, 86.9936) -> demo-toto-02 starts there
      final driver = engine.nearestDriver(
        VehicleType.toto,
        const LatLng(22.4505, 86.9935),
      );

      expect(driver?.id, 'demo-toto-02');
      expect(driver?.driverProfile.id, 'driver-003');
      expect(
        DriverSimulationEngine.etaMinutesFor(
          driver!,
          const LatLng(22.4544, 86.9982),
        ),
        inInclusiveRange(2, 10),
      );

      // Assigning driver excludes it from patrol ticks until released
      engine.updateDriverState(
        driverId: 'demo-toto-02',
        status: NearbyDriverStatus.arriving,
        coordinate: const LatLng(22.4515, 86.9945),
        headingDegrees: 42,
      );
      engine.tick();
      final assigned = engine.driverById('demo-toto-02');
      expect(assigned?.coordinate, const LatLng(22.4515, 86.9945));
      expect(assigned?.headingDegrees, 42);

      engine.releaseAllDrivers();
      expect(engine.driverById('demo-toto-02')?.isAvailable, isTrue);
    },
  );
}
