import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'package:e_go/core/booking_validation.dart';
import 'package:e_go/features/location/domain/location_model.dart';
import 'package:e_go/mock_data/mock_data.dart';

abstract interface class PlaceSearchProvider {
  Future<List<LocationSearchResult>> search(String query);
}

abstract interface class ReverseGeocodingProvider {
  Future<ReverseGeocodeResult?> reverseGeocode(LatLng coordinate);
}

class ReverseGeocodeResult {
  const ReverseGeocodeResult({required this.name, this.address});

  final String name;
  final String? address;
}

/// Explicit no-provider implementation: the UI keeps the selected coordinates
/// and displays them instead of making up an address.
class UnavailableReverseGeocodingProvider implements ReverseGeocodingProvider {
  const UnavailableReverseGeocodingProvider();

  @override
  Future<ReverseGeocodeResult?> reverseGeocode(LatLng coordinate) async => null;
}

/// Bundled Jhargram starter catalog with English and Bengali keyword aliases.
/// Its coordinates are development fixtures for local search and must not be
/// represented as live geocoding data.
class LocalPlaceSearchProvider implements PlaceSearchProvider {
  const LocalPlaceSearchProvider();

  static const Map<String, List<String>> _aliases = {
    's1': ['bazar', 'market', 'bazaar', 'ঝাড়গ্রাম বাজার', 'বাজার'],
    's2': ['station', 'rail', 'railway', 'ser', 'ঝাড়গ্রাম', 'স্টেশন'],
    's3': ['palace', 'rajbari', 'raj palace', 'রাজবাড়ি', 'প্যালেস'],
    's4': ['kendua', 'কেঁদুয়া'],
    's5': ['medical', 'hospital', 'college', 'khasjangal', 'মেডিকেল', 'হাসপাতাল'],
    's6': ['bus', 'stand', 'panchmatha', 'central', 'বাস স্ট্যান্ড', 'পাঁচমাথা'],
    's7': ['college', 'kumud kumari', 'raj college', 'কলেজ'],
    's14': ['chandipur', 'চাঁদিপুর'],
    's15': ['bachurdoba', 'বাছুরডোবা'],
    's16': ['nutandihi', 'নুতনদিহি'],
    's17': ['raghunathpur', 'রঘুনাথপুর'],
    's13': ['temple', 'kanak durga', 'chilkigarh', 'মন্দির', 'কনক দুর্গা'],
  };

  @override
  Future<List<LocationSearchResult>> search(String query) async {
    final normalized = query.trim().toLowerCase();
    return MockData.suggestedPlaces
        .where((place) {
          if (normalized.isEmpty) return true;
          if (place.name.toLowerCase().contains(normalized) ||
              place.address.toLowerCase().contains(normalized)) {
            return true;
          }
          final aliases = _aliases[place.id] ?? const <String>[];
          return aliases.any((alias) => alias.contains(normalized));
        })
        .map(
          (place) => LocationSearchResult(
            id: place.id,
            name: place.name,
            address: place.address,
            coordinate: place.coordinate,
            type: place.type,
            hasUnverifiedCoordinates: true,
          ),
        )
        .toList(growable: false);
  }
}

