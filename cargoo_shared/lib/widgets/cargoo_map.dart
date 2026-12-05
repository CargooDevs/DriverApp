import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:material_ui/material_ui.dart';

import '../models/geo.dart';
import '../services/location_service.dart';
import '../services/map_config.dart';

/// Lets a screen move the map by code (for example a "centre on me" button).
/// Create one, pass it to [CargooMap.controller], and call its methods.
class CargooMapController {
  _CargooMapState? _state;

  /// Smoothly moves the camera to [point]. Without [zoom] the current zoom is
  /// kept.
  Future<void> moveTo(GeoPoint point, {double? zoom}) async =>
      _state?._moveTo(point, zoom);

  /// Zooms the camera so the pick-up, drop-off, driver and route are all
  /// visible (leaving room for the map's [CargooMap.padding]).
  Future<void> fitToContent() async => _state?._fitToContent();
}

/// The map used by both apps: TomTom vector map drawn with MapLibre.
///
/// It is declarative: change the properties and call setState, and the map
/// redraws the markers and the route line. Put it as the first child of a
/// Stack and place your sheets and buttons on top (MapLibre draws as a native
/// view, so Flutter widgets cannot go inside it).
///
/// - [pickup], [dropoff]: green and orange dots.
/// - [driver]: navy dot (live driver position).
/// - [route]: the line between pick-up and drop-off.
/// - [showMyLocation]: blue "you are here" dot; asks for permission first.
/// - [padding]: space covered by overlays (such as a bottom sheet) so the
///   route is fitted into the visible part only.
class CargooMap extends StatefulWidget {
  /// Where the camera starts. When null, the map opens on the user's position
  /// if [showMyLocation] is on, otherwise on Luanda.
  final GeoPoint? center;
  final double zoom;
  final GeoPoint? pickup;
  final GeoPoint? dropoff;
  final GeoPoint? driver;
  final List<GeoPoint> route;
  final bool showMyLocation;
  final EdgeInsets padding;

  /// Re-frame the camera automatically when pick-up, drop-off or the route
  /// change.
  final bool autoFit;

  /// Called when the user taps the map (for example to choose a location).
  final ValueChanged<GeoPoint>? onTap;

  /// Called when "my location" cannot be used (GPS off, permission denied...).
  final ValueChanged<LocationException>? onLocationProblem;
  final CargooMapController? controller;

  const CargooMap({
    super.key,
    this.center,
    this.zoom = MapConfig.defaultZoom,
    this.pickup,
    this.dropoff,
    this.driver, 
    this.route = const [],
    this.showMyLocation = false,
    this.padding = EdgeInsets.zero,
    this.autoFit = true,
    this.onTap,
    this.onLocationProblem,
    this.controller,
  });

  @override
  State<CargooMap> createState() => _CargooMapState();
}

class _CargooMapState extends State<CargooMap> {
  static const _pickupColor = '#1B8A5A';
  static const _dropoffColor = '#FF5F1F';
  static const _driverColor = '#12233F';
  static const _routeColor = '#FF5F1F';

  MapLibreMapController? _map;
  bool _styleReady = false;
  bool _locationGranted = false;
  bool _centeredOnUser = false;

  Line? _routeLine;
  List<GeoPoint>? _drawnRoute;
  Circle? _pickupDot;
  Circle? _dropoffDot;
  Circle? _driverDot;

