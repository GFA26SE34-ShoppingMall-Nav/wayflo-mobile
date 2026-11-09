import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_event_details_page.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../controllers/building_3d_controller.dart';
import 'indoor_map_view.dart';

/// Only the canvas is web-based; Flutter retains authentication, APIs and UI.
class OwnerThreeMapView extends StatefulWidget {
  const OwnerThreeMapView({
    super.key,
    required this.controller,
    required this.building,
    required this.onSpaceTap,
    this.onPresentationChanged,
  });
  final Building3DController controller;
  final BuildingModel building;
  final ValueChanged<String?> onSpaceTap;
  final ValueChanged<bool>? onPresentationChanged;
  @override
  State<OwnerThreeMapView> createState() => _OwnerThreeMapViewState();
}

class _OwnerThreeMapViewState extends State<OwnerThreeMapView> {
  WebViewController? _web;
  bool _ready = false;
  bool _failed = false;
  String _failureCode = '';
  bool _sending = false;
  String? _sentKey;
  List<Map<String, dynamic>>? _sentModels;
  Timer? _loadTimeout;
  List<VisitorEvent> _events = const [];
  int _eventsGeneration = 0;
  Building3DController get _c => widget.controller;

  @override
  void initState() {
    super.initState();
    _c.addListener(_sync);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _web == null) widget.onPresentationChanged?.call(true);
    });
    // Keep desktop/web previews working; native mobile uses the Owner renderer.
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      _web = WebViewController()
        ..setBackgroundColor(WayFloTokens.mapCanvas)
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..addJavaScriptChannel('WayFloNative', onMessageReceived: _message)
        ..setNavigationDelegate(
          NavigationDelegate(
            onNavigationRequest: (r) =>
                r.url.startsWith('file:') || r.url == 'about:blank'
                ? NavigationDecision.navigate
                : NavigationDecision.prevent,
            onWebResourceError: (e) {
              _log(
                'resource code=${e.errorCode} main=${e.isForMainFrame} ${e.description}',
              );
              if (e.isForMainFrame == true) _fail('page');
            },
            onPageStarted: (_) => _log('page-start'),
            onPageFinished: (_) => _probe(),
          ),
        )
        ..loadFlutterAsset('assets/owner_map3d/index.html');
      unawaited(_loadEvents(widget.building));
      final platform = _web!.platform;
      if (platform is AndroidWebViewController) {
        platform.setOnConsoleMessage(
          (message) => _log('console ${message.message}'),
        );
      }
      _loadTimeout = Timer(const Duration(seconds: 12), () {
        if (!_ready) {
          _probe();
          _fail('timeout');
        }
      });
    }
  }

  Future<void> _loadEvents(BuildingModel building) async {
    final generation = ++_eventsGeneration;
    try {
      final events = await ApiVisitorEventSource(
        AppDependencies.dioClient.dio,
      ).live(building);
      if (!mounted || generation != _eventsGeneration) return;
      _events = events;
      await _sync();
    } on Object catch (error) {
      _log('events-unavailable ${error.runtimeType}');
    }
  }

  Future<void> _openEvents(Object? ids) async {
    if (ids is! List) return;
    final events = _events.where((event) => ids.contains(event.id)).toList();
    if (events.isEmpty) return;
    final event = events.length == 1
        ? events.single
        : await showModalBottomSheet<VisitorEvent>(
            context: context,
            showDragHandle: true,
            builder: (context) => SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final event in events)
                    ListTile(
                      title: Text(event.title),
                      subtitle: Text(event.schedule),
                      onTap: () => Navigator.pop(context, event),
                    ),
                ],
              ),
            ),
          );
    if (!mounted || event == null) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => VisitorEventDetailsPage(event: event)),
    );
  }

  void _message(JavaScriptMessage message) {
    if (!mounted) return;
    try {
      final data = jsonDecode(message.message) as Map<String, dynamic>;
      switch (data['type']) {
        case 'presented':
          if (data['key'] == _key && _sentKey == _key) {
            widget.onPresentationChanged?.call(true);
          }
          break;
        case 'boot':
          _log('html-boot');
        case 'ready':
          _log('scene-ready');
          _loadTimeout?.cancel();
          _sentKey = null;
          _sentModels = null;
          _ready = true;
          setState(() {});
          _sync();
        case 'space':
          final id = data['id'];
          if (id == null || (id is String && _c.spaceById(id) != null)) {
            widget.onSpaceTap(id as String?);
          }
        case 'floor':
          final id = data['id'];
          if (_c.floors.any((f) => f.floorId == id)) {
            _c.selectFloor(id as String);
          }
        case 'touring':
          _c.setRouteTouring(data['id'] == true);
        case 'events':
          unawaited(_openEvents(data['id']));
        case 'trace':
          _log('trace ${data['message']}');
          break;
        case 'error':
          _log('js-error ${data['reason']} ${data['message']}');
          _fail('javascript');
      }
    } on Object catch (error) {
      _log('channel-error ${error.runtimeType}');
      _fail('channel');
    }
  }

  void _log(String message) {
    if (RegExp(
      'accessToken|refreshToken|Authorization|idToken',
      caseSensitive: false,
    ).hasMatch(message)) {
      return;
    }
    debugPrint(
      '[Owner3D] ${message.length > 400 ? message.substring(0, 400) : message}',
    );
  }

  Future<void> _probe() async {
    if (!mounted || _web == null) return;
    try {
      final result = await _web!.runJavaScriptReturningResult(
        "JSON.stringify({state:document.readyState,bridge:typeof window.WayFloMap,native:typeof window.WayFloNative,canvases:document.querySelectorAll('canvas').length})",
      );
      _log('probe $result');
    } on Object catch (error) {
      _log('probe-error ${error.runtimeType}');
    }
  }

  void _fail(String code) {
    _log('fallback $code');
    if (mounted) {
      setState(() {
        _failed = true;
        _failureCode = code;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onPresentationChanged?.call(true);
      });
    }
  }

  @override
  void didUpdateWidget(OwnerThreeMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.building.id != widget.building.id && _web != null) {
      _events = const [];
      unawaited(_loadEvents(widget.building));
      unawaited(_sync());
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_sync);
      _c.addListener(_sync);
      _sentKey = null;
      _sentModels = null;
      _sync();
    }
  }

  List<double> _local(List<double> lngLat) {
    final a = _c.anchor;
    return [
      (lngLat[0] - a.longitude) *
              111320 *
              math.cos(a.latitude * math.pi / 180) +
          a.originX,
      (lngLat[1] - a.latitude) * 110574 + a.originY,
    ];
  }

  String get _key =>
      '${_c.selectedFloorId}|${_c.selectedSpaceId}|'
      '${identityHashCode(_c.geoJson)}|${identityHashCode(_c.routeGeoJson)}|${identityHashCode(_c.route)}|'
      '${identityHashCode(_events)}|'
      '${_c.fitCount}|${_c.focusCount}|${_c.cameraCount}|${_c.routeTourSignal}';

  Future<void> _sync() async {
    if (!_ready || _failed || _sending || !mounted || _web == null) return;
    if (_sentKey == _key) return;
    _sending = true;
    widget.onPresentationChanged?.call(false);
    final key = _key;
    try {
      final routes = <Map<String, dynamic>>[];
      for (final f in (_c.routeGeoJson?['features'] as List? ?? [])) {
        final g = f['geometry'];
        routes.add({
          'kind': f['properties']['kind'],
          'type': g['type'],
          'points': g['type'] == 'Point'
              ? [
                  _local(
                    (g['coordinates'] as List)
                        .cast<num>()
                        .map((n) => n.toDouble())
                        .toList(),
                  ),
                ]
              : [
                  for (final p in g['coordinates'] as List)
                    _local(
                      (p as List).cast<num>().map((n) => n.toDouble()).toList(),
                    ),
                ],
        });
      }
      final models = _c.ownerFloorModels;
      final payload = {
        if (!identical(models, _sentModels)) 'models': models,
        'events': [
          for (final event in _events)
            if (event.id != null)
              {
                'id': event.id,
                'title': event.title,
                'endTime': event.endTime?.toIso8601String(),
                'poiIds': event.poiIds.isNotEmpty
                    ? event.poiIds
                    : [if (event.poiId != null) event.poiId],
              },
        ],
        'selectedFloorId': _c.selectedFloorId,
        'selectedSpaceId': _c.selectedSpaceId,
        'onlySelected': _c.selectedFloorId != null,
        'dragMode': 'rotate',
        'viewMode': _c.view2D ? '2d' : '3d',
        'routes': routes,
        'focusedStep': _c.focusedStep,
        'milestone': _c.routeMilestone,
        'lastStep':
            _c.focusedStep != null &&
            _c.focusedStep == (_c.route?.steps.length ?? 0) - 1,
        'routeLegs': [
          for (final leg in _c.route?.legs ?? [])
            {
              'floorId': leg.floorId,
              'points': [
                for (final point in leg.coordinates)
                  [
                    point[0] +
                        (_c.floors
                                .where((f) => f.floorId == leg.floorId)
                                .firstOrNull
                                ?.offsetX ??
                            0),
                    point[1] +
                        (_c.floors
                                .where((f) => f.floorId == leg.floorId)
                                .firstOrNull
                                ?.offsetY ??
                            0),
                  ],
              ],
            },
        ],
        'rides': [
          for (final transition in _c.route?.transitions ?? []) transition.type,
        ],
        'transitions': [
          for (final t in _c.route?.transitions ?? [])
            {
              'type': t.type,
              'afterLeg': t.afterLeg,
              'fromFloorId': t.fromFloorId,
              'toFloorId': t.toFloorId,
            },
        ],
        'tourSignal': _c.routeTourSignal,
        'fit': _c.fitCount,
        'focus': _c.focusCount,
        'focusBearing': _c.focusBearing,
        'target': _c.focusTarget == null ? null : _local(_c.focusTarget!),
        'camera': _c.cameraCount,
        'rotate': _c.cameraRotate,
        'tilt': _c.cameraTilt,
        'north': _c.cameraNorth,
      };
      final present = widget.onPresentationChanged == null
          ? ''
          : 'requestAnimationFrame(()=>requestAnimationFrame(()=>'
                'window.WayFloNative.postMessage(JSON.stringify({type:"presented",key:${jsonEncode(key)}}))));';
      await _web!.runJavaScript(
        'window.WayFloMap.setState(${jsonEncode(payload)});$present',
      );
      _sentKey = key;
      _sentModels = models;
    } on Object catch (error) {
      _log('sync-error ${error.runtimeType}');
      _fail('data');
    } finally {
      _sending = false;
    }
    if (mounted && !_failed && _sentKey != _key) _sync();
  }

  @override
  void dispose() {
    _loadTimeout?.cancel();
    _c.removeListener(_sync);
    _web
        ?.runJavaScript('window.WayFloMap?.dispose();')
        .catchError((Object _) {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_web == null || _failed) {
      return Stack(
        children: [
          Positioned.fill(
            child: IndoorMapView(controller: _c, onSpaceTap: widget.onSpaceTap),
          ),
          if (_failed)
            Positioned(
              left: WfDashSpace.pageGutter,
              right: 64,
              bottom: 56,
              child: IgnorePointer(
                child: Material(
                  color: WfDashColors.glass,
                  borderRadius: WfDashRadius.all,
                  child: Padding(
                    padding: EdgeInsets.all(WfDashSpace.cardPadding),
                    child: Text(
                      'Chưa tải được bản đồ 3D mới ($_failureCode). Đang dùng bản đồ dự phòng.',
                      style: WayFloTypography.caption,
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    }
    return Stack(
      children: [
        Positioned.fill(
          child: WebViewWidget(
            controller: _web!,
            gestureRecognizers: {
              Factory<OneSequenceGestureRecognizer>(
                () => EagerGestureRecognizer(),
              ),
            },
          ),
        ),
        if (!_ready)
          const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
      ],
    );
  }
}
