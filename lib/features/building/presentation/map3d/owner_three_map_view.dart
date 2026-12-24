import 'utility_pin_icon.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_event_details_page.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../controllers/building_3d_controller.dart';
import 'indoor_map_view.dart';
import 'indoor_geojson.dart' show ownerRouteFeatures;
import 'owner_web_scene_stub.dart'
    if (dart.library.js_interop) 'owner_web_scene_web.dart';

/// Only the canvas is web-based; Flutter retains authentication, APIs and UI.
class OwnerThreeMapView extends StatefulWidget {
  const OwnerThreeMapView({
    super.key,
    required this.controller,
    required this.building,
    required this.onSpaceTap,
    this.onPresentationChanged,
    this.routeStart,
    this.routeDestination,
    this.renderingEnabled = true,
    this.utilityPins = const [],
    this.selectedUtilityId,
    this.onUtilityTap,
  });
  final Building3DController controller;
  final BuildingModel building;
  final ValueChanged<String?> onSpaceTap;
  final ValueChanged<bool>? onPresentationChanged;
  final RouteEndpoint? routeStart;
  final RouteEndpoint? routeDestination;
  final bool renderingEnabled;
  final List<Map<String, dynamic>> utilityPins;
  final String? selectedUtilityId;
  final ValueChanged<String>? onUtilityTap;
  @override
  State<OwnerThreeMapView> createState() => _OwnerThreeMapViewState();
}

