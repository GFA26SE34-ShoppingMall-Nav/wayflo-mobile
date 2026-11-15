import 'package:wayflo_mobile/core/location/native_map_rendering.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:math' show Point;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';

/// Draws a building's floors as extruded polygons on a MapLibre map with no basemap.
class IndoorMapView extends StatefulWidget {
  const IndoorMapView({
    super.key,
    required this.controller,
    required this.onSpaceTap,
  });

  final Building3DController controller;
  final ValueChanged<String?> onSpaceTap;

  @override
  State<IndoorMapView> createState() => _IndoorMapViewState();
}

class _IndoorMapViewState extends State<IndoorMapView> {
  static const _source = 'indoor';
  static const _roomLayer = 'indoor-room';
  static const _routeSource = 'route';
  static const _tilt = 55.0;

  // An empty style: a background colour and nothing else.
  static final _style = jsonEncode({
    'version': 8,
    'name': 'wayflo-indoor',
    'sources': <String, Object>{},
    'layers': [
      {
        'id': 'background',
        'type': 'background',
        'paint': {'background-color': '#EEF3FB'},
      },
    ],
  });

  MapLibreMapController? _map;
  bool _styleReady = false;
  int _fitCount = -1;
  int _focusCount = 0;
  int _cameraCount = 0;
  Object? _drawn;
  Object? _routeDrawn;

