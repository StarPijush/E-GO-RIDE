import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:e_go/core/maps/ego_map_view.dart';
import 'package:e_go/core/maps/openfreemap_config.dart';

void main() {
  group('EGoMapView (test surface)', () {
    testWidgets('renders test surface with child', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox.expand(
            child: EGoMapView(
              initialCenter: const LatLng(
                OpenFreeMapConfig.jhargramLat,
                OpenFreeMapConfig.jhargramLon,
              ),
              surfaceBuilder: (_) => const ColoredBox(
                color: Color(0xFFE8EDE2),
                child: Center(child: Text('Map Placeholder')),
              ),
              child: const Align(
                alignment: Alignment.topCenter,
                child: Text('Overlay'),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Map Placeholder'), findsOneWidget);
      expect(find.text('Overlay'), findsOneWidget);
    });

    testWidgets('renders without child', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox.expand(
            child: EGoMapView(
              initialCenter: const LatLng(22.454, 86.998),
              surfaceBuilder: (_) => const SizedBox.expand(),
            ),
          ),
        ),
      );

      expect(find.byType(EGoMapView), findsOneWidget);
    });
  });

  group('EGoMapMarker', () {
    test('holds coordinate, color and label', () {
      const marker = EGoMapMarker(
        coordinate: LatLng(22.4544, 86.9982),
        color: Color(0xFF142B45),
        label: 'P',
      );
      expect(marker.coordinate.latitude, 22.4544);
      expect(marker.coordinate.longitude, 86.9982);
      expect(marker.label, 'P');
      expect(marker.radius, 8.0);
    });
  });

  group('EGoMapController', () {
    test('isAttached is false before attach', () {
      final controller = EGoMapController();
      expect(controller.isAttached, isFalse);
    });
  });

  group('OpenFreeMapConfig', () {
    test('is always configured', () {
      expect(OpenFreeMapConfig.isConfigured, isTrue);
    });
  });
}