class _OwnerThreeMapViewState extends State<OwnerThreeMapView> {
  WebViewController? _web;
  OwnerWebSceneBridge? _webScene;
  bool _ready = false;
  bool _failed = false;
  String _failureCode = '';
  bool _sending = false;
  String? _sentKey;
  List<Map<String, dynamic>>? _sentModels;
  Timer? _loadTimeout;
  List<VisitorEvent> _events = const [];
  int _eventsGeneration = 0;
  int _logoGeneration = 0;
  Map<String, ({String? url, String? brandId, String? photo})>? _logoTargets;
  final _logoImages = <String, Future<String?>>{};
  late final _logoDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
      responseType: ResponseType.bytes,
    ),
  );
  Building3DController get _c => widget.controller;

  bool get _hasOwnerScene => _web != null || _webScene != null;

  Future<void> _runJs(String script) async {
    if (_web != null) {
      await _web!.runJavaScript(script);
    } else if (_webScene != null) {
      await _webScene!.eval(script);
    }
  }

  @override
  void initState() {
    super.initState();
    _c.addListener(_sync);
    if (kIsWeb) {
      _webScene = createOwnerWebSceneBridge(
        onMessage: _rawMessage,
        onLoaded: _probe,
        onError: () => _fail('page'),
      );
      if (_webScene != null) {
        unawaited(_loadEvents(widget.building));
        _loadTimeout = Timer(const Duration(seconds: 12), () {
          if (!_ready) {
            _probe();
            _fail('timeout');
          }
        });
      }
    } else if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      _web = WebViewController()
        ..setBackgroundColor(WayFloTokens.mapCanvas)
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..addJavaScriptChannel(
          'WayFloNative',
          onMessageReceived: (m) => _rawMessage(m.message),
        )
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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_hasOwnerScene) widget.onPresentationChanged?.call(true);
    });
  }

  Future<String?> _loadLogoImage(
    String? url,
    String? brandId, {
    bool thumbnail = false,
  }) async {
    try {
      if (url == null && brandId != null) {
        url = await _c
            .getBrandLogo(brandId)
            .timeout(const Duration(seconds: 5));
      }
      if (url == null || !mounted) return null;
      final response = await _logoDio.get<List<int>>(url);
      final contentType =
          response.headers.value(Headers.contentTypeHeader) ?? '';
      final mime = contentType.split(';').first.trim().toLowerCase();
      const allowed = {
        'image/png',
        'image/jpeg',
        'image/webp',
        'image/avif',
        'image/gif',
      };
      const maxBytes = 2 * 1024 * 1024;
      final data = response.data;
      if (response.statusCode != 200 ||
          data == null ||
          data.isEmpty ||
          data.length > maxBytes ||
          !allowed.contains(mime)) {
        return null;
      }
      final encoded = Uint8List.fromList(data);
      if (!thumbnail && encoded.length <= 128 * 1024) {
        return 'data:$mime;base64,${base64Encode(encoded)}';
      }
      final codec = await ui.instantiateImageCodecWithSize(
        await ui.ImmutableBuffer.fromUint8List(encoded),
        getTargetSize: (width, height) => width >= height
            ? ui.TargetImageSize(width: math.min(width, 96))
            : ui.TargetImageSize(height: math.min(height, 96)),
      );
      try {
        final frame = await codec.getNextFrame();
        try {
          final png = await frame.image.toByteData(
            format: ui.ImageByteFormat.png,
          );
          return png == null
              ? null
              : 'data:image/png;base64,${base64Encode(png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes))}';
        } finally {
          frame.image.dispose();
        }
      } finally {
        codec.dispose();
      }
    } on Object {
      return null;
    }
  }

  Future<void> _loadPoiLogos() async {
    final targets = _c.visiblePoiLogos;
    if (mapEquals(targets, _logoTargets)) return;
    _logoTargets = targets;
    final generation = ++_logoGeneration;
    final entries = targets.entries.toList();
    var sent = 0;
    // Keep image downloads out of the initial scene and limit concurrent requests.
    for (var start = 0; start < entries.length; start += 6) {
      if (!mounted || _failed || generation != _logoGeneration) return;
      final thumbnails = await Future.wait(
        entries.skip(start).take(6).map((entry) async {
          final logo = entry.value;
          final url = logo.url;
          var image = url == null
              ? null
              : await _logoImages.putIfAbsent(
                  url,
                  () => _loadLogoImage(url, null),
                );
          final brand = logo.brandId;
          if (image == null && brand != null && mounted) {
            image = await _logoImages.putIfAbsent(
              'brand:$brand',
              () => _loadLogoImage(null, brand),
            );
          }
          final photo = logo.photo;
          if (image == null && photo != null && mounted) {
            image = await _logoImages.putIfAbsent(
              'photo:$photo',
              () => _loadLogoImage(photo, null, thumbnail: true),
            );
          }
          return MapEntry(entry.key, image);
        }),
      );
      if (!mounted || _failed || generation != _logoGeneration) return;
      final logos = {
        for (final entry in thumbnails)
          if (entry.value != null) entry.key: entry.value,
      };
      if (logos.isEmpty) continue;
      try {
        await _runJs('window.WayFloMap?.addPoiLogos(${jsonEncode(logos)});');
        sent += logos.length;
      } on Object {
        return;
      }
    }
    _log('poi-logos sent=$sent available=${entries.length}');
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
        : await showWayFloGlassSheet<VisitorEvent>(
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
      MaterialPageRoute(
        builder: (_) =>
            VisitorEventDetailsPage(event: event, viewSource: ViewSource.map),
      ),
    );
  }

  void _rawMessage(String raw) {
    if (!mounted) return;
    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      switch (data['type']) {
        case 'presented':
          if (data['key'] == _key && _sentKey == _key) {
            widget.onPresentationChanged?.call(true);
          }
          break;
        case 'boot':
          _log('html-boot');
        case 'ready':
          unawaited(_syncRenderActivity());
          _log('scene-ready');
          _loadTimeout?.cancel();
          _sentKey = null;
          _sentModels = null;
          _ready = true;
          setState(() {});
          _logoTargets = null;
          _sync();
        case 'utility':
          if (data['id'] is String) {
            widget.onUtilityTap?.call(data['id'] as String);
          }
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
    if (!mounted || !_hasOwnerScene) return;
    try {
      const script =
          "JSON.stringify({state:document.readyState,bridge:typeof window.WayFloMap,native:typeof window.WayFloNative,canvases:document.querySelectorAll('canvas').length})";
      final result = _web != null
          ? await _web!.runJavaScriptReturningResult(script)
          : await _webScene!.evalResult(script);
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

  Future<void> _syncRenderActivity() async {
    try {
      await _runJs(
        'window.WayFloMap?.setRenderingEnabled?.(${widget.renderingEnabled});',
      );
    } catch (_) {
      // Navigation may still be loading; ready repeats the current value.
    }
  }

  @override
  void didUpdateWidget(OwnerThreeMapView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.renderingEnabled != widget.renderingEnabled) {
      unawaited(_syncRenderActivity());
    }
    if (oldWidget.building.id != widget.building.id && _hasOwnerScene) {
      _events = const [];
      unawaited(_loadEvents(widget.building));
      unawaited(_sync());
    }
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_sync);
      _c.addListener(_sync);
      _sentKey = null;
      _sentModels = null;
      _logoTargets = null;
      _sync();
    }
    if (oldWidget.selectedUtilityId != widget.selectedUtilityId ||
        !listEquals(oldWidget.utilityPins, widget.utilityPins)) {
      unawaited(_sync());
    }
    if (oldWidget.routeStart != widget.routeStart ||
        oldWidget.routeDestination != widget.routeDestination) {
      unawaited(_sync());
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
      '${_c.selectedFloorId}|${_c.selectedSpaceId}|${jsonEncode(widget.utilityPins)}|${widget.selectedUtilityId}|'
      '${identityHashCode(_c.geoJson)}|${identityHashCode(_c.routeGeoJson)}|${identityHashCode(_c.route)}|'
      '${identityHashCode(_c.mapBlocks)}|'
      '${identityHashCode(_events)}|'
      '${jsonEncode(widget.routeStart?.toJson())}|${jsonEncode(widget.routeDestination?.toJson())}|'
      '${_c.fitCount}|${_c.focusCount}|${_c.cameraCount}|${_c.routeTourSignal}';

  Future<void> _sync() async {
    if (!_ready || _failed || _sending || !mounted || !_hasOwnerScene) return;
    if (_sentKey == _key) return;
    _sending = true;
    widget.onPresentationChanged?.call(false);
    final key = _key;
    try {
      final routes = ownerRouteFeatures(_c.routeGeoJson, _local);
      final models = _c.ownerFloorModels;
      final utilityIcons = <String, String>{};
      for (final kind
          in widget.utilityPins
              .map((pin) => pin['kind'])
              .whereType<String>()
              .toSet()) {
        utilityIcons[kind] = await utilityPinIconPng(kind);
      }
      // The destination floor and route geometries must come from the same step.
      if (!mounted || _failed || key != _key) return;
      final focusedStep = _c.focusedStep;
      final steps = _c.route?.steps ?? const <RouteStep>[];
      final payload = {
        'fullGraphics': !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS,
        if (!identical(models, _sentModels)) 'models': models,
        'elevatorStops': _c.elevatorRouteStops,
        'events': [
          for (final event in _events)
            if (event.id != null)
              {
                'id': event.id,
                'title': event.title,
                'status': event.status ?? 'APPROVED',
                'phase': event.isOngoing ? 'ONGOING' : 'UPCOMING',
                'startTime': event.startTime?.toIso8601String(),
                'place': event.place?.toJson(),
                'endTime': event.endTime?.toIso8601String(),
                'poiIds': event.poiIds.isNotEmpty
                    ? event.poiIds
                    : [if (event.poiId != null) event.poiId],
              },
        ],
        'selectedFloorId': _c.selectedFloorId,
        'selectedSpaceId': _c.selectedSpaceId,
        'utilityPins': widget.utilityPins,
        'utilityIcons': utilityIcons,
        'utilityColor':
            '#${WayFloTokens.brandBlue.toARGB32().toRadixString(16).substring(2)}',
        'utilityActiveColor':
            '#${WayFloTokens.actionPressed.toARGB32().toRadixString(16).substring(2)}',
        'selectedUtilityId': widget.selectedUtilityId,
        'routeEndpoints': [
          if (widget.routeStart case final endpoint?) endpoint.toJson(),
          if (widget.routeDestination case final endpoint?) endpoint.toJson(),
        ],
        'onlySelected': _c.selectedFloorId != null,
        'dragMode': 'rotate',
        'viewMode': _c.view2D ? '2d' : '3d',
        'routes': routes,
        'blocks': _c.ownerBlocks,
        'routeBlockedAreas': [
          for (final area
              in _c.route?.blockedAreas ?? const <RouteBlockedArea>[])
            {
              'blockId': area.blockId,
              'floorId': area.floorId,
              'rings': area.rings,
            },
        ],
        'focusedStep': focusedStep,
        'milestone': _c.routeMilestone,
        'lastStep': focusedStep != null && focusedStep == steps.length - 1,
        'verticalStep':
            focusedStep != null &&
            focusedStep >= 0 &&
            focusedStep < steps.length &&
            steps[focusedStep].kind == RouteStepKind.vertical,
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
        'floorOrders': {
          for (final floor in _c.floors) floor.floorId: floor.displayOrder,
        },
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
      // The frame acknowledgement can arrive before the platform call returns.
      _sentKey = key;
      await _runJs(
        'window.WayFloMap.setState(${jsonEncode(payload)});$present',
      );
      await _syncRenderActivity();
      _sentModels = models;
      unawaited(_loadPoiLogos());
    } on Object catch (error) {
      _log('sync-error ${error.runtimeType}');
      _fail('data');
    } finally {
      _sending = false;
      if (mounted && !_failed && _sentKey != _key) unawaited(_sync());
    }
  }

  @override
  void dispose() {
    _logoDio.close(force: true);
    _loadTimeout?.cancel();
    _c.removeListener(_sync);
    _web
        ?.runJavaScript('window.WayFloMap?.dispose();')
        .catchError((Object _) {});
    _webScene?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasOwnerScene || _failed) {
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
    final Widget sceneWidget;
    if (_webScene != null) {
      sceneWidget = _webScene!.buildView();
    } else {
      PlatformWebViewWidgetCreationParams viewParams =
          PlatformWebViewWidgetCreationParams(
            controller: _web!.platform,
            gestureRecognizers: {
              Factory<OneSequenceGestureRecognizer>(
                () => EagerGestureRecognizer(),
              ),
            },
          );
      if (_web!.platform is AndroidWebViewController) {
        // WebGL owns an Android surface. Compose it natively instead of routing
        // every camera frame through a Flutter SurfaceTexture/virtual display.
        viewParams =
            AndroidWebViewWidgetCreationParams.fromPlatformWebViewWidgetCreationParams(
              viewParams,
              displayWithHybridComposition: true,
            );
      }
      sceneWidget = WebViewWidget.fromPlatformCreationParams(
        params: viewParams,
      );
    }
    return Stack(
      children: [
        Positioned.fill(
          child: TickerMode(
            enabled: widget.renderingEnabled,
            child: Offstage(
              offstage: !widget.renderingEnabled,
              child: sceneWidget,
            ),
          ),
        ),
        if (!_ready)
          const Positioned.fill(
            child: ColoredBox(
              color: WayFloTokens.mapCanvas,
              child: WayFloLoading(
                label: 'Đang tải bản đồ 3D…',
                icon: Icons.layers_outlined,
              ),
            ),
          ),
      ],
    );
  }
}
