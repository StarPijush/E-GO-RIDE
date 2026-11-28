import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import 'package:maplibre/maplibre.dart';

import 'ego_geo_bounds.dart';
import 'ego_vehicle_map_sprites.dart';
import 'openfreemap_config.dart';
import 'platform_test_check.dart';

/// A generic point marker rendered as a styled GeoJSON circle + optional label.
class EGoMapMarker {
  const EGoMapMarker({
    required this.coordinate,
    required this.color,
    this.label = '',
    this.radius = 8.0,
  });

  final LatLng coordinate;
  final Color color;
  final String label;
  final double radius;
}

/// Vehicle types shown on the map canvas.
enum EGoVehicleMarkerKind { toto, bike }

/// A rotated custom vehicle marker rendered on a dedicated MapLibre [SymbolStyleLayer].
class EGoVehicleMarker {
  const EGoVehicleMarker({
    required this.id,
    required this.coordinate,
    required this.kind,
    this.headingDegrees = 0.0,
  });

  final String id;
  final LatLng coordinate;
  final EGoVehicleMarkerKind kind;
  final double headingDegrees;
}

/// Shared MapLibre + OpenFreeMap map surface for the E-GO Passenger app.
///
/// Features:
/// - Single MapLibre widget instance per screen; route, marker, and vehicle
///   updates mutate GeoJSON sources in-place without recreating the map.
/// - Bespoke rotated E-GO Toto & Bike sprites via [SymbolStyleLayer].
/// - Two-part route support (`completedRoute` + `route`) for live trip progress.
/// - Loading pill while style loads and error/retry banner if loading fails.
/// - Mandatory OpenFreeMap / OpenStreetMap attribution positioned safely
///   above any bottom sheet (`attributionBottomPadding`).
/// - Automatic offline-safe placeholder in headless `flutter test` environments
///   or when [surfaceBuilder] is supplied.
class EGoMapView extends StatefulWidget {
  const EGoMapView({
    super.key,
    required this.initialCenter,
    this.initialZoom = OpenFreeMapConfig.defaultZoom,
    this.route = const [],
    this.completedRoute = const [],
    this.markers = const [],
    this.vehicles = const [],
    this.fitRouteOnUpdate = false,
    this.cameraBottomPadding = 0,
    this.attributionBottomPadding,
    this.onCameraCenterChanged,
    this.controller,
    this.child,
    this.surfaceBuilder,
  });

  final LatLng initialCenter;
  final double initialZoom;
  final List<LatLng> route;
  final List<LatLng> completedRoute;
  final List<EGoMapMarker> markers;
  final List<EGoVehicleMarker> vehicles;
  final bool fitRouteOnUpdate;
  final double cameraBottomPadding;

  /// Explicit bottom offset for the attribution chip; defaults safely above
  /// [cameraBottomPadding] when a bottom sheet is present.
  final double? attributionBottomPadding;
  final ValueChanged<LatLng>? onCameraCenterChanged;
  final EGoMapController? controller;
  final Widget? child;

  /// Injectable surface builder for widget tests.
  final Widget Function(BuildContext context)? surfaceBuilder;

  @override
  State<EGoMapView> createState() => _EGoMapViewState();
}

class _EGoMapViewState extends State<EGoMapView> {
  MapController? _mapController;
  StyleController? _style;
  bool _styleLoaded = false;
  bool _mapError = false;
  bool _userGestureActive = false;
  Timer? _gestureEndTimer;
  Timer? _loadTimeoutTimer;

  static const _completedRouteSourceId = 'ego-completed-route-source';
  static const _completedRouteLayerId = 'ego-completed-route';
  static const _routeSourceId = 'ego-route-source';
  static const _routeUnderlayId = 'ego-route-underlay';
  static const _routeLayerId = 'ego-route';
  static const _markersSourceId = 'ego-markers-source';
  static const _markersLayerId = 'ego-markers';
  static const _markerLabelsId = 'ego-marker-labels';
  static const _vehiclesSourceId = 'ego-vehicles-source';
  static const _vehiclesLayerId = 'ego-vehicles';

  @override
  void initState() {
    super.initState();
    _armStyleLoadTimeout();
  }

