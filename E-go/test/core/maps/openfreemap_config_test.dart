import 'package:flutter_test/flutter_test.dart';
import 'package:e_go/core/maps/openfreemap_config.dart';

void main() {
  group('OpenFreeMapConfig', () {
    test('is always configured (no API key needed)', () {
      expect(OpenFreeMapConfig.isConfigured, isTrue);
    });

    test('active style URL is a valid HTTPS OpenFreeMap endpoint', () {
      expect(OpenFreeMapConfig.styleUrl,
          startsWith('https://tiles.openfreemap.org/styles/'));
    });

    test('attribution contains required credits', () {
      expect(OpenFreeMapConfig.attribution, contains('OpenStreetMap'));
      expect(OpenFreeMapConfig.attribution, contains('OpenFreeMap'));
    });

    test('all styles have distinct URLs', () {
      final urls = OpenFreeMapStyle.values.map((s) => s.url).toSet();
      expect(urls.length, OpenFreeMapStyle.values.length);
    });

    test('Jhargram coordinates are within expected bounds', () {
      // Jhargram town is approximately 22.45°N, 86.99°E
      expect(OpenFreeMapConfig.jhargramLat, closeTo(22.454, 0.01));
      expect(OpenFreeMapConfig.jhargramLon, closeTo(86.998, 0.01));
    });
  });
}
