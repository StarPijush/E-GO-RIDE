import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

/// Domain model for location search results.
class LocationSearchResult {
  const LocationSearchResult({
    required this.id,
    required this.name,
    required this.address,
    required this.coordinate,
    this.type = PlaceType.other,
    this.hasUnverifiedCoordinates = false,
  });

  final String id;
  final String name;
  final String address;
  final LatLng coordinate;
  final PlaceType type;

  /// True for bundled catalog entries whose geographic points were not
  /// independently checked against a current authoritative source.
  final bool hasUnverifiedCoordinates;
}

enum PlaceType {
  market,
  transport,
  landmark,
  hospital,
  education,
  residential,
  other,
}

/// Shared icon mapping for location lists.
IconData iconForPlaceType(PlaceType type) {
  switch (type) {
    case PlaceType.market:
      return Icons.storefront;
    case PlaceType.transport:
      return Icons.train;
    case PlaceType.landmark:
      return Icons.account_balance;
    case PlaceType.hospital:
      return Icons.local_hospital;
    case PlaceType.education:
      return Icons.school;
    case PlaceType.residential:
      return Icons.home;
    case PlaceType.other:
      return Icons.place;
  }
}

/// Domain model for a saved/recent location.
class SavedLocation {
  const SavedLocation({
    required this.id,
    required this.label,
    this.subtitle,
    required this.coordinate,
    this.icon,
    this.type = PlaceType.other,
    this.createdAt,
  });

  final String id;
  final String label;
  final String? subtitle;
  final LatLng coordinate;
  final IconData? icon;
  final PlaceType type;
  final DateTime? createdAt;
}

/// Domain model for current location state.
class CurrentLocationState {
  const CurrentLocationState({
    this.coordinate,
    this.accuracy,
    this.isLoading = false,
    this.error,
    this.lastUpdated,
  });

  final LatLng? coordinate;
  final double? accuracy;
  final bool isLoading;
  final String? error;
  final DateTime? lastUpdated;

  CurrentLocationState copyWith({
    LatLng? coordinate,
    double? accuracy,
    bool? isLoading,
    String? error,
    DateTime? lastUpdated,
  }) {
    return CurrentLocationState(
      coordinate: coordinate ?? this.coordinate,
      accuracy: accuracy ?? this.accuracy,
      isLoading: isLoading ?? this.isLoading,
      error: error ?? this.error,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }
}