  void _armStyleLoadTimeout() {
    _loadTimeoutTimer?.cancel();
    if (widget.surfaceBuilder != null || isFlutterTestEnvironment) return;
    _loadTimeoutTimer = Timer(const Duration(seconds: 15), () {
      if (mounted && !_styleLoaded) {
        setState(() => _mapError = true);
      }
    });
  }

  @override
  void didUpdateWidget(covariant EGoMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_styleLoaded) {
      final routeChanged = oldWidget.route != widget.route;
      _updateGeoJsonSources(
        fitRoute: widget.fitRouteOnUpdate && routeChanged,
      );
    }
  }

  @override
  void dispose() {
    _gestureEndTimer?.cancel();
    _loadTimeoutTimer?.cancel();
    super.dispose();
  }

  void _retryStyleLoad() {
    if (!mounted) return;
    setState(() {
      _mapError = false;
      _styleLoaded = false;
    });
    _armStyleLoadTimeout();
    try {
      _mapController?.setStyle(OpenFreeMapConfig.styleUrl);
    } catch (_) {
      if (mounted) setState(() => _mapError = true);
    }
  }

  double get _effectiveAttributionBottom {
    if (widget.attributionBottomPadding != null) {
      return widget.attributionBottomPadding!;
    }
    return widget.cameraBottomPadding > 0
        ? widget.cameraBottomPadding + 6
        : 8.0;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.surfaceBuilder != null || shouldUseFallbackMapSurface(context)) {
      return ColoredBox(
        color: const Color(0xFFEAF0F4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (widget.surfaceBuilder != null) widget.surfaceBuilder!(context),
            Positioned(
              right: 8,
              bottom: _effectiveAttributionBottom,
              child: const _CompactAttributionBadge(),
            ),
            if (widget.child != null) widget.child!,
          ],
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        MapLibreMap(
          options: MapOptions(
            initStyle: OpenFreeMapConfig.styleUrl,
            initCenter: _toGeographic(widget.initialCenter),
            initZoom: widget.initialZoom,
            minZoom: 4,
            maxZoom: 20,
          ),
          onMapCreated: _onMapCreated,
          onStyleLoaded: _onStyleLoaded,
          onEvent: _onEvent,
          children: [
            SourceAttribution(
              alignment: Alignment.bottomRight,
              padding: EdgeInsets.only(
                right: 8,
                bottom: _effectiveAttributionBottom,
              ),
              keepExpanded: false,
            ),
          ],
        ),
        if (!_styleLoaded && !_mapError)
          Positioned(
            top: 12,
            right: 12,
            child: IgnorePointer(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x14142B45),
                      blurRadius: 6,
                      offset: Offset(0, 2),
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
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Color(0xFF142B45),
                        ),
                      ),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'Loading map…',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF142B45),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (_mapError)
          Align(
            alignment: Alignment.topCenter,
            child: SafeArea(
              child: Container(
                margin: const EdgeInsets.only(top: 12, left: 16, right: 16),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x1F142B45),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      size: 16,
                      color: Color(0xFF64748B),
                    ),
                    const SizedBox(width: 8),
                    const Flexible(
                      child: Text(
                        'Map tiles unavailable. Check connection.',
                        style: TextStyle(
                          color: Color(0xFF142B45),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: _retryStyleLoad,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 30),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: const Text(
                        'Retry',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF142B45),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (widget.child != null) widget.child!,
      ],
    );
  }

  // ── Map lifecycle ──────────────────────────────────────────────

  void _onMapCreated(MapController controller) {
    _mapController = controller;
    widget.controller?._attach(controller);
  }

  Future<void> _onStyleLoaded(StyleController style) async {
    _style = style;
    _loadTimeoutTimer?.cancel();
    try {
      await style.addImageFromCanvas(
        id: EGoVehicleMapSprites.totoImageId,
        width: EGoVehicleMapSprites.spriteSize,
        height: EGoVehicleMapSprites.spriteSize,
        painter: EGoVehicleMapSprites.paintToto,
      );
      await style.addImageFromCanvas(
        id: EGoVehicleMapSprites.bikeImageId,
        width: EGoVehicleMapSprites.spriteSize,
        height: EGoVehicleMapSprites.spriteSize,
        painter: EGoVehicleMapSprites.paintBike,
      );

      // Completed trip track (subtle slate corridor)
      await style.addSource(
        GeoJsonSource(id: _completedRouteSourceId, data: _emptyGeoJson),
      );
      await style.addLayer(
        LineStyleLayer(
          id: _completedRouteLayerId,
          sourceId: _completedRouteSourceId,
          paint: {
            'line-color': '#94A3B8',
            'line-width': 4,
            'line-opacity': 0.75,
          },
          layout: {'line-cap': 'round', 'line-join': 'round'},
        ),
      );

      // Active route underlay + foreground
      await style.addSource(
        GeoJsonSource(id: _routeSourceId, data: _emptyGeoJson),
      );
      await style.addLayer(
        LineStyleLayer(
          id: _routeUnderlayId,
          sourceId: _routeSourceId,
          paint: {
            'line-color': '#FFC928',
            'line-width': 8,
            'line-opacity': 0.45,
          },
          layout: {'line-cap': 'round', 'line-join': 'round'},
        ),
      );
      await style.addLayer(
        LineStyleLayer(
          id: _routeLayerId,
          sourceId: _routeSourceId,
          paint: {
            'line-color': '#142B45',
            'line-width': 4.5,
          },
          layout: {'line-cap': 'round', 'line-join': 'round'},
        ),
      );

      // Vehicle symbol layer (custom top-down E-GO sprites rotated by heading)
      await style.addSource(
        GeoJsonSource(id: _vehiclesSourceId, data: _emptyGeoJson),
      );
      await style.addLayer(
        SymbolStyleLayer(
          id: _vehiclesLayerId,
          sourceId: _vehiclesSourceId,
          layout: {
            'icon-image': ['get', 'icon'],
            'icon-rotate': ['get', 'heading'],
            'icon-rotation-alignment': 'map',
            'icon-size': 0.44,
            'icon-allow-overlap': true,
            'icon-ignore-placement': true,
          },
        ),
      );

      // Point markers (pickup / drop / current location)
      await style.addSource(
        GeoJsonSource(id: _markersSourceId, data: _emptyGeoJson),
      );
      await style.addLayer(
        CircleStyleLayer(
          id: _markersLayerId,
          sourceId: _markersSourceId,
          paint: {
            'circle-color': ['get', 'color'],
            'circle-radius': ['get', 'radius'],
            'circle-stroke-color': '#FFFFFF',
            'circle-stroke-width': 2.5,
          },
        ),
      );
      await style.addLayer(
        SymbolStyleLayer(
          id: _markerLabelsId,
          sourceId: _markersSourceId,
          layout: {
            'text-field': ['get', 'label'],
            'text-size': 10,
            'text-allow-overlap': true,
            'text-ignore-placement': true,
          },
          paint: {
            'text-color': '#FFFFFF',
          },
        ),
      );

      if (mounted) {
        setState(() {
          _styleLoaded = true;
          _mapError = false;
        });
      } else {
        _styleLoaded = true;
      }
      await _updateGeoJsonSources(fitRoute: widget.fitRouteOnUpdate);
    } catch (e) {
      debugPrint('[EGoMapView] Style layer setup failed: $e');
      if (mounted) setState(() => _mapError = true);
    }
  }

  void _onEvent(MapEvent event) {
    if (event is MapEventStartMoveCamera) {
      if (event.reason == CameraChangeReason.apiGesture) {
        _markUserGesture();
      }
    }
    if (event is MapEventMoveCamera && _userGestureActive) {
      final c = event.camera.center;
      widget.onCameraCenterChanged?.call(LatLng(c.lat, c.lon));
    }
  }

  void _markUserGesture() {
    _userGestureActive = true;
    _gestureEndTimer?.cancel();
    _gestureEndTimer = Timer(const Duration(milliseconds: 650), () {
      _userGestureActive = false;
    });
  }

  // ── GeoJSON source updates ─────────────────────────────────────

  Future<void> _updateGeoJsonSources({bool fitRoute = false}) async {
    final style = _style;
    final mc = _mapController;
    if (style == null || !_styleLoaded) return;

    try {
      await style.updateGeoJsonSource(
        id: _completedRouteSourceId,
        data: _lineGeoJson(widget.completedRoute),
      );
      await style.updateGeoJsonSource(
        id: _routeSourceId,
        data: _lineGeoJson(widget.route),
      );
      await style.updateGeoJsonSource(
        id: _vehiclesSourceId,
        data: _vehiclesGeoJson,
      );
      await style.updateGeoJsonSource(
        id: _markersSourceId,
        data: _markersGeoJson,
      );

      if (widget.fitRouteOnUpdate && widget.route.length > 1 && mc != null) {
        final bounds = EGoGeoBounds.fromPoints([
          ...widget.completedRoute,
          ...widget.route,
        ]).toLngLatBounds();
        await mc.fitBounds(
          bounds: bounds,
          padding: EdgeInsets.only(
            top: 76,
            left: 44,
            bottom: widget.cameraBottomPadding + 24,
            right: 44,
          ),
        );
      }
    } catch (e) {
      debugPrint('[EGoMapView] Source update failed: $e');
    }
  }

  static Geographic _toGeographic(LatLng ll) =>
      Geographic(lon: ll.longitude, lat: ll.latitude);

  static const _emptyGeoJson = '{"type":"FeatureCollection","features":[]}';

  String _lineGeoJson(List<LatLng> points) => jsonEncode({
        'type': 'FeatureCollection',
        'features': points.length < 2
            ? const []
            : [
                {
                  'type': 'Feature',
                  'properties': const <String, dynamic>{},
                  'geometry': {
                    'type': 'LineString',
                    'coordinates': points
                        .map((p) => [p.longitude, p.latitude])
                        .toList(growable: false),
                  },
                },
              ],
      });

  String get _markersGeoJson => jsonEncode({
        'type': 'FeatureCollection',
        'features': widget.markers.map((m) {
          return {
            'type': 'Feature',
            'properties': {
              'color':
                  '#${m.color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}',
              'label': m.label,
              'radius': m.radius,
            },
            'geometry': {
              'type': 'Point',
              'coordinates': [m.coordinate.longitude, m.coordinate.latitude],
            },
          };
        }).toList(growable: false),
      });

  String get _vehiclesGeoJson => jsonEncode({
        'type': 'FeatureCollection',
        'features': widget.vehicles.map((v) {
          return {
            'type': 'Feature',
            'id': v.id,
            'properties': {
              'icon': v.kind == EGoVehicleMarkerKind.toto
                  ? EGoVehicleMapSprites.totoImageId
                  : EGoVehicleMapSprites.bikeImageId,
              'heading': v.headingDegrees,
            },
            'geometry': {
              'type': 'Point',
              'coordinates': [v.coordinate.longitude, v.coordinate.latitude],
            },
          };
        }).toList(growable: false),
      });
}