/// MapTiler client-side key is a public application key, not a server secret.
/// Use a key restricted to the Android package/signing certificate and set it
/// at build time with EGO_MAPTILER_API_KEY. No key means local-only search.
class MapTilerGeocodingProvider
    implements PlaceSearchProvider, ReverseGeocodingProvider {
  MapTilerGeocodingProvider({
    required this.apiKey,
    http.Client? client,
    this.baseUrl = 'https://api.maptiler.com/geocoding',
    this.timeout = const Duration(seconds: 6),
  }) : _client = client ?? _sharedClient;

  static final http.Client _sharedClient = http.Client();

  static const configuredApiKey = String.fromEnvironment(
    'EGO_MAPTILER_API_KEY',
  );
  static const searchProximity = LatLng(22.4544, 86.9982);
  static const _jhargramBounds = '86.55,21.95,87.25,22.85';

  final String apiKey;
  final String baseUrl;
  final Duration timeout;
  final http.Client _client;
  @override
  Future<List<LocationSearchResult>> search(String query) async {
    final normalized = query.trim();
    if (normalized.isEmpty || apiKey.trim().isEmpty) return const [];

    final uri = Uri.parse('$baseUrl/${Uri.encodeComponent(normalized)}.json')
        .replace(
          queryParameters: {
            'key': apiKey,
            'limit': '10',
            'country': 'in',
            'language': 'en',
            'bbox': _jhargramBounds,
            'proximity':
                '${searchProximity.longitude},${searchProximity.latitude}',
          },
        );
    final response = await _client
        .get(uri, headers: const {'User-Agent': 'E-GO-Passenger/0.1'})
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Geocoding provider responded with status ${response.statusCode}',
        uri,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['features'] is! List) {
      throw const FormatException('Invalid geocoding response');
    }

    final unique = <String, LocationSearchResult>{};
    for (final feature in decoded['features'] as List) {
      if (feature is! Map<String, dynamic>) continue;
      final properties = feature['properties'];
      final center =
          feature['center'] ??
          (feature['geometry'] is Map<String, dynamic>
              ? (feature['geometry'] as Map<String, dynamic>)['coordinates']
              : null);
      if (properties is! Map<String, dynamic> ||
          center is! List ||
          center.length < 2 ||
          center[0] is! num ||
          center[1] is! num) {
        continue;
      }

      final coordinate = LatLng(
        (center[1] as num).toDouble(),
        (center[0] as num).toDouble(),
      );
      if (!isValidCoordinate(coordinate)) continue;

      final name =
          _string(properties['name']) ??
          _string(feature['text']) ??
          _string(properties['text']);
      if (name == null || name.isEmpty) continue;
      final id =
          _string(feature['id']) ??
          '${name.toLowerCase()}:${coordinate.latitude.toStringAsFixed(5)},${coordinate.longitude.toStringAsFixed(5)}';
      final address =
          _string(feature['place_name']) ??
          _string(properties['place_name']) ??
          _string(properties['address']) ??
          '';
      final type = _placeType(properties['feature_type']);
      unique.putIfAbsent(
        id,
        () => LocationSearchResult(
          id: id,
          name: name,
          address: address,
          coordinate: coordinate,
          type: type,
        ),
      );
    }
    return unique.values.toList(growable: false);
  }

  @override
  Future<ReverseGeocodeResult?> reverseGeocode(LatLng coordinate) async {
    if (apiKey.trim().isEmpty || !isValidCoordinate(coordinate)) return null;

    final uri = Uri.parse(
      '$baseUrl/${coordinate.longitude},${coordinate.latitude}.json',
    ).replace(queryParameters: {'key': apiKey, 'limit': '1', 'language': 'en'});
    final response = await _client
        .get(uri, headers: const {'User-Agent': 'E-GO-Passenger/0.1'})
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Geocoding provider responded with status ${response.statusCode}',
        uri,
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic> || decoded['features'] is! List) {
      throw const FormatException('Invalid reverse-geocoding response');
    }
    final features = decoded['features'] as List;
    if (features.isEmpty || features.first is! Map<String, dynamic>) {
      return null;
    }
    final feature = features.first as Map<String, dynamic>;
    final properties = feature['properties'];
    if (properties is! Map<String, dynamic>) {
      throw const FormatException('Invalid reverse-geocoding feature');
    }
    final name =
        _string(properties['name']) ??
        _string(feature['text']) ??
        _string(properties['text']);
    if (name == null || name.isEmpty) return null;
    final address =
        _string(feature['place_name']) ??
        _string(properties['place_name']) ??
        _string(properties['address']);
    return ReverseGeocodeResult(name: name, address: address);
  }

  static String? _string(Object? value) {
    if (value is! String) return null;
    final normalized = value.trim();
    return normalized.isEmpty ? null : normalized;
  }

  static PlaceType _placeType(Object? value) {
    final type = value is String ? value.toLowerCase() : '';
    if (type.contains('hospital') || type.contains('clinic')) {
      return PlaceType.hospital;
    }
    if (type.contains('education') ||
        type.contains('school') ||
        type.contains('college')) {
      return PlaceType.education;
    }
    if (type.contains('transport') || type.contains('station')) {
      return PlaceType.transport;
    }
    if (type.contains('market') ||
        type.contains('shop') ||
        type.contains('poi')) {
      return PlaceType.landmark;
    }
    if (type.contains('locality') || type.contains('neighbourhood')) {
      return PlaceType.residential;
    }
    return PlaceType.other;
  }
}

