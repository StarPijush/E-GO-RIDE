import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:e_go/features/location/domain/location_model.dart';

/// E-GO mock data for development.
/// Clearly separated from future API integration.
/// Location: Jhargram, West Bengal, India.
abstract class MockData {
  // Jhargram, West Bengal verified town coordinates (Station Road center)
  static const LatLng jhargramCenter = LatLng(22.4544, 86.9982);
  static const LatLng mockCurrentLocation = LatLng(22.4544, 86.9982);

  // Mock suggested/searchable places in and around Jhargram
  static const List<SuggestedPlace> suggestedPlaces = [
    SuggestedPlace(
      id: 's1',
      name: 'Jhargram Bazar',
      address: 'Main Market Area, Jhargram',
      coordinate: LatLng(22.4562, 86.9942),
      type: PlaceType.market,
    ),
    SuggestedPlace(
      id: 's2',
      name: 'Jhargram Railway Station',
      address: 'Station Road, Jhargram',
      coordinate: LatLng(22.4544, 86.9982),
      type: PlaceType.transport,
    ),
    SuggestedPlace(
      id: 's3',
      name: 'Jhargram Palace',
      address: 'Palace Road, Rajbari, Jhargram',
      coordinate: LatLng(22.4495, 86.9795),
      type: PlaceType.landmark,
    ),
    SuggestedPlace(
      id: 's4',
      name: 'Kendua Market',
      address: 'Kendua, Jhargram',
      coordinate: LatLng(22.4638, 86.9945),
      type: PlaceType.market,
    ),
    SuggestedPlace(
      id: 's5',
      name: 'Jhargram Medical College',
      address: 'Khasjangal, Jhargram',
      coordinate: LatLng(22.4425, 86.9810),
      type: PlaceType.hospital,
    ),
    SuggestedPlace(
      id: 's6',
      name: 'Jhargram Bus Stand',
      address: 'Central Bus Stand, Panchmatha, Jhargram',
      coordinate: LatLng(22.4508, 86.9936),
      type: PlaceType.transport,
    ),
    SuggestedPlace(
      id: 's7',
      name: 'Jhargram College',
      address: 'Raj College Road, Jhargram',
      coordinate: LatLng(22.4465, 86.9930),
      type: PlaceType.education,
    ),
    SuggestedPlace(
      id: 's14',
      name: 'Chandipur',
      address: 'Chandipur, Jhargram',
      coordinate: LatLng(22.4510, 86.9850),
      type: PlaceType.residential,
    ),
    SuggestedPlace(
      id: 's15',
      name: 'Bachurdoba',
      address: 'Bachurdoba, Jhargram',
      coordinate: LatLng(22.4605, 86.9990),
      type: PlaceType.residential,
    ),
    SuggestedPlace(
      id: 's16',
      name: 'Nutandihi',
      address: 'Nutandihi, Jhargram',
      coordinate: LatLng(22.4540, 86.9865),
      type: PlaceType.residential,
    ),
    SuggestedPlace(
      id: 's17',
      name: 'Raghunathpur',
      address: 'Raghunathpur, Jhargram',
      coordinate: LatLng(22.4475, 87.0010),
      type: PlaceType.residential,
    ),
    SuggestedPlace(
      id: 's8',
      name: 'Belpahari',
      address: 'NH-6, Jhargram district',
      coordinate: LatLng(22.5200, 86.9500),
      type: PlaceType.other,
    ),
    SuggestedPlace(
      id: 's9',
      name: 'Lodhasuli',
      address: 'Lodhasuli, Jhargram',
      coordinate: LatLng(22.4350, 86.8700),
      type: PlaceType.residential,
    ),
    SuggestedPlace(
      id: 's10',
      name: 'Binpur',
      address: 'Binpur, Jhargram district',
      coordinate: LatLng(22.5600, 87.0200),
      type: PlaceType.other,
    ),
    SuggestedPlace(
      id: 's11',
      name: 'Sankrail',
      address: 'Sankrail, Jhargram',
      coordinate: LatLng(22.4150, 86.8600),
      type: PlaceType.other,
    ),
    SuggestedPlace(
      id: 's12',
      name: 'Jamboni',
      address: 'Jamboni, Jhargram district',
      coordinate: LatLng(22.5000, 86.9800),
      type: PlaceType.other,
    ),
    SuggestedPlace(
      id: 's13',
      name: 'Kanak Durga Temple',
      address: 'Chilkigarh, Jhargram',
      coordinate: LatLng(22.4633, 86.8122),
      type: PlaceType.landmark,
    ),
  ];

