import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:e_go/app/app_state.dart';
import 'package:e_go/app/router.dart';
import 'package:e_go/core/booking_stage.dart';
import 'package:e_go/core/booking_state.dart';
import 'package:e_go/core/mock_pricing.dart';
import 'package:e_go/features/booking/data/booking_repository.dart';
import 'package:e_go/features/booking/data/driver_repository.dart';
import 'package:e_go/features/booking/data/vehicle_repository.dart';
import 'package:e_go/features/booking/presentation/trip_completed_screen.dart';
import 'package:e_go/features/location/domain/location_model.dart';
import 'package:e_go/features/routing/data/services/jhargram_road_network_service.dart';

const testPickup = SavedLocation(
  id: 'jhargram-bazar',
  label: 'Jhargram Bazar',
  subtitle: 'Main Market, Jhargram',
  type: PlaceType.other,
  coordinate: LatLng(22.4500, 86.9900),
);

const testDestination = SavedLocation(
  id: 'jhargram-station',
  label: 'Jhargram Railway Station',
  subtitle: 'Station Road, Jhargram',
  type: PlaceType.transport,
  coordinate: LatLng(22.4600, 86.9980),
);

const testDriver = MockDriver(
  id: 'driver-002',
  name: 'Suresh Das',
  rating: 4.8,
  totalRides: 250,
  vehicleNumber: 'WB 32 E 5678',
  vehicleName: 'E-Rickshaw',
  vehicleColor: 'Green',
  avatarIcon: Icons.person,
);

const testBreakdown = FareBreakdown(
  vehicleType: VehicleType.toto,
  baseFare: 20.0,
  distanceFare: 12.0,
  platformFee: 2.0,
  distanceKm: 2.4,
  estimatedMinutes: 10,
  estimatedArrivalMinutes: 3,
);

const _testToto = VehicleOption(
  type: VehicleType.toto,
  name: 'Toto',
  subtitle: 'E-Rickshaw · Up to 3 passengers',
  capacity: 3,
  iconData: Icons.electric_rickshaw,
  fareBreakdown: testBreakdown,
);

class _TestVehicleRepository implements VehicleRepository {
  @override
  Future<List<VehicleOption>> getAvailableVehicles({
    required LatLng from,
    required LatLng to,
  }) async => const [_testToto];
}

class _TestDriverRepository implements DriverRepository {
  @override
  Future<MockDriver> getAssignedDriver() async => testDriver;