/// Uses live geocoding when configured. If the network/provider fails, retain
/// the bundled catalog as an explicitly local fallback.
class ConfiguredPlaceSearchProvider implements PlaceSearchProvider {
  ConfiguredPlaceSearchProvider({MapTilerGeocodingProvider? remote})
    : _remote =
          remote ??
          (MapTilerGeocodingProvider.configuredApiKey.isEmpty
              ? null
              : MapTilerGeocodingProvider(
                  apiKey: MapTilerGeocodingProvider.configuredApiKey,
                ));

  final MapTilerGeocodingProvider? _remote;
  final LocalPlaceSearchProvider _local = const LocalPlaceSearchProvider();

  @override
  Future<List<LocationSearchResult>> search(String query) async {
    final remote = _remote;
    if (remote == null) return _local.search(query);
    try {
      final live = await remote.search(query);
      final seen = live.map((result) => _dedupeKey(result)).toSet();
      final local = await _local.search(query);
      return [
        ...live,
        ...local.where((result) => seen.add(_dedupeKey(result))),
      ];
    } catch (error, stackTrace) {
      debugPrint('MapTiler search failed; using local places: $error');
      debugPrintStack(stackTrace: stackTrace);
      return _local.search(query);
    }
  }

  String _dedupeKey(LocationSearchResult result) =>
      '${result.name.trim().toLowerCase()}:${result.coordinate.latitude.toStringAsFixed(5)},${result.coordinate.longitude.toStringAsFixed(5)}';
}

class ConfiguredReverseGeocodingProvider implements ReverseGeocodingProvider {
  ConfiguredReverseGeocodingProvider({MapTilerGeocodingProvider? remote})
    : _remote =
          remote ??
          (MapTilerGeocodingProvider.configuredApiKey.isEmpty
              ? null
              : MapTilerGeocodingProvider(
                  apiKey: MapTilerGeocodingProvider.configuredApiKey,
                ));

  final MapTilerGeocodingProvider? _remote;

  @override
  Future<ReverseGeocodeResult?> reverseGeocode(LatLng coordinate) async {
    final remote = _remote;
    if (remote == null) return null;
    return remote.reverseGeocode(coordinate);
  }
}

class LocationRepository {
  LocationRepository({
    PlaceSearchProvider? searchProvider,
    ReverseGeocodingProvider? reverseGeocodingProvider,
  }) : _searchProvider = searchProvider ?? const LocalPlaceSearchProvider(),
       _reverseGeocodingProvider =
           reverseGeocodingProvider ??
           const UnavailableReverseGeocodingProvider();

  final PlaceSearchProvider _searchProvider;
  final ReverseGeocodingProvider _reverseGeocodingProvider;

  Future<List<LocationSearchResult>> searchPlaces(String query) =>
      _searchProvider.search(query);

  Future<ReverseGeocodeResult?> reverseGeocode(LatLng coordinate) =>
      _reverseGeocodingProvider.reverseGeocode(coordinate);
}
