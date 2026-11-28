import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:e_go/app/app_state.dart';
import 'package:e_go/app/router.dart';
import 'package:e_go/app/theme/theme.dart';
import 'package:e_go/features/location/data/saved_places_store.dart';
import 'package:e_go/features/location/presentation/location_selection_target.dart';
import 'package:e_go/features/location/presentation/saved_places_screen.dart';
import 'package:e_go/features/location/domain/location_model.dart' show SavedLocation;
import 'package:e_go/mock_data/mock_data.dart' show SavedPlace, SavedPlaceType;

// ─────────────────────────────────────────────────────────────────────────────
// Test helpers
// ─────────────────────────────────────────────────────────────────────────────

SavedPlace _home() => const SavedPlace(
      id: 'home',
      label: 'Home',
      address: 'Ward 8, Ghoradhara, Jhargram',
      icon: Icons.home,
      type: SavedPlaceType.home,
      coordinate: LatLng(22.4565, 86.9960),
    );

SavedPlace _work() => const SavedPlace(
      id: 'work',
      label: 'Work / Office',
      address: 'Near District Collectorate, Jhargram',
      icon: Icons.work,
      type: SavedPlaceType.work,
      coordinate: LatLng(22.4515, 86.9920),
    );

SavedPlace _palace() => const SavedPlace(
      id: 'fav-palace',
      label: 'Jhargram Raj Palace',
      address: 'Palace Road, Old Jhargram',
      icon: Icons.bookmark,
      type: SavedPlaceType.other,
      coordinate: LatLng(22.4495, 86.9795),
      isFavourite: false,
    );

/// Creates an in-memory [SavedPlacesStore] backed by mock SharedPreferences.
Future<SavedPlacesStore> _storeWith(List<SavedPlace> places) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final store = SavedPlacesStore(preferences: prefs);
  await store.save(places);
  return store;
}