  @override
  Future<MockDriver> getAssignedTotoDriver() async => testDriver;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MockBookingRepository bookingRepo;
  late AppState appState;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    bookingRepo = MockBookingRepository();
    appState = AppState(
      bookingRepository: bookingRepo,
      vehicleRepository: _TestVehicleRepository(),
      driverRepository: _TestDriverRepository(),
      driverSearchDelay: Duration.zero,
      routeService: const JhargramRoadNetworkService(),
    );
  });

  Widget buildTestWidget({AppState? state}) {
    return ChangeNotifierProvider<AppState>.value(
      value: state ?? appState,
      child: MaterialApp(
        onGenerateRoute: EGoRouter.generateRoute,
        home: const TripCompletedScreen(),
      ),
    );
  }

  Future<void> completeTestRide() async {
    appState.setPickupLocation(testPickup);
    appState.setDestinationLocation(testDestination);
    await appState.prepareVehicleSelection();
    final toto = appState.availableVehicles.firstWhere(
      (vehicle) => vehicle.type == VehicleType.toto,
    );
    appState.selectVehicle(toto);
    await appState.placeOrder();
    await appState.startDriverSearch();
    await appState.driverStartsArriving();
    await appState.driverArrived();
    await appState.startTrip();
    await appState.completeTrip();
  }

  group('TripCompletedScreen UI Integration', () {
    testWidgets('renders success checkmark, heading and subtitle', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
      expect(find.text("You've arrived!"), findsOneWidget);
      expect(find.text('Your trip is complete.'), findsOneWidget);
    });

    testWidgets('renders authoritative final fare and supports tap to expand breakdown', (tester) async {
      await tester.runAsync(completeTestRide);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Total fare should be ₹34 (20 + 12 + 2)
      expect(find.text('TOTAL FARE'), findsOneWidget);
      expect(find.text('₹34'), findsOneWidget);

      // Tap fare card to reveal breakdown
      await tester.tap(find.text('TOTAL FARE'));
      await tester.pumpAndSettle();

      expect(find.text('Base fare'), findsOneWidget);
      expect(find.text('₹20'), findsOneWidget);
      expect(find.textContaining('Distance (2.4 km)'), findsOneWidget);
      expect(find.text('₹12'), findsOneWidget);
      expect(find.text('Platform fee'), findsOneWidget);
      expect(find.text('₹2'), findsOneWidget);
      expect(find.text('Total (Cash)'), findsOneWidget);
    });

    testWidgets('renders all 6 trip details rows matching reference', (tester) async {
      await tester.runAsync(completeTestRide);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Row 1: Vehicle
      expect(find.text('Vehicle'), findsOneWidget);
      expect(find.text('Toto'), findsOneWidget);
      expect(find.text('WB 32 E 5678'), findsOneWidget);

      // Row 2: From
      expect(find.text('From'), findsOneWidget);
      expect(find.text('Jhargram Bazar'), findsOneWidget);

      // Row 3: To
      expect(find.text('To'), findsOneWidget);
      expect(find.text('Jhargram Railway Station'), findsOneWidget);

      // Row 4: Driver
      expect(find.text('Driver'), findsOneWidget);
      expect(find.text('Suresh Das'), findsOneWidget);

      // Row 5: Payment
      expect(find.text('Payment'), findsOneWidget);
      expect(find.text('Cash'), findsOneWidget);

      // Row 6: Trip ID
      expect(find.text('Trip ID'), findsOneWidget);
      expect(find.text(appState.currentRide!.tripId!), findsOneWidget);
    });

    testWidgets('copies Trip ID to clipboard and shows "Copied!" feedback', (tester) async {
      final List<MethodCall> log = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (MethodCall methodCall) async {
        log.add(methodCall);
        return null;
      });

      await tester.runAsync(completeTestRide);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final copyButton = find.byKey(const Key('copy_trip_id_button'));
      expect(copyButton, findsOneWidget);

      await tester.ensureVisible(copyButton);
      await tester.tap(copyButton);
      await tester.pump();

      // Verify "Copied!" tooltip is visible
      expect(find.text('Copied!'), findsOneWidget);

      // Verify clipboard call was made
      expect(
        log.any((call) =>
            call.method == 'Clipboard.setData' &&
            call.arguments['text'] == appState.currentRide!.tripId),
        isTrue,
      );
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('opens rating bottom sheet and allows selecting stars, tags and submitting', (tester) async {
      await tester.runAsync(completeTestRide);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final rateButton = find.byKey(const Key('rate_ride_button'));
      expect(rateButton, findsOneWidget);
      await tester.tap(rateButton);
      await tester.pumpAndSettle();

      // Bottom sheet header
      expect(find.text('How was your ride?'), findsOneWidget);
      expect(find.textContaining('Suresh Das'), findsOneWidget);

      // Star rating default
      expect(find.text('Select rating'), findsOneWidget);

      // Select 5 stars
      await tester.tap(find.byKey(const Key('rating_star_5')));
      await tester.pumpAndSettle();
      expect(find.text('Excellent'), findsOneWidget);

      // Select tags
      await tester.tap(find.byKey(const Key('tag_Safe driving')));
      await tester.tap(find.byKey(const Key('tag_Friendly driver')));
      await tester.pumpAndSettle();

      // Submit rating
      final submitBtn = find.byKey(const Key('submit_rating_btn'));
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Verify ride state is updated
      expect(appState.currentRide?.rating, equals(5));
      expect(appState.currentRide?.ratingTags, contains('Safe driving'));
      expect(appState.currentRide?.ratingTags, contains('Friendly driver'));
      expect(appState.bookingStatus, equals(BookingStatus.rated));

      // Button now shows rated state
      expect(find.text('Ride Rated ★'), findsOneWidget);
    });

    testWidgets('Back to home button resets booking and navigates cleanly', (tester) async {
      await tester.runAsync(completeTestRide);

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      final backToHomeBtn = find.byKey(const Key('back_to_home_button'));
      expect(backToHomeBtn, findsOneWidget);

      await tester.tap(backToHomeBtn);
      await tester.pumpAndSettle();

      // Active state cleared, completed ride preserved in repository
      expect(appState.bookingStatus, equals(BookingStatus.idle));
      expect(appState.bookingStage, equals(BookingStage.home));
      expect(bookingRepo.getCompletedRides().length, equals(1));
    });

    testWidgets('renders cleanly across multiple screen resolutions without overflow', (tester) async {
      final resolutions = [
        const Size(320, 568), // iPhone SE 1st gen
        const Size(360, 800), // Android compact
        const Size(375, 812), // iPhone X/11
        const Size(393, 852), // iPhone 14 Pro
        const Size(412, 915), // Pixel 7
        const Size(430, 932), // iPhone 14 Pro Max
      ];

      await tester.runAsync(completeTestRide);

      for (final size in resolutions) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: 'Failed at resolution $size');
        expect(find.text("You've arrived!"), findsOneWidget);
        expect(find.text('TOTAL FARE'), findsOneWidget);
        expect(find.byKey(const Key('rate_ride_button')), findsOneWidget);
      }
    });
  });
}
