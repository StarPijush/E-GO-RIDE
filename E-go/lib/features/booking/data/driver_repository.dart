// E-GO mock driver repository.
// Returns simulated driver information.
// No real driver dispatch — demo data only.

import 'package:e_go/features/drivers/domain/models/driver_profile.dart';

export 'package:e_go/features/drivers/domain/models/driver_profile.dart';

abstract class DriverRepository {
  Future<MockDriver> getAssignedDriver();
  Future<MockDriver> getAssignedTotoDriver();
}

class MockDriverRepository implements DriverRepository {
  /// Returns a simulated assigned driver.
  /// All data is demo data — no real driver is dispatched.
  @override
  Future<MockDriver> getAssignedDriver() async {
    await Future.delayed(const Duration(seconds: 2));
    return demoBikeDriver;
  }

  @override
  Future<MockDriver> getAssignedTotoDriver() async {
    await Future.delayed(const Duration(seconds: 2));
    return demoTotoDriver;
  }

  static const MockDriver demoBikeDriver = DemoDriverProfiles.bikeOne;
  static const MockDriver demoTotoDriver = DemoDriverProfiles.totoOne;
  static const MockDriver demoTotoDriverTwo = DemoDriverProfiles.totoTwo;
  static const MockDriver demoBikeDriverTwo = DemoDriverProfiles.bikeTwo;
  static const MockDriver demoBikeDriverThree = DemoDriverProfiles.bikeThree;
}