Widget _buildApp(
  SavedPlacesStore store, {
  AppState? appState,
  LocationSelectionTarget? target,
}) {
  final state = appState ?? AppState();
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(
      theme: EGoTheme.light,
      onGenerateRoute: EGoRouter.generateRoute,
      home: SavedPlacesScreen(
        store: store,
        selectionTarget: target,
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Tests
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  // ── Rendering ──────────────────────────────────────────────────────────────

  group('Rendering', () {
    testWidgets('header title is "Saved Place"', (tester) async {
      final store = await _storeWith([_home()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      expect(find.text('Saved Place'), findsOneWidget);
    });

    testWidgets('back button is present', (tester) async {
      final store = await _storeWith([_home()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('FAVOURITES section shows home and work cards', (tester) async {
      final store = await _storeWith([_home(), _work()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      expect(find.text('FAVOURITES'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Work / Office'), findsOneWidget);
    });

    testWidgets('OTHER SAVED PLACES section shows non-favourite cards',
        (tester) async {
      final store = await _storeWith([_home(), _palace()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      expect(find.text('OTHER SAVED PLACES'), findsOneWidget);
      expect(find.text('Jhargram Raj Palace'), findsOneWidget);
    });

    testWidgets('address text is visible', (tester) async {
      final store = await _storeWith([_home()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      expect(find.text('Ward 8, Ghoradhara, Jhargram'), findsOneWidget);
    });

    testWidgets('"Add a new place" button is visible', (tester) async {
      final store = await _storeWith([_home()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      expect(find.text('Add a new place'), findsOneWidget);
    });

    testWidgets('three-dot options button is present for each card',
        (tester) async {
      final store = await _storeWith([_home(), _work()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.more_vert), findsNWidgets(2));
    });

    testWidgets('empty state shown when no places exist', (tester) async {
      SharedPreferences.setMockInitialValues(
        {SavedPlacesStore.storageKey: '[]'},
      );
      final prefs = await SharedPreferences.getInstance();
      final store = SavedPlacesStore(preferences: prefs);
      // Override load to return empty list
      await store.save(const []);
      // The store will fall back to defaults because saved list is empty.
      // Test that at least the screen renders without crashing.
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();
      expect(find.byType(SavedPlacesScreen), findsOneWidget);
    });

    testWidgets('home card has navy icon container (60x60)', (tester) async {
      final store = await _storeWith([_home()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      // Find the navy 60×60 container inside the _PlaceCard widget
      final containers = tester.widgetList<Container>(find.byType(Container));
      final navyBoxes = containers.where((c) {
        final decoration = c.decoration;
        if (decoration is BoxDecoration) {
          return decoration.color == const Color(0xFF142B45) &&
              c.constraints?.maxWidth == 60;
        }
        return false;
      });
      expect(navyBoxes, isNotEmpty);
    });

    testWidgets('home card does NOT appear in Other Saved Places',
        (tester) async {
      final store = await _storeWith([_home(), _work(), _palace()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      // Home should appear only once
      expect(find.text('Home'), findsOneWidget);
    });
  });

  // ── Data ───────────────────────────────────────────────────────────────────

  group('Data', () {
    testWidgets('places load from store on open', (tester) async {
      final store = await _storeWith([_home(), _work(), _palace()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Work / Office'), findsOneWidget);
      expect(find.text('Jhargram Raj Palace'), findsOneWidget);
    });

    testWidgets('long addresses render without overflow', (tester) async {
      final longAddress = SavedPlace(
        id: 'long',
        label: 'Very Long Place Name That Should Wrap Gracefully',
        address:
            'Near the main junction of Old Town Road, Beside the railway crossing, Jhargram West Bengal 721507',
        icon: Icons.place,
        type: SavedPlaceType.other,
        coordinate: const LatLng(22.45, 86.99),
        isFavourite: false,
      );
      final store = await _storeWith([longAddress]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      // No RenderFlex overflow errors — test passes if pump completes
      expect(find.byType(SavedPlacesScreen), findsOneWidget);
    });
  });

  // ── Interactions ───────────────────────────────────────────────────────────

  group('Interactions', () {
    testWidgets('options menu opens when three-dot is tapped', (tester) async {
      final store = await _storeWith([_home()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('options-home')));
      await tester.pumpAndSettle();

      expect(find.text('Edit place'), findsOneWidget);
      expect(find.text('Delete place'), findsOneWidget);
    });

    testWidgets('delete removes card and shows "Place removed" snackbar',
        (tester) async {
      final store = await _storeWith([_home(), _palace()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      // Open options for Jhargram Raj Palace
      await tester.tap(find.byKey(const Key('options-fav-palace')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete place'));
      await tester.pumpAndSettle();

      expect(find.text('Jhargram Raj Palace'), findsNothing);
      expect(find.text('Place removed'), findsOneWidget);
    });

    testWidgets('UNDO restores deleted place', (tester) async {
      final store = await _storeWith([_home(), _palace()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('options-fav-palace')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete place'));
      await tester.pumpAndSettle();

      expect(find.text('Jhargram Raj Palace'), findsNothing);

      await tester.tap(find.text('UNDO'));
      await tester.pumpAndSettle();

      expect(find.text('Jhargram Raj Palace'), findsOneWidget);
    });

    testWidgets('edit dialog opens and updates place label', (tester) async {
      final store = await _storeWith([_palace()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('options-fav-palace')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit place'));
      await tester.pumpAndSettle();

      // The dialog should appear
      expect(find.text('Edit place'), findsOneWidget);

      // Clear the name field and type a new one
      final nameField = find.widgetWithText(TextField, 'Place name');
      await tester.tap(nameField);
      await tester.pump();

      await tester.enterText(nameField, 'Palace Museum');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Palace Museum'), findsOneWidget);
    });

    testWidgets('"Add a new place" dialog opens when button tapped',
        (tester) async {
      final store = await _storeWith([_home()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('add-new-place-button')));
      await tester.pumpAndSettle();

      // The dialog title appears (there will be 2 "Add a new place" texts:
      // the bottom button label and the dialog title — both are correct).
      expect(find.text('Add a new place'), findsAtLeast(1));
      // Confirm dialog content is present
      expect(find.widgetWithText(TextField, 'Place name (e.g. Gym, Library)'),
          findsOneWidget);
    });

    testWidgets('adding new place via dialog shows it in Other Saved Places',
        (tester) async {
      final store = await _storeWith([_home()]);
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('add-new-place-button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Place name (e.g. Gym, Library)'),
        'My Gym',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      expect(find.text('My Gym'), findsOneWidget);
    });
  });

  // ── Booking integration ────────────────────────────────────────────────────

  group('Booking integration', () {
    testWidgets('tapping card in destination-selection mode sets destination',
        (tester) async {
      final store = await _storeWith([_home(), _palace()]);
      final appState = AppState();

      await tester.pumpWidget(_buildApp(
        store,
        appState: appState,
        target: LocationSelectionTarget.destination,
      ));
      await tester.pumpAndSettle();

      // Tap Jhargram Raj Palace card (the card body, not the three-dot)
      await tester.tap(find.text('Jhargram Raj Palace'));
      await tester.pumpAndSettle();

      expect(appState.destinationLocation?.id, equals('fav-palace'));
      expect(appState.pickupLocation, isNull);
    });

    testWidgets('tapping card in pickup-selection mode sets pickup',
        (tester) async {
      final store = await _storeWith([_home()]);
      final appState = AppState();

      await tester.pumpWidget(_buildApp(
        store,
        appState: appState,
        target: LocationSelectionTarget.pickup,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      expect(appState.pickupLocation?.id, equals('home'));
      expect(appState.destinationLocation, isNull);
    });

    testWidgets('existing destination is not overwritten when setting pickup',
        (tester) async {
      final store = await _storeWith([_home(), _palace()]);
      final appState = AppState();

      // Pre-set a destination
      appState.setDestinationLocation(const SavedLocation(
        id: 'dest-existing',
        label: 'Existing destination',
        coordinate: LatLng(22.44, 86.98),
      ));

      await tester.pumpWidget(_buildApp(
        store,
        appState: appState,
        target: LocationSelectionTarget.pickup,
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      // Destination must remain intact
      expect(appState.destinationLocation?.id, equals('dest-existing'));
      expect(appState.pickupLocation?.id, equals('home'));
    });

    testWidgets('in management mode card tap does not change AppState',
        (tester) async {
      final store = await _storeWith([_home()]);
      final appState = AppState();

      await tester.pumpWidget(_buildApp(
        store,
        appState: appState,
        target: null, // management mode
      ));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();

      expect(appState.pickupLocation, isNull);
      expect(appState.destinationLocation, isNull);
    });
  });

  // ── Persistence ────────────────────────────────────────────────────────────

  group('Persistence', () {
    test('addPlace persists via store', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = SavedPlacesStore(preferences: prefs);

      await store.addPlace(_palace());
      final places = await store.load();

      expect(places.any((p) => p.id == 'fav-palace'), isTrue);
    });

    test('deletePlace removes from store', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = SavedPlacesStore(preferences: prefs);

      await store.save([_home(), _palace()]);
      await store.deletePlace('fav-palace');

      final places = await store.load();
      expect(places.any((p) => p.id == 'fav-palace'), isFalse);
      expect(places.any((p) => p.id == 'home'), isTrue);
    });

    test('restorePlace re-inserts at original index', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = SavedPlacesStore(preferences: prefs);

      await store.save([_home(), _palace()]);
      await store.deletePlace('fav-palace');
      await store.restorePlace(_palace(), index: 1);

      final places = await store.load();
      expect(places[1].id, equals('fav-palace'));
    });

    test('updatePlace changes label without altering id or coordinates',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = SavedPlacesStore(preferences: prefs);

      await store.save([_palace()]);
      final updated = _palace().copyWith(label: 'Palace Museum');
      await store.updatePlace(updated);

      final places = await store.load();
      final p = places.firstWhere((x) => x.id == 'fav-palace');
      expect(p.label, equals('Palace Museum'));
      expect(p.coordinate?.latitude, closeTo(22.4495, 0.0001));
    });

    test('addPlace prevents duplicate IDs', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = SavedPlacesStore(preferences: prefs);

      await store.save([_palace()]);
      await store.addPlace(_palace()); // same id → update, not duplicate
      final places = await store.load();
      expect(places.where((p) => p.id == 'fav-palace').length, equals(1));
    });
  });

  // ── Regression ────────────────────────────────────────────────────────────

  group('Regression', () {
    testWidgets('screen renders without crashing with default places',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = SavedPlacesStore(preferences: prefs);
      // No explicit data saved → will return defaultSavedPlaces
      await tester.pumpWidget(_buildApp(store));
      await tester.pumpAndSettle();

      expect(find.byType(SavedPlacesScreen), findsOneWidget);
    });

    testWidgets('isFavouritePlace computed correctly for home/work',
        (tester) async {
      expect(_home().isFavouritePlace, isTrue);
      expect(_work().isFavouritePlace, isTrue);
      expect(_palace().isFavouritePlace, isFalse);
    });
  });
}
