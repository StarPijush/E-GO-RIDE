import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:e_go/core/maps/ego_geo_bounds.dart';
import 'package:e_go/core/maps/ego_map_view.dart';
import 'package:e_go/features/location/domain/location_model.dart';
import 'package:e_go/features/routing/domain/models/route_result.dart';

/// Interactive MapLibre + OpenFreeMap route map for the passenger ride review screen.
class PlaceOrderMapSummary extends StatefulWidget {
  const PlaceOrderMapSummary({
    super.key,
    required this.pickup,
    required this.destination,
    this.route,
    this.isRouteLoading = false,
    this.onRetryRoute,
    this.onEditPickup,
    this.onEditDestination,
    this.height,
    this.bottomPadding = 380.0,
    this.mapController,
    this.vehicles = const [],
  });

  final SavedLocation pickup;
  final SavedLocation destination;
  final RouteResult? route;
  final bool isRouteLoading;
  final VoidCallback? onRetryRoute;
  final VoidCallback? onEditPickup;
  final VoidCallback? onEditDestination;

  final double? height;
  final double bottomPadding;
  final EGoMapController? mapController;
  final List<EGoVehicleMarker> vehicles;

  @override
  State<PlaceOrderMapSummary> createState() => _PlaceOrderMapSummaryState();
}

class _PlaceOrderMapSummaryState extends State<PlaceOrderMapSummary> {
  late final EGoMapController _effectiveMapController;

  @override
  void initState() {
    super.initState();
    _effectiveMapController = widget.mapController ?? EGoMapController();
  }

  EGoGeoBounds _computeBounds() {
    final route = widget.route;
    if (route != null && route.isSuccess && route.geometry.isNotEmpty) {
      return route.bounds;
    }
    return EGoGeoBounds.fromPoints([
      widget.pickup.coordinate,
      widget.destination.coordinate,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final route = widget.route;
    final hasRouteGeometry =
        route != null && route.isSuccess && route.geometry.isNotEmpty;
    final routePoints = hasRouteGeometry ? route.geometry : <LatLng>[];
    final bounds = _computeBounds();

    return Container(
      width: double.infinity,
      height: widget.height,
      color: const Color(0xFFEAF0F6),
      child: EGoMapView(
        initialCenter: bounds.center,
        initialZoom: 14.5,
        route: routePoints,
        fitRouteOnUpdate: true,
        cameraBottomPadding: widget.bottomPadding,
        attributionBottomPadding: widget.bottomPadding + 10,
        controller: _effectiveMapController,
        vehicles: widget.vehicles,
        markers: [
          EGoMapMarker(
            coordinate: widget.pickup.coordinate,
            color: const Color(0xFF16A085),
            label: 'P',
            radius: 9,
          ),
          EGoMapMarker(
            coordinate: widget.destination.coordinate,
            color: const Color(0xFFE11D48),
            label: 'D',
            radius: 9,
          ),
        ],
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(68, 10, 16, 0),
                  child: _RoutePlacesBar(
                    pickup: widget.pickup.label,
                    destination: widget.destination.label,
                    onEditPickup: widget.onEditPickup,
                    onEditDestination: widget.onEditDestination,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 16,
              bottom: widget.bottomPadding + 14,
              child: _DistanceDurationPill(
                route: route,
                isLoading: widget.isRouteLoading,
                onRetry: widget.onRetryRoute,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoutePlacesBar extends StatelessWidget {
  const _RoutePlacesBar({
    required this.pickup,
    required this.destination,
    this.onEditPickup,
    this.onEditDestination,
  });

  final String pickup;
  final String destination;
  final VoidCallback? onEditPickup;
  final VoidCallback? onEditDestination;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F142B45),
              blurRadius: 12,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              const Icon(Icons.trip_origin, size: 13, color: Color(0xFF16A085)),
              const SizedBox(width: 6),
              Expanded(
                child: InkWell(
                  onTap: onEditPickup,
                  child: Text(
                    pickup,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF142B45),
                    ),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 6),
                child: Icon(
                  Icons.arrow_forward,
                  size: 13,
                  color: Color(0xFF64748B),
                ),
              ),
              const Icon(Icons.location_on, size: 13, color: Color(0xFFE11D48)),
              const SizedBox(width: 5),
              Expanded(
                child: InkWell(
                  onTap: onEditDestination,
                  child: Text(
                    destination,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF142B45),
                    ),
                  ),
                ),
              ),
              if (onEditDestination != null || onEditPickup != null)
                const Padding(
                  padding: EdgeInsets.only(left: 4),
                  child: Icon(
                    Icons.edit_outlined,
                    size: 13,
                    color: Color(0xFF64748B),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// Floating pill overlay displaying distance and travel time.
class _DistanceDurationPill extends StatelessWidget {
  const _DistanceDurationPill({
    required this.route,
    required this.isLoading,
    this.onRetry,
  });

  final RouteResult? route;
  final bool isLoading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(color: const Color(0xFFE2E8F0)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF142B45).withValues(alpha: 0.08),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF142B45)),
              ),
            ),
            SizedBox(width: 8),
            Text(
              'Routing...',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Color(0xFF142B45),
              ),
            ),
          ],
        ),
      );
    }

    if (route == null || !route!.isSuccess) {
      if (onRetry == null) return const SizedBox.shrink();
      return GestureDetector(
        onTap: onRetry,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(9999),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: const Text(
            'Retry route',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF142B45),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF142B45).withValues(alpha: 0.12),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (route!.isSimulated)
            const Padding(
              padding: EdgeInsets.only(bottom: 3),
              child: Text(
                'SIMULATED ROUTE',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 9,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF9A6700),
                  letterSpacing: 0.6,
                ),
              ),
            ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: route!.isSimulated
                      ? const Color(0xFFFFC928)
                      : const Color(0xFF10B981),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                '${route!.formattedDistance} · ${route!.formattedDuration}',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF142B45),
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