  Building3DController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.addListener(_sync);
  }

  @override
  void didUpdateWidget(IndoorMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_sync);
      widget.controller.addListener(_sync);
    }
  }

  @override
  void dispose() {
    _c.removeListener(_sync);
    super.dispose();
  }

  Future<void> _onStyleLoaded() async {
    final map = _map;
    if (map == null) return;
    await map.addGeoJsonSource(_source, {
      'type': 'FeatureCollection',
      'features': <Object>[],
    });
    await _addLayer(map, 'indoor-column', IndoorKind.column);
    await _addLayer(map, 'indoor-wall', IndoorKind.wall);
    await _addLayer(map, _roomLayer, IndoorKind.room);
    await _addRouteLayers(map);
    _styleReady = true;
    await _sync();
  }

  /// The route over the rooms: casing, line and start / end / floor-change dots.
  Future<void> _addRouteLayers(MapLibreMapController map) async {
    await map.addGeoJsonSource(_routeSource, {
      'type': 'FeatureCollection',
      'features': <Object>[],
    });
    final isBlocked = [
      '==',
      ['get', 'kind'],
      RouteKind.blocked,
    ];
    // Areas closed for now, under the route: red tint and outline.
    await map.addFillLayer(
      _routeSource,
      'route-blocked-fill',
      const FillLayerProperties(fillColor: '#E5484D', fillOpacity: 0.28),
      filter: isBlocked,
      enableInteraction: false,
    );
    await map.addLineLayer(
      _routeSource,
      'route-blocked-line',
      const LineLayerProperties(
        lineColor: '#E5484D',
        lineWidth: 2.0,
        lineDasharray: [2, 1.5],
      ),
      filter: isBlocked,
      enableInteraction: false,
    );
    final isLine = [
      '==',
      ['get', 'kind'],
      RouteKind.line,
    ];
    await map.addLineLayer(
      _routeSource,
      'route-casing',
      const LineLayerProperties(
        lineColor: '#FFFFFF',
        lineWidth: 9.0,
        lineCap: 'round',
        lineJoin: 'round',
      ),
      filter: isLine,
      enableInteraction: false,
    );
    await map.addLineLayer(
      _routeSource,
      'route-line',
      const LineLayerProperties(
        lineColor: selectedColor,
        lineWidth: 5.0,
        lineCap: 'round',
        lineJoin: 'round',
      ),
      filter: isLine,
      enableInteraction: false,
    );
    await map.addLineLayer(
      _routeSource,
      'route-step',
      const LineLayerProperties(
        lineColor: '#123E8C',
        lineWidth: 7.0,
        lineCap: 'round',
        lineJoin: 'round',
      ),
      filter: [
        '==',
        ['get', 'kind'],
        RouteKind.step,
      ],
      enableInteraction: false,
    );
    await map.addCircleLayer(
      _routeSource,
      'route-point',
      const CircleLayerProperties(
        circleRadius: 8.0,
        circleStrokeColor: '#FFFFFF',
        circleStrokeWidth: 3.0,
        circleColor: [
          'match',
          ['get', 'kind'],
          RouteKind.start,
          '#1E9E6A',
          RouteKind.end,
          '#E5484D',
          '#F59E0B',
        ],
      ),
      filter: [
        'match',
        ['get', 'kind'],
        [RouteKind.line, RouteKind.step, RouteKind.blocked],
        false,
        true,
      ],
      enableInteraction: false,
    );
  }

  Future<void> _addLayer(MapLibreMapController map, String id, String kind) {
    return map.addFillExtrusionLayer(
      _source,
      id,
      const FillExtrusionLayerProperties(
        fillExtrusionColor: ['get', 'color'],
        fillExtrusionHeight: ['get', 'height'],
        fillExtrusionBase: ['get', 'base'],
        fillExtrusionOpacity: 0.96,
      ),
      filter: [
        '==',
        ['get', 'kind'],
        kind,
      ],
      // Taps are read in _onTap. With interaction on, a tap on a room is
      // delivered as a feature tap and onMapClick never fires for it.
      enableInteraction: false,
    );
  }

  Future<void> _sync() async {
    final map = _map;
    if (map == null || !_styleReady || _c.status != Building3DStatus.ready) {
      return;
    }
    final data = _c.geoJson;
    // Redraw only when the picture changed, not for every search keystroke.
    if (!identical(data, _drawn)) {
      _drawn = data;
      await map.setGeoJsonSource(_source, data);
    }
    final routeData =
        _c.routeGeoJson ??
        const {'type': 'FeatureCollection', 'features': <Object>[]};
    if (!identical(routeData, _routeDrawn)) {
      _routeDrawn = routeData;
      await map.setGeoJsonSource(_routeSource, routeData);
    }
    if (_c.fitCount != _fitCount) {
      _fitCount = _c.fitCount;
      await _fit(map, data);
    }
    if (_c.focusCount != _focusCount && _c.focusTarget != null) {
      _focusCount = _c.focusCount;
      final target = _c.focusTarget!;
      await map.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(target[1], target[0]),
            zoom: _c.focusZoom,
            tilt: _tilt,
            // A route faces the way ahead; a room keeps the visitor's rotation.
            bearing: _c.focusBearing ?? map.cameraPosition?.bearing ?? 0,
          ),
        ),
        duration: const Duration(milliseconds: 700),
      );
    }
    if (_c.cameraCount != _cameraCount) {
      _cameraCount = _c.cameraCount;
      await _turn(map);
    }
  }

  /// A turn or tilt from the buttons (a mouse has no easy way to rotate).
  Future<void> _turn(MapLibreMapController map) async {
    final camera = map.cameraPosition;
    if (camera == null) return;
    if (_c.cameraNorth) {
      await map.animateCamera(CameraUpdate.bearingTo(0));
    } else if (_c.cameraRotate != 0) {
      await map.animateCamera(
        CameraUpdate.bearingTo((camera.bearing + _c.cameraRotate) % 360),
      );
    } else if (_c.cameraTilt != 0) {
      await map.animateCamera(
        CameraUpdate.tiltTo((camera.tilt + _c.cameraTilt).clamp(0.0, 70.0)),
      );
    }
  }

  Future<void> _fit(
    MapLibreMapController map,
    Map<String, dynamic> data,
  ) async {
    final bounds = _boundsOf(data);
    if (bounds == null) return;
    await map.animateCamera(
      CameraUpdate.newLatLngBounds(
        bounds,
        left: 32,
        right: 32,
        top: 72,
        bottom: 32,
      ),
      duration: const Duration(milliseconds: 500),
    );
    await map.animateCamera(CameraUpdate.tiltTo(_tilt));
  }

  LatLngBounds? _boundsOf(Map<String, dynamic> data) {
    double? minLat, maxLat, minLng, maxLng;
    for (final feature in data['features'] as List) {
      final rings = (feature as Map)['geometry']['coordinates'] as List;
      for (final ring in rings) {
        for (final point in ring as List) {
          final lng = (point as List)[0] as double;
          final lat = point[1] as double;
          minLng = minLng == null ? lng : math.min(minLng, lng);
          maxLng = maxLng == null ? lng : math.max(maxLng, lng);
          minLat = minLat == null ? lat : math.min(minLat, lat);
          maxLat = maxLat == null ? lat : math.max(maxLat, lat);
        }
      }
    }
    if (minLat == null) return null;
    return LatLngBounds(
      southwest: LatLng(minLat, minLng!),
      northeast: LatLng(maxLat!, maxLng!),
    );
  }

  Future<void> _onTap(Point<double> point, LatLng _) async {
    final map = _map;
    if (map == null || !_styleReady) return;
    final hits = await map.queryRenderedFeatures(point, [_roomLayer], null);
    String? spaceId;
    for (final hit in hits) {
      final properties = hit is Map ? hit['properties'] : null;
      if (properties is Map && properties['spaceId'] != null) {
        spaceId = properties['spaceId'].toString();
        break;
      }
    }
    widget.onSpaceTap(spaceId);
  }

  void _onMapCreated(MapLibreMapController map) {
    _map = map;
    unawaited(map.setMaximumFps(nativeMapMaximumFps));
  }

  @override
  Widget build(BuildContext context) {
    final anchor = _c.anchor;
    return MapLibreMap(
      styleString: _style,
      initialCameraPosition: CameraPosition(
        target: LatLng(anchor.latitude, anchor.longitude),
        zoom: 18,
        tilt: _tilt,
      ),
      onMapCreated: _onMapCreated,
      onStyleLoadedCallback: _onStyleLoaded,
      onMapClick: _onTap,
      compassEnabled: true,
      rotateGesturesEnabled: true,
      tiltGesturesEnabled: true,
      zoomGesturesEnabled: true,
      scrollGesturesEnabled: true,
      myLocationEnabled: false,
      attributionButtonMargins: const Point(8, 90),
      logoViewMargins: const Point(8, 90),
    );
  }
}
