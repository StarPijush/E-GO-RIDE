import 'package:flutter/material.dart';

/// Demo driver profile shared by map fixtures and booking adapters.
class MockDriver {
  const MockDriver({
    required this.id,
    required this.name,
    required this.rating,
    required this.totalRides,
    required this.vehicleNumber,
    required this.vehicleName,
    required this.vehicleColor,
    required this.avatarIcon,
  });

  final String id;
  final String name;
  final double rating;
  final int totalRides;
  final String vehicleNumber;
  final String vehicleName;
  final String vehicleColor;
  final IconData avatarIcon;
}

/// Demo-only profiles shared by all passenger simulation repositories.
abstract final class DemoDriverProfiles {
  static const bikeOne = MockDriver(
    id: 'driver-001',
    name: 'Rajan Kumar',
    rating: 4.8,
    totalRides: 324,
    vehicleNumber: 'WB 32 D 1234',
    vehicleName: 'Hero Splendor',
    vehicleColor: 'Black',
    avatarIcon: Icons.person,
  );

  static const totoOne = MockDriver(
    id: 'driver-002',
    name: 'Suresh Das',
    rating: 4.6,
    totalRides: 211,
    vehicleNumber: 'WB 32 E 5678',
    vehicleName: 'E-Rickshaw',
    vehicleColor: 'Green',
    avatarIcon: Icons.person,
  );

  static const totoTwo = MockDriver(
    id: 'driver-003',
    name: 'Mina Mahato',
    rating: 4.7,
    totalRides: 176,
    vehicleNumber: 'WB 32 E 7421',
    vehicleName: 'E-Rickshaw',
    vehicleColor: 'Blue',
    avatarIcon: Icons.person,
  );

  static const bikeTwo = MockDriver(
    id: 'driver-004',
    name: 'Arjun Singh',
    rating: 4.9,
    totalRides: 289,
    vehicleNumber: 'WB 32 D 9081',
    vehicleName: 'Commuter Bike',
    vehicleColor: 'Red',
    avatarIcon: Icons.person,
  );

  static const bikeThree = MockDriver(
    id: 'driver-005',
    name: 'Puja Soren',
    rating: 4.8,
    totalRides: 143,
    vehicleNumber: 'WB 32 D 6510',
    vehicleName: 'Commuter Bike',
    vehicleColor: 'Black',
    avatarIcon: Icons.person,
  );
}
