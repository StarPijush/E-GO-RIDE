import 'dart:async';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import 'package:e_go/app/app_state.dart';
import 'package:e_go/core/maps/ego_map_view.dart';
import 'package:e_go/core/mock_pricing.dart';
import 'package:e_go/mock_data/mock_data.dart';

/// Interactive passenger Home map rendered by the shared MapLibre + OpenFreeMap surface.
class HomeMapView extends StatefulWidget {
  const HomeMapView({
    super.key,
    this.routeGeometry = const [],
  });

  final List<LatLng> routeGeometry;

  @override
  State<HomeMapView> createState() => _HomeMapViewState();
}

class _HomeMapViewState extends State<HomeMapView> {
  late final AppState _appState;

  @override
  void initState() {
    super.initState();
    _appState = context.read<AppState>();
    unawaited(_appState.startNearbyDriverSimulation());
  }

  @override
  void dispose() {
    _appState.stopNearbyDriverSimulation();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = context.select<AppState, LatLng?>(
      (state) => state.currentLocation.coordinate,
    );
    final pickup = context.select<AppState, LatLng?>(
      (state) => state.pickupLocation?.coordinate,
    );
    final destination = context.select<AppState, LatLng?>(
      (state) => state.destinationLocation?.coordinate,
    );
    final appState = context.read<AppState>();

    return ListenableBuilder(
      listenable: appState.nearbyDriverListenable,
      builder: (context, _) => EGoMapView(
        initialCenter: current ?? MockData.jhargramCenter,
        route: widget.routeGeometry,
        attributionBottomPadding: 28,
        vehicles: [
          for (final driver in appState.nearbyDrivers)
            EGoVehicleMarker(
              id: driver.id,
              coordinate: driver.coordinate,
              headingDegrees: driver.headingDegrees,
              kind: driver.vehicleType == VehicleType.toto
                  ? EGoVehicleMarkerKind.toto
                  : EGoVehicleMarkerKind.bike,
            ),
        ],
        markers: [
          if (current != null)
            EGoMapMarker(
              coordinate: current,
              color: const Color(0xFF16A085),
              label: '•',
            ),
          if (pickup != null)
            EGoMapMarker(
              coordinate: pickup,
              color: const Color(0xFFFFC928),
              label: 'P',
            ),
          if (destination != null)
            EGoMapMarker(
              coordinate: destination,
              color: const Color(0xFF142B45),
              label: 'D',
            ),
        ],
      ),
    );
  }
}
