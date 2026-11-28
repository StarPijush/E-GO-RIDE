import 'dart:async';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import 'package:e_go/app/app_state.dart';
import 'package:e_go/app/router.dart';
import 'package:e_go/app/theme/index.dart';
import 'package:e_go/core/maps/ego_map_view.dart';
import 'package:e_go/core/mock_pricing.dart';
import 'package:e_go/features/drivers/data/driver_simulation_engine.dart';
import 'package:e_go/features/drivers/domain/models/nearby_driver.dart';
import 'package:e_go/features/routing/data/services/jhargram_road_network_service.dart';
import 'package:e_go/mock_data/mock_data.dart';

/// E-GO live ride tracking screen backed by the shared [DriverSimulationEngine]
/// and Jhargram road-following polylines.
class RideTrackingScreen extends StatefulWidget {
  const RideTrackingScreen({super.key});

  @override
  State<RideTrackingScreen> createState() => _RideTrackingScreenState();
}

class _RideTrackingScreenState extends State<RideTrackingScreen> {
  final EGoMapController _mapController = EGoMapController();
  Timer? _tripTimer;
  int _tripProgress = 0; // 0-100 (0-40 approach, 50-100 on trip)
  bool _driverArrived = false;
  bool _tripStarted = false;
  bool _followDriver = true;
  LatLng _driverPosition = MockData.jhargramCenter;
  double _driverHeading = 0.0;
  List<LatLng> _completedRoute = const [];
  List<LatLng> _remainingRoute = const [];

  @override
  void initState() {
    super.initState();
    _initRouteAndDriver();
    _simulateDriverMovement();
  }

  void _initRouteAndDriver() {
    final appState = context.read<AppState>();
    final pickup =
        appState.pickupLocation?.coordinate ?? MockData.jhargramCenter;
    final dest =
        appState.destinationLocation?.coordinate ?? MockData.jhargramCenter;
    final assignedStart = appState.assignedNearbyDriver?.coordinate ??
        LatLng(pickup.latitude + 0.003, pickup.longitude + 0.002);
    _driverPosition = assignedStart;
    _driverHeading = DriverSimulationEngine.computeBearingDegrees(
      assignedStart,
      pickup,
    );
    _remainingRoute = appState.currentRoute?.geometry ?? [pickup, dest];
  }

