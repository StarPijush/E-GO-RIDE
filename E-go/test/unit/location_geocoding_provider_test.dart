import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'package:e_go/features/location/data/location_repository.dart';

void main() {
  group('MapTilerGeocodingProvider', () {
    test(
      'searches with Jhargram bias and parses unique valid results',
      () async {
        Uri? requestedUri;
        final client = _MockClient((request) async {
          requestedUri = request.url;
          return http.Response(
            jsonEncode({
              'features': [
                _feature('poi.station', 'Jhargram Station', 86.995, 22.453),
                _feature('poi.station', 'Duplicate Station', 86.995, 22.453),
                _feature('poi.invalid', 'Invalid', 200, 22.45),
                {
                  'id': 'broken',
                  'center': [86.9, 22.4],
                },
              ],
            }),
            200,
          );
        });
        final provider = MapTilerGeocodingProvider(
          apiKey: 'restricted-public-key',
          client: client,
        );

        final results = await provider.search(' station ');

        expect(requestedUri!.path, contains('/station.json'));
        expect(requestedUri!.queryParameters['country'], 'in');
        expect(requestedUri!.queryParameters['bbox'], isNotEmpty);
        expect(requestedUri!.queryParameters['proximity'], contains('86.9'));
        expect(results, hasLength(1));
        expect(results.single.name, 'Jhargram Station');
        expect(results.single.address, 'Jhargram Station, Jhargram');
        expect(results.single.coordinate, const LatLng(22.453, 86.995));
      },
    );

    test('reverse geocodes coordinates and accepts a null result', () async {
      var requestCount = 0;
      final client = _MockClient((request) async {
        requestCount++;
        if (requestCount == 1) {
          return http.Response(
            jsonEncode({
              'features': [
                {
                  ..._feature('locality.jhargram', 'Jhargram', 86.9, 22.45),
                  'place_name': 'Jhargram, West Bengal, India',
                },
              ],
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'features': []}), 200);
      });
      final provider = MapTilerGeocodingProvider(
        apiKey: 'restricted-public-key',
        client: client,
      );

      final result = await provider.reverseGeocode(const LatLng(22.45, 86.9));
      final missing = await provider.reverseGeocode(const LatLng(22.46, 86.91));

      expect(result?.name, 'Jhargram');
      expect(result?.address, 'Jhargram, West Bengal, India');
      expect(missing, isNull);
    });

    test('throws for malformed and unsuccessful provider responses', () async {
      final client = _MockClient(
        (request) async => http.Response('not json', 200),
      );
      final provider = MapTilerGeocodingProvider(
        apiKey: 'restricted-public-key',
        client: client,
      );
      await expectLater(provider.search('Jhargram'), throwsFormatException);

      final failingProvider = MapTilerGeocodingProvider(
        apiKey: 'restricted-public-key',
        client: _MockClient((request) async => http.Response('', 503)),
      );
      await expectLater(
        failingProvider.reverseGeocode(const LatLng(22.45, 86.9)),
        throwsA(isA<http.ClientException>()),
      );
    });
  });

  test(
    'configured search falls back to catalog with unverified marker',
    () async {
      final provider = ConfiguredPlaceSearchProvider(
        remote: MapTilerGeocodingProvider(
          apiKey: 'restricted-public-key',
          client: _MockClient((request) async => http.Response('', 503)),
        ),
      );

      final results = await provider.search('Station');

      expect(results, isNotEmpty);
      expect(results.first.name, contains('Station'));
      expect(results.first.hasUnverifiedCoordinates, isTrue);
    },
  );
}

Map<String, Object?> _feature(String id, String name, double lon, double lat) =>
    {
      'id': id,
      'text': name,
      'place_name': '$name, Jhargram',
      'center': [lon, lat],
      'properties': {'name': name, 'feature_type': 'poi'},
    };

class _MockClient extends http.BaseClient {
  _MockClient(this.respond);

  final Future<http.Response> Function(http.Request request) respond;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final response = await respond(request as http.Request);
    return http.StreamedResponse(
      Stream<List<int>>.value(utf8.encode(response.body)),
      response.statusCode,
      headers: response.headers,
    );
  }
}