  // Saved home/work locations placeholder
  static const SavedPlace homePlace = SavedPlace(
    id: 'home',
    label: 'Home',
    address: 'Add home address',
    icon: Icons.home,
    type: SavedPlaceType.home,
  );

  static const SavedPlace workPlace = SavedPlace(
    id: 'work',
    label: 'Work',
    address: 'Add work address',
    icon: Icons.work,
    type: SavedPlaceType.work,
  );

  // FAQ for Help & Support
  static const List<FaqItem> faqs = [
    FaqItem(
      question: 'How do I book a ride?',
      answer:
          'Open the app, enter your destination, choose a vehicle (Bike or Toto), and confirm your booking. A driver will be matched to you.',
    ),
    FaqItem(
      question: 'How is the fare calculated?',
      answer:
          'Fares are based on distance and vehicle type. Bike rides start at ₹20 + ₹10/km. Toto rides start at ₹15 + ₹7/km. A small platform fee applies.',
    ),
    FaqItem(
      question: 'Can I cancel a ride?',
      answer:
          'Yes, you can cancel before the driver arrives. Once the trip starts, cancellation is not available.',
    ),
    FaqItem(
      question: 'What payment methods are accepted?',
      answer:
          'Currently cash is accepted. UPI and card payments will be available soon.',
    ),
    FaqItem(
      question: 'How do I contact my driver?',
      answer:
          'Once a driver is assigned, you can call them from the driver details screen.',
    ),
    FaqItem(
      question: 'What is a Toto?',
      answer:
          'A Toto is an electric rickshaw (E-Rickshaw) that can carry up to 3 passengers. It is a popular and affordable mode of transport in Jhargram.',
    ),
    FaqItem(
      question: 'Is E-GO available 24/7?',
      answer:
          'E-GO operates from 6:00 AM to 10:00 PM. Hours may expand as the service grows.',
    ),
  ];
}

class SuggestedPlace {
  const SuggestedPlace({
    required this.id,
    required this.name,
    required this.address,
    required this.coordinate,
    required this.type,
  });

  final String id;
  final String name;
  final String address;
  final LatLng coordinate;
  final PlaceType type;
}

enum SavedPlaceType { home, work, other }

class SavedPlace {
  const SavedPlace({
    required this.id,
    required this.label,
    required this.address,
    required this.icon,
    required this.type,
    this.coordinate,
    this.userId,
    this.isFavourite,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String label;
  final String address;
  final IconData icon;
  final SavedPlaceType type;
  final LatLng? coordinate;
  final String? userId;
  final bool? isFavourite;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isSet => coordinate != null;

  bool get isFavouritePlace =>
      isFavourite ??
      (type == SavedPlaceType.home || type == SavedPlaceType.work);

  SavedPlace copyWith({
    String? id,
    String? label,
    String? address,
    IconData? icon,
    SavedPlaceType? type,
    LatLng? coordinate,
    String? userId,
    bool? isFavourite,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SavedPlace(
      id: id ?? this.id,
      label: label ?? this.label,
      address: address ?? this.address,
      icon: icon ?? this.icon,
      type: type ?? this.type,
      coordinate: coordinate ?? this.coordinate,
      userId: userId ?? this.userId,
      isFavourite: isFavourite ?? this.isFavourite,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class FaqItem {
  const FaqItem({required this.question, required this.answer});
  final String question;
  final String answer;
}