  // Overlay updates are async; this makes sure two never run at once.
  bool _syncing = false;
  bool _syncAgain = false;

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
    if (widget.showMyLocation) _enableMyLocation();
  }

  @override
  void didUpdateWidget(CargooMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?._state = null;
      widget.controller?._state = this;
    }
    if (widget.showMyLocation && !oldWidget.showMyLocation) {
      _enableMyLocation();
    }

    final contentChanged = oldWidget.pickup != widget.pickup ||
        oldWidget.dropoff != widget.dropoff ||
        !identical(oldWidget.route, widget.route);
    final driverChanged = oldWidget.driver != widget.driver;
    if (contentChanged || driverChanged) {
      _syncOverlays().then((_) {
        if (contentChanged && widget.autoFit) _fitToContent();
      });
    }
  }

  @override
  void dispose() {
    widget.controller?._state = null;
    super.dispose();
  }

  /// Asks for location permission and turns on the blue dot when granted.
  Future<void> _enableMyLocation() async {
    try {
      await LocationService.ensurePermission();
      if (!mounted) return;
      setState(() => _locationGranted = true);
      _centerOnUserIfNeeded();
    } on LocationException catch (e) {
      widget.onLocationProblem?.call(e);
    }
  }

  /// Moves the camera to the user once, when nothing else decided the view.
  Future<void> _centerOnUserIfNeeded() async {
    if (_centeredOnUser ||
        !_styleReady ||
        !_locationGranted ||
        widget.center != null ||
        widget.pickup != null) {
      return;
    }
    _centeredOnUser = true;
    try {
      final point = await LocationService.currentPoint();
      if (mounted) await _moveTo(point, MapConfig.placeZoom);
    } catch (_) {
      // No GPS fix: stay on the default view.
    }
  }

  Future<void> _onStyleLoaded() async {
    _styleReady = true;
    await _syncOverlays();
    if (widget.autoFit) await _fitToContent();
    _centerOnUserIfNeeded();
  }

  /// Draws, moves or removes the route line and the three dots so they match
  /// the widget's properties.
  Future<void> _syncOverlays() async {
    if (!_styleReady || _map == null) return;
    if (_syncing) {
      _syncAgain = true;
      return;
    }
    _syncing = true;
    try {
      do {
        _syncAgain = false;
        await _syncRoute();
        _pickupDot = await _syncDot(_pickupDot, widget.pickup, _pickupColor);
        _dropoffDot = await _syncDot(_dropoffDot, widget.dropoff, _dropoffColor);
        _driverDot = await _syncDot(_driverDot, widget.driver, _driverColor);
      } while (_syncAgain);
    } finally {
      _syncing = false;
    }
  }

  Future<void> _syncRoute() async {
    final map = _map!;
    if (identical(_drawnRoute, widget.route)) return;
    if (_routeLine != null) {
      await map.removeLine(_routeLine!);
      _routeLine = null;
    }
    if (widget.route.length >= 2) {
      _routeLine = await map.addLine(LineOptions(
        geometry: [for (final p in widget.route) LatLng(p.lat, p.lng)],
        lineColor: _routeColor,
        lineWidth: 5.0,
        lineOpacity: 0.9,
        lineJoin: 'round',
      ));
    }
    _drawnRoute = widget.route;
  }

  Future<Circle?> _syncDot(Circle? current, GeoPoint? point, String color) async {
    final map = _map!;
    if (point == null) {
      if (current != null) await map.removeCircle(current);
      return null;
    }
    final position = LatLng(point.lat, point.lng);
    if (current == null) {
      return map.addCircle(CircleOptions(
        geometry: position,
        circleRadius: 9,
        circleColor: color,
        circleStrokeColor: '#FFFFFF',
        circleStrokeWidth: 3,
      ));
    }
    await map.updateCircle(current, CircleOptions(geometry: position));
    return current;
  }

  Future<void> _moveTo(GeoPoint point, double? zoom) async {
    final map = _map;
    if (map == null || !_styleReady) return;
    final target = LatLng(point.lat, point.lng);
    await map.animateCamera(zoom == null
        ? CameraUpdate.newLatLng(target)
        : CameraUpdate.newLatLngZoom(target, zoom));
  }

  Future<void> _fitToContent() async {
    final map = _map;
    if (map == null || !_styleReady) return;

    final points = <GeoPoint>[
      ...widget.route,
      if (widget.pickup != null) widget.pickup!,
      if (widget.dropoff != null) widget.dropoff!,
      if (widget.driver != null) widget.driver!,
    ];
    if (points.isEmpty) return;

    var minLat = points.first.lat, maxLat = points.first.lat;
    var minLng = points.first.lng, maxLng = points.first.lng;
    for (final p in points) {
      if (p.lat < minLat) minLat = p.lat;
      if (p.lat > maxLat) maxLat = p.lat;
      if (p.lng < minLng) minLng = p.lng;
      if (p.lng > maxLng) maxLng = p.lng;
    }

    // One place (or places almost on top of each other): just centre on it.
    if ((maxLat - minLat).abs() < 0.0001 && (maxLng - minLng).abs() < 0.0001) {
      await _moveTo(points.first, MapConfig.placeZoom);
      return;
    }

    const margin = 40.0;
    await map.animateCamera(CameraUpdate.newLatLngBounds(
      LatLngBounds(
        southwest: LatLng(minLat, minLng),
        northeast: LatLng(maxLat, maxLng),
      ),
      left: widget.padding.left + margin,
      top: widget.padding.top + margin,
      right: widget.padding.right + margin,
      bottom: widget.padding.bottom + margin,
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (!MapConfig.isConfigured) {
      return const ColoredBox(
        color: Color(0xFFEFF1F4),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Mapa não configurado.\nExecute a app com --dart-define=TOMTOM_API_KEY=...',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final start = widget.center ?? MapConfig.defaultCenter;
    return MapLibreMap(
      styleString: MapConfig.styleUrl,
      initialCameraPosition: CameraPosition(
        target: LatLng(start.lat, start.lng),
        zoom: widget.zoom,
      ),
      onMapCreated: (controller) => _map = controller,
      onStyleLoadedCallback: _onStyleLoaded,
      myLocationEnabled: widget.showMyLocation && _locationGranted,
      myLocationTrackingMode: MyLocationTrackingMode.none,
      compassEnabled: false,
      onMapClick: widget.onTap == null
          ? null
          : (point, latLng) =>
              widget.onTap!(GeoPoint(latLng.latitude, latLng.longitude)),
    );
  }
}