  void _simulateDriverMovement() {
    final appState = context.read<AppState>();
    final pickup =
        appState.pickupLocation?.coordinate ?? MockData.jhargramCenter;
    final dest =
        appState.destinationLocation?.coordinate ?? MockData.jhargramCenter;
    final assignedStart = _driverPosition;
    final fullTripRoute = appState.currentRoute?.geometry ?? [pickup, dest];

    // Phase 1: Driver approaches pickup (0-40%)
    // Phase 2: Trip in progress along road corridor (50-100%)
    _tripTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _tripProgress = (_tripProgress + 5).clamp(0, 100);

        if (_tripProgress <= 40) {
          final t = _tripProgress / 40.0;
          final nextPos = LatLng(
            assignedStart.latitude +
                (pickup.latitude - assignedStart.latitude) * t,
            assignedStart.longitude +
                (pickup.longitude - assignedStart.longitude) * t,
          );
          _driverHeading = DriverSimulationEngine.computeBearingDegrees(
            _driverPosition,
            nextPos,
          );
          _driverPosition = nextPos;
          _completedRoute = const [];
          _remainingRoute = fullTripRoute;
          appState.updateAssignedDriverProgress(
            coordinate: _driverPosition,
            headingDegrees: _driverHeading,
            status: NearbyDriverStatus.arriving,
          );
        } else if (_tripProgress == 45 && !_driverArrived) {
          _driverArrived = true;
          _driverPosition = pickup;
          appState.updateAssignedDriverProgress(
            coordinate: pickup,
            status: NearbyDriverStatus.arrived,
          );
          appState.driverArrived();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Driver has arrived at pickup!'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (_tripProgress == 50 && !_tripStarted) {
          _tripStarted = true;
          appState.startTrip();
          appState.updateAssignedDriverProgress(
            coordinate: pickup,
            status: NearbyDriverStatus.onTrip,
          );
        } else if (_tripProgress > 50) {
          final tripT = (_tripProgress - 50) / 50.0;
          final split = JhargramRoadNetworkService.splitRouteAtProgress(
            fullTripRoute,
            tripT,
          );
          _completedRoute = split.completed;
          _remainingRoute = split.remaining;
          _driverPosition = split.currentPosition;
          _driverHeading = split.heading;
          appState.updateAssignedDriverProgress(
            coordinate: _driverPosition,
            headingDegrees: _driverHeading,
            status: NearbyDriverStatus.onTrip,
          );
        }

        if (_followDriver) {
          _mapController.move(_driverPosition, 15.2);
        }

        if (_tripProgress >= 100) {
          timer.cancel();
          _completeTrip();
        }
      });
    });
  }

  Future<void> _completeTrip() async {
    await context.read<AppState>().completeTrip();
    if (mounted) {
      Navigator.pushReplacementNamed(context, EGoRouter.tripCompleted);
    }
  }

  @override
  void dispose() {
    _tripTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final pickup =
        appState.pickupLocation?.coordinate ?? MockData.jhargramCenter;
    final dest =
        appState.destinationLocation?.coordinate ?? MockData.jhargramCenter;
    final driver = appState.assignedDriver;
    final vehicle = appState.selectedVehicle;

    final statusText = !_driverArrived
        ? 'Driver arriving · ${((40 - _tripProgress) / 10).ceil().clamp(1, 5)} min'
        : !_tripStarted
            ? 'Driver arrived · Share PIN 4829'
            : 'On trip · ${((100 - _tripProgress) / 5).ceil().clamp(1, 15)} min left';

    return Scaffold(
      body: Stack(
        children: [
          // Map
          EGoMapView(
            initialCenter: _driverPosition,
            initialZoom: 15.0,
            controller: _mapController,
            completedRoute: _completedRoute,
            route: _remainingRoute.isNotEmpty ? _remainingRoute : [pickup, dest],
            fitRouteOnUpdate: false,
            cameraBottomPadding: 220,
            attributionBottomPadding: 224,
            onCameraCenterChanged: (_) {
              if (_followDriver) {
                setState(() => _followDriver = false);
              }
            },
            vehicles: [
              EGoVehicleMarker(
                id: driver?.id ?? 'assigned-driver',
                coordinate: _driverPosition,
                headingDegrees: _driverHeading,
                kind: vehicle?.type == VehicleType.bike
                    ? EGoVehicleMarkerKind.bike
                    : EGoVehicleMarkerKind.toto,
              ),
            ],
            markers: [
              EGoMapMarker(
                coordinate: pickup,
                color: EGoColors.brandSecondary,
                label: 'P',
                radius: 9,
              ),
              EGoMapMarker(
                coordinate: dest,
                color: const Color(0xFFE11D48),
                label: 'D',
                radius: 9,
              ),
            ],
          ),
          // Status bar at top
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(EGoSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: EGoSpacing.lg,
                        vertical: EGoSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        color: EGoColors.surface,
                        borderRadius: BorderRadius.circular(
                          EGoSpacing.radiusPill,
                        ),
                        boxShadow: const [
                          BoxShadow(
                            color: EGoColors.mapControlShadow,
                            blurRadius: 8,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: !_driverArrived
                                  ? EGoColors.brandYellowDark
                                  : const Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              statusText,
                              style: EGoTypography.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Floating follow / recenter control cleanly above bottom driver panel
          Positioned(
            right: 16,
            bottom: 230,
            child: Tooltip(
              message: 'Follow driver',
              child: Material(
                color: _followDriver ? EGoColors.brandNavy : Colors.white,
                shape: const CircleBorder(),
                elevation: 3,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    setState(() => _followDriver = true);
                    _mapController.move(_driverPosition, 15.2);
                  },
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(
                      Icons.my_location,
                      size: 20,
                      color: _followDriver ? Colors.white : EGoColors.brandNavy,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Bottom driver panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: const BoxDecoration(
                color: EGoColors.surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(EGoSpacing.radiusXLarge),
                ),
                boxShadow: [
                  BoxShadow(
                    color: EGoColors.shadow,
                    blurRadius: 20,
                    offset: Offset(0, -4),
                  ),
                ],
              ),
              padding: const EdgeInsets.fromLTRB(
                EGoSpacing.lg,
                EGoSpacing.lg,
                EGoSpacing.lg,
                EGoSpacing.xxl,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: EGoColors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: EGoSpacing.lg),
                  LinearProgressIndicator(
                    value: _tripProgress / 100,
                    backgroundColor: EGoColors.grey200,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      EGoColors.brandYellowDark,
                    ),
                    minHeight: 4,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  const SizedBox(height: EGoSpacing.md),
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: const BoxDecoration(
                          color: EGoColors.brandPrimaryLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.person,
                          color: EGoColors.brandNavy,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: EGoSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              driver?.name ?? 'Your driver',
                              style: EGoTypography.titleSmall,
                            ),
                            Text(
                              '${driver?.vehicleName ?? ''} · ${driver?.vehicleNumber ?? ''}',
                              style: EGoTypography.bodySmall.copyWith(
                                color: EGoColors.grey500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          _TrackingActionButton(
                            icon: Icons.call,
                            onTap: () =>
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Call driver (demo)'),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                ),
                          ),
                          const SizedBox(width: EGoSpacing.sm),
                          _TrackingActionButton(
                            icon: Icons.chat_bubble_outline,
                            onTap: () =>
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Chat with driver (demo)'),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: EGoSpacing.md),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on,
                        size: 14,
                        color: EGoColors.brandPrimary,
                      ),
                      const SizedBox(width: EGoSpacing.sm),
                      Expanded(
                        child: Text(
                          appState.destinationLocation?.label ?? 'Destination',
                          style: EGoTypography.bodySmall.copyWith(
                            color: EGoColors.grey700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        '₹${vehicle?.fareBreakdown.totalFare.toStringAsFixed(0) ?? '—'}',
                        style: EGoTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrackingActionButton extends StatelessWidget {
  const _TrackingActionButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: const BoxDecoration(
          color: EGoColors.brandPrimaryLight,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: EGoColors.brandPrimary, size: 20),
      ),
    );
  }
}