class _CompactAttributionBadge extends StatelessWidget {
  const _CompactAttributionBadge();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Text(
          OpenFreeMapConfig.attribution,
          style: TextStyle(
            fontSize: 9.5,
            color: Color(0xFF475569),
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

/// Small imperative camera adapter for screens that expose recenter/fit actions.
class EGoMapController {
  MapController? _mc;

  void _attach(MapController mc) => _mc = mc;

  bool get isAttached => _mc != null;

  void move(LatLng center, double zoom) {
    _mc?.animateCamera(
      center: Geographic(lon: center.longitude, lat: center.latitude),
      zoom: zoom,
    );
  }

  void moveInstant(LatLng center, double zoom) {
    _mc?.moveCamera(
      center: Geographic(lon: center.longitude, lat: center.latitude),
      zoom: zoom,
    );
  }

  Future<void> fitPoints(
    List<LatLng> points, {
    EdgeInsets padding = const EdgeInsets.all(48),
  }) async {
    if (points.length < 2) return;
    await _mc?.fitBounds(
      bounds: EGoGeoBounds.fromPoints(points).toLngLatBounds(),
      padding: padding,
    );
  }

  Future<void> fitBounds({
    required LngLatBounds bounds,
    EdgeInsets padding = EdgeInsets.zero,
  }) async {
    await _mc?.fitBounds(bounds: bounds, padding: padding);
  }
}
