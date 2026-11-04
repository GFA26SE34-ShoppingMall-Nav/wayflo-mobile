import '../widgets/indoor_map_ui.dart';
import '../../data/models/poi_metadata.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/indoor_place_labels.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/map_load_state.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_map_remote_data_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/controllers/building_3d_controller.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/owner_three_map_view.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/route_remote_data_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/navigation/presentation/pages/route_setup_page.dart';
import 'package:wayflo_mobile/features/navigation/presentation/start_point_source.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/poi_detail_sheet.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/kiosk_sheet.dart';
import 'package:wayflo_mobile/features/start_point/data/start_point_remote_data_source.dart';
import 'package:wayflo_mobile/features/start_point/presentation/qr_scan_page.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/route_panels.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/user_preferences.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_block.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/data/search_source.dart';
import 'package:wayflo_mobile/features/search/presentation/map_search_controller.dart';
import 'package:wayflo_mobile/features/visitor/presentation/poi_incident_report_page.dart';

/// Builds the map surface; a test hands in a plain widget.
typedef IndoorMapBuilder =
    Widget Function(
      BuildContext context,
      Building3DController controller,
      ValueChanged<String?> onSpaceTap,
    );

/// 3D view of a building's published indoor map, drawn natively with MapLibre.
class Building3DPage extends StatefulWidget {
  const Building3DPage({
    super.key,
    required this.building,
    this.dataSource,
    this.mapBuilder,
    this.routeDataSource,
    this.defaultRouteMode,
    this.clock,
    this.initialSpaceId,
    this.initialPoiId,
    this.openDirectionsToInitialPoi = false,
    this.journeyTitle,
    this.onJourneyCompleted,
    this.preparedRoute,
    this.enableStaffTools = false,
    this.onStaffOperations,
    this.onBack,
    this.searchSource,
    this.recommendationSource,
    this.startPointDataSource,
    this.scannerBuilder,
  });

  final BuildingModel building;
  final String? initialSpaceId;
  final String? initialPoiId;
  final bool openDirectionsToInitialPoi;
  final String? journeyTitle;
  final VoidCallback? onJourneyCompleted;

  /// A route already worked out (the assistant knows where the visitor stands): the map opens showing it.
  final PreparedRoute? preparedRoute;
  final bool enableStaffTools;
  final VoidCallback? onStaffOperations;
  final VoidCallback? onBack;
  final BuildingMapRemoteDataSource? dataSource;
  final IndoorMapBuilder? mapBuilder;

  /// The POI search of the map; the app's API when null.
  final SearchSource? searchSource;

  final RecommendationSource? recommendationSource;

  final RouteRemoteDataSource? routeDataSource;

  final StartPointRemoteDataSource? startPointDataSource;
  final ScannerBuilder? scannerBuilder;

  /// The route mode to start from; the visitor's saved preference when null.
  final RouteMode? defaultRouteMode;

  /// "Now" for the opening hours (a test fixes it).
  final DateTime Function()? clock;

  @override
  State<Building3DPage> createState() => _Building3DPageState();
}

class _Building3DPageState extends State<Building3DPage> {
  static const _blue = WfDashColors.primary;
  static const _ink = WfDashColors.text;
  static const _muted = WfDashColors.textSecondary;
  static const _bgLight = WfDashColors.background;

  final TextEditingController _searchController = TextEditingController();
  final _directoryFocus = FocusNode();
  StartPoint? _confirmedQrStart;
  late final Building3DController _controller;

  bool _exploreVisible = false;
  bool _displayOptionsOpen = false;
  double? _exploreHeight;
  double _availableHeight = 600;
  double _dragDistance = 0;
  bool _dragStartedCollapsed = true;

  double get _collapsedHeight => (_availableHeight * .55).clamp(0, 460);
  double get _expandedHeight => _availableHeight * .78;
  double get _panelHeight => (_exploreHeight ?? _collapsedHeight).clamp(
    _collapsedHeight,
    _expandedHeight,
  );

  void _toggleExplore() => setState(() {
    _exploreHeight = _panelHeight > _collapsedHeight + 1
        ? _collapsedHeight
        : _expandedHeight;
  });

  void _showBuildingOverview() {
    FocusManager.instance.primaryFocus?.unfocus();
    // Use the existing published multi-floor model, never a fabricated exterior.
    _controller.closePoi();
    _controller.setView2D(false);
    _controller.showWholeBuilding();
    _controller.resetCamera();
    setState(() {
      _exploreVisible = true;
      _exploreHeight = null;
    });
  }

  void _startExploreDrag(DragStartDetails details) {
    _dragDistance = 0;
    _dragStartedCollapsed = _panelHeight <= _collapsedHeight + 1;
  }

  void _updateExploreDrag(DragUpdateDetails details) {
    _dragDistance += details.delta.dy;
    setState(() {
      _exploreHeight = (_panelHeight - details.delta.dy).clamp(
        _collapsedHeight,
        _expandedHeight,
      );
    });
  }

  void _endExploreDrag(DragEndDetails details) {
    setState(() {
      if (_dragStartedCollapsed && _dragDistance > 60) {
        _exploreVisible = false;
        _exploreHeight = null;
      } else {
        final velocity = details.primaryVelocity ?? 0;
        final expand =
            velocity < -300 ||
            (velocity <= 300 &&
                _panelHeight > (_collapsedHeight + _expandedHeight) / 2);
        _exploreHeight = expand ? _expandedHeight : _collapsedHeight;
      }
    });
  }

  void _startCollapsedExploreDrag(DragStartDetails details) {
    _dragDistance = 0;
  }

  void _updateCollapsedExploreDrag(DragUpdateDetails details) {
    _dragDistance += details.delta.dy;
  }

  void _endCollapsedExploreDrag(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    if (_dragDistance < -24 || velocity < -300) {
      _openExploreDirectory();
    }
  }

  void _openExploreDirectory() => setState(() {
    _exploreVisible = true;
    _exploreHeight = null;
  });

  /// The way-finding in progress; the panels and the setup page all read it.
  RouteController? _route;
  RoutePhase? _lastPhase;
  int _lastStep = -1;
  int _lastRevision = 0;
  bool _isStaffMode = false;
  late final MapSearchController _mapSearch;

  BuildingModel get building => widget.building;

  @override
  void initState() {
    super.initState();
    _controller = Building3DController(
      buildingId: building.id,
      anchor: GeoAnchor(building.latitude ?? 0, building.longitude ?? 0),
      dataSource:
          widget.dataSource ?? AppDependencies.buildingMapRemoteDataSource,
    );
    _mapSearch = MapSearchController(
      buildingId: building.id,
      source: widget.searchSource ?? AppDependencies.searchSource,
    );
    unawaited(_loadInitialMap());
  }

  Future<void> _loadInitialMap() async {
    await _controller.load();
    final prepared = widget.preparedRoute;
    if (mounted &&
        prepared != null &&
        _controller.status == Building3DStatus.ready) {
      await _startPrepared(prepared);
      return;
    }
    if (!mounted ||
        (widget.initialSpaceId == null && widget.initialPoiId == null) ||
        _controller.status != Building3DStatus.ready) {
      return;
    }
    final spaceId = widget.initialPoiId == null
        ? widget.initialSpaceId
        : _controller.allPois
              .where((space) => space.poiId == widget.initialPoiId)
              .firstOrNull
              ?.spaceId;
    if (spaceId != null) {
      if (widget.openDirectionsToInitialPoi) {
        await _controller.selectSpace(spaceId);
        final space = _controller.selectedSpace;
        if (space != null && space.poiId == widget.initialPoiId) {
          await _controller.openPoi(space);
          if (mounted) await _startDirections();
        }
      } else {
        await _selectSpace(spaceId);
      }
    }
    if (!mounted) return;
    if (spaceId == null || _controller.selectedSpace == null) {
      AppTopNotification.showInfo(
        context,
        'Địa điểm chưa có trên phiên bản bản đồ hiện tại.',
      );
    }
  }

  @override
  void dispose() {
    _route?.removeListener(_onRouteChanged);
    _controller.dispose();
    _mapSearch.dispose();
    _searchController.dispose();
    _directoryFocus.dispose();
    super.dispose();
  }

  Future<void> _selectSpace(String spaceId) async {
    await _controller.selectSpace(spaceId);
    final space = _controller.selectedSpace;
    if (space == null) return;
    if (space.hasKiosk) {
      setState(() => _kioskSpace = space);
      return;
    }
    unawaited(_controller.openPoi(space));
  }

  MapSpace? _kioskSpace;

  bool get _routeActive =>
      _route?.result != null && _route!.phase != RoutePhase.setup;

  Future<void> _onMapTap(String? spaceId) async {
    if (_routeActive) return;
    await _controller.selectSpace(spaceId);
    final space = _controller.selectedSpace;
    if (space != null && space.hasKiosk) {
      if (_controller.detailPoiId != null) _controller.closePoi();
      setState(() => _kioskSpace = space);
      return;
    }
    if (_kioskSpace != null) setState(() => _kioskSpace = null);
    if (space != null && space.hasPoi) {
      unawaited(_controller.openPoi(space));
    } else if (_controller.detailPoiId != null) {
      _controller.closePoi();
    }
  }

  void _attachRoute(RouteController route) {
    _route?.removeListener(_onRouteChanged);
    _route = route..addListener(_onRouteChanged);
    _lastPhase = route.phase;
    _lastStep = route.stepIndex;
    _lastRevision = route.revision;
  }

  Future<void> _startDirections() async {
    final poiId = _controller.detailPoiId;
    if (poiId == null) return;
    final space = _controller.detailSpace;
    final name = _controller.poiDetail?.name ?? space?.title ?? 'Địa điểm';
    final floor = space == null ? null : _controller.floorOf(space);
    final route = _newRoute(
      RouteDestination(poiId: poiId, name: name, floorTitle: floor?.title),
      widget.defaultRouteMode ?? RouteMode.fastest,
    );
    setState(() => _attachRoute(route));
    if (widget.defaultRouteMode == null) unawaited(_applyPreferredMode(route));
    await _openSetup(route);
  }

  Future<void> _startKioskDirections() async {
    final space = _kioskSpace;
    if (space == null || !space.hasKiosk) return;
    final floor = _controller.floorOf(space);
    final route = _newRoute(
      RouteDestination(
        name: space.kioskName!,
        floorTitle: floor?.title,
        to: KioskEndpoint(space.kioskId!),
      ),
      widget.defaultRouteMode ?? RouteMode.fastest,
    );
    setState(() {
      _kioskSpace = null;
      _attachRoute(route);
    });
    if (widget.defaultRouteMode == null) unawaited(_applyPreferredMode(route));
    await _openSetup(route);
  }

  Widget? _buildKioskSheet() {
    final space = _kioskSpace;
    if (_controller.status != Building3DStatus.ready ||
        space == null ||
        !space.hasKiosk ||
        _routeActive) {
      return null;
    }
    final floor = _controller.floorOf(space);
    return Positioned.fill(
      child: KioskSheet(
        key: ValueKey(space.kioskId),
        name: space.kioskName!,
        floorTitle: floor?.title ?? '',
        note: _controller.kiosks[space.kioskId]?.note,
        onClose: () {
          setState(() => _kioskSpace = null);
          unawaited(_controller.selectSpace(null, fly: false));
        },
        onDirections: _startKioskDirections,
      ),
    );
  }

  /// Opens on the route the visitor asked for elsewhere: found and drawn at once, without the setup page.
  /// When it cannot be found now, the setup page opens with the start filled in.
  Future<void> _startPrepared(PreparedRoute prepared) async {
    final route = _newRoute(prepared.destination, prepared.mode)
      ..setStart(prepared.start);
    setState(() => _attachRoute(route));
    final found = await route.findRoute();
    if (!mounted || !identical(_route, route)) return;
    final result = route.result;
    if (found && result != null) {
      await _displayRoute(result);
      return;
    }
    if (route.errorMessage != null) {
      AppTopNotification.showInfo(context, route.errorMessage!);
    }
    await _openSetup(route);
  }

  RouteController _newRoute(RouteDestination destination, RouteMode mode) {
    return RouteController(
      buildingId: building.id,
      destination: destination,
      dataSource:
          widget.routeDataSource ?? AppDependencies.routeRemoteDataSource,
      mode: mode,
      // Temporary blocks (a lift closed, a shop shut) change the route while it is shown: ask now and then.
      blocksVersion: widget.routeDataSource == null
          ? AppDependencies.blocksVersion
          : null,
      // the visitor's way-findings are logged (a page given a route source is a test: nothing is sent)
      navigationLog: widget.routeDataSource == null
          ? AppDependencies.navigationLogSource
          : null,
      recommendationAttribution: widget.routeDataSource == null
          ? AppDependencies.recommendationAttribution
          : null,
    );
  }

  /// The saved preference sets the starting mode; the visitor can still change it.
  Future<void> _applyPreferredMode(RouteController route) async {
    try {
      final result = await AppDependencies.getUserPreferences();
      if (result is Success<UserPreferences> &&
          identical(_route, route) &&
          route.result == null &&
          route.mode == RouteMode.fastest) {
        route.setMode(RouteMode.fromPreference(result.data.routeMode));
      }
    } on Object {
      // Offline or no preference: the visitor picks a mode anyway.
    }
  }

  Future<void> _openSetup(RouteController route) async {
    if (_confirmedQrStart != null && route.start == null) {
      route.setStart(_confirmedQrStart!);
    }
    final found = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RouteSetupPage(
          controller: route,
          journeyTitle: widget.journeyTitle,
          sources: [
            PoiStartSource(
              pois: _controller.allPois,
              floors: _controller.floors,
              excludePoiId: route.destination.poiId,
            ),
            QrStartSource(
              buildingId: building.id,
              dataSource:
                  widget.startPointDataSource ??
                  AppDependencies.startPointRemoteDataSource,
              scannerBuilder: widget.scannerBuilder,
            ),
          ],
        ),
      ),
    );
    if (!mounted || !identical(_route, route)) return;
    final result = route.result;
    if (found == true && result != null) {
      await _controller.showRoute(result);
      if (!_controller.view2D) _controller.showWholeBuilding();
    } else if (result == null) {
      _endRoute();
    }
  }

  void _onRouteChanged() {
    final route = _route;
    if (route == null || !mounted) return;
    final changed = route.phase != _lastPhase || route.stepIndex != _lastStep;
    final remade = route.revision != _lastRevision;
    _lastPhase = route.phase;
    _lastStep = route.stepIndex;
    _lastRevision = route.revision;
    setState(() {});
    final message = route.takeChangeMessage();
    if (message != null) AppTopNotification.showInfo(context, message);
    final result = route.result;
    if (result != null && remade && route.phase != RoutePhase.setup) {
      // The route was made again on its own (a block started or ended): draw the new one.
      unawaited(_displayRoute(result));
    }
    if (!changed || result == null) return;
    if (!_controller.view2D && route.phase == RoutePhase.overview) {
      _controller.showWholeBuilding();
      return;
    }
    switch (route.phase) {
      case RoutePhase.guidance:
        final step = route.currentStep;
        if (result.legIndexOfStep(route.stepIndex) != null) {
          _controller.focusStep(route.stepIndex);
        } else if (step?.floorId != null) {
          _controller.showRouteFloor(step!.floorId!);
        }
      case RoutePhase.overview:
        if (result.floorIds.isNotEmpty) {
          _controller.showRouteFloor(result.floorIds.first);
        }
      case RoutePhase.arrived:
        if (result.floorIds.isNotEmpty) {
          _controller.showRouteFloor(result.floorIds.last);
        }
      case RoutePhase.setup:
        break;
    }
  }

  void _endRoute() {
    _route?.removeListener(_onRouteChanged);
    _controller.clearRoute();
    _controller.setView2D(false);
    setState(() => _route = null);
  }

  bool _confirmingRouteStop = false;

  Future<void> _requestEndRoute() async {
    if (_confirmingRouteStop) return;
    if (_route?.phase != RoutePhase.guidance) {
      _endRoute();
      return;
    }
    _confirmingRouteStop = true;
    try {
      if (await confirmStopDirections(context) && mounted) _endRoute();
    } finally {
      _confirmingRouteStop = false;
    }
  }

  void _handleMapBack() {
    if (_route != null) {
      _requestEndRoute();
    } else if (_controller.detailPoiId != null) {
      _controller.closePoi();
    } else if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.maybePop(context);
    }
  }

  Future<void> _displayRoute(RouteResult result) async {
    await _controller.showRoute(result);
    if (mounted && !_controller.view2D) {
      if (_route?.phase == RoutePhase.guidance) {
        await _controller.focusStep(_route!.stepIndex);
      } else {
        _controller.showWholeBuilding();
      }
    }
  }

  Future<void> _setRouteView(bool flat) async {
    final result = _route?.result;
    if (result == null) {
      _controller.setView2D(flat);
      if (flat) {
        final floor =
            _controller.selectedFloorId ??
            _controller.floors.firstOrNull?.floorId;
        if (floor != null) await _controller.selectFloor(floor);
      } else {
        _controller.showWholeBuilding();
      }
      return;
    }
    _controller.setView2D(flat);
    if (_route?.phase == RoutePhase.guidance) {
      await _controller.focusStep(_route!.stepIndex);
      return;
    }
    if (flat) {
      final floor = _route?.currentStep?.floorId ?? result.floorIds.firstOrNull;
      if (floor != null) await _controller.showRouteFloor(floor);
    } else {
      _controller.showWholeBuilding();
      _controller.resetCamera();
    }
  }

  Future<void> _openMapsLink(String url) async {
    final uri = Uri.tryParse(url);
    try {
      if (uri != null &&
          await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return;
      }
    } on Object {
      // No app can open it.
    }
    if (mounted) {
      AppTopNotification.showError(
        context,
        'Không mở được liên kết. Vui lòng thử lại.',
      );
    }
  }

  Future<void> _scanMapStart() async {
    final start = await QrStartSource(
      buildingId: building.id,
      dataSource:
          widget.startPointDataSource ??
          AppDependencies.startPointRemoteDataSource,
      scannerBuilder: widget.scannerBuilder,
    ).pick(context);
    if (!mounted || start == null) return;
    setState(() => _confirmedQrStart = start);
    if (start.endpoint case PointEndpoint(:final floorId)) {
      await _controller.selectFloor(floorId);
    }
    if (mounted) {
      AppTopNotification.showInfo(context, 'Điểm bắt đầu: ${start.title}');
    }
  }

  void _showQrPreview() => showDialog<void>(
    context: context,
    builder: (dialog) => MapExperienceTheme(
      child: AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Column(
          children: [
            Icon(Icons.qr_code_scanner_rounded, size: 32, color: _blue),
            SizedBox(height: 16),
            Text('Định vị bằng QR', textAlign: TextAlign.center),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Quét mã QR tại trung tâm để xác định điểm bắt đầu.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            Text(
              _confirmedQrStart?.title ?? 'Chưa chọn điểm bắt đầu',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _muted, fontSize: 14),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.pop(dialog);
                _scanMapStart();
              },
              child: const Text('Quét mã QR'),
            ),
          ),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Để sau'),
            ),
          ),
        ],
      ),
    ),
  );

  void _showHelp(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: const Color(0xFFF4F9FF),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const IndoorMapHelp(),
  );

  void _focusDirectory() {
    setState(() {
      _exploreVisible = true;
      _exploreHeight = _expandedHeight;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _directoryFocus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Read before Scaffold/SafeArea remove the system top inset from descendants.
    final headerInset =
        MediaQuery.paddingOf(context).top + _headerHeight(context);
    return ListenableBuilder(
      listenable: Listenable.merge([_controller, _mapSearch]),
      builder: (context, _) => PopScope(
        // Back first leaves the route, then the POI, then the page.
        canPop:
            !TickerMode.of(context) ||
            (widget.onBack == null &&
                _route == null &&
                _controller.detailPoiId == null),
        onPopInvokedWithResult: (didPop, _) {
          if (didPop || !TickerMode.of(context)) return;
          _handleMapBack();
        },
        child: MapExperienceTheme(
          child: Scaffold(
            backgroundColor: _bgLight,
            extendBodyBehindAppBar: true,
            appBar: _routeActive ? null : _buildAppBar(context),
            body: SafeArea(
              top: _routeActive && _route?.phase != RoutePhase.guidance,
              child: Stack(
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      _availableHeight = constraints.maxHeight;
                      return Column(
                        children: [
                          if (_route?.phase == RoutePhase.overview &&
                              _route?.result != null)
                            RouteTripSummary(
                              controller: _route!,
                              onChange: () => _openSetup(_route!),
                              onClose: _requestEndRoute,
                            ),
                          Expanded(
                            child: _buildCanvas(
                              context,
                              headerInset: headerInset,
                            ),
                          ),
                          _buildBottom(),
                        ],
                      );
                    },
                  ),
                  ?_buildPoiSheet(headerInset),
                  ?_buildKioskSheet(),
                  if (_displayOptionsOpen &&
                      !_routeActive &&
                      !_isStaffMode &&
                      _controller.status == Building3DStatus.ready)
                    _buildDisplayPopover(top: headerInset + 78),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String get _floorLabel => _controller.selectedFloor == null
      ? 'Tổng quát 3D'
      : 'Tầng ${_controller.selectedFloor!.shortLabel}';

  double _headerHeight(BuildContext context) =>
      !_isStaffMode && _route == null ? 60 : MapFlowAppBar.heightFor(context);

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    if (!_isStaffMode &&
        !widget.enableStaffTools &&
        widget.onStaffOperations == null &&
        _route == null) {
      return IndoorMapHeader(
        buildingName: building.name,
        backLabel: _controller.detailPoiId == null
            ? 'Quay lại tòa nhà'
            : 'Đóng thông tin địa điểm',
        height: _headerHeight(context),
        onBack: _handleMapBack,
        onSearch: _focusDirectory,
        onQr: _showQrPreview,
        onHelp: () => _showHelp(context),
        onOverview: _showBuildingOverview,
      );
    }
    return MapFlowAppBar(
      backgroundColor: Colors.transparent,
      height: MapFlowAppBar.heightFor(context),
      title: _route?.phase == RoutePhase.guidance
          ? 'Chỉ đường trong nhà'
          : _route?.phase == RoutePhase.overview
          ? 'Lộ trình trong nhà'
          : _route?.phase == RoutePhase.arrived
          ? 'Đã đến nơi'
          : building.name.isEmpty
          ? 'Khám phá tòa nhà'
          : building.name,
      subtitle: _isStaffMode
          ? 'Bản đồ Staff'
          : _route != null
          ? '${_route!.destination.name} · $_floorLabel'
          : 'Trong nhà · $_floorLabel',
      backLabel: _route != null
          ? 'Quay lại địa điểm'
          : _controller.detailPoiId != null
          ? 'Đóng thông tin địa điểm'
          : 'Quay lại tòa nhà',
      onBack: _handleMapBack,
      actions: [
        IconButton(
          tooltip: 'Quét QR điểm xuất phát',
          icon: const Icon(Icons.qr_code_scanner_rounded),
          onPressed: _showQrPreview,
        ),
        if (widget.onStaffOperations != null)
          IconButton(
            tooltip: 'Công cụ vận hành',
            onPressed: widget.onStaffOperations,
            icon: const Icon(Icons.handyman_outlined, color: _blue),
          ),
        if (widget.enableStaffTools)
          IconButton(
            tooltip: _isStaffMode
                ? 'Chế độ Nhân viên (Active)'
                : 'Chế độ Khách tham quan',
            onPressed: () {
              setState(() => _isStaffMode = !_isStaffMode);
              AppTopNotification.showSuccess(
                context,
                _isStaffMode
                    ? 'Đã bật Chế độ Nhân viên Tòa nhà (Staff Mode)'
                    : 'Đã chuyển về Chế độ Khách tham quan',
              );
            },
            icon: Icon(
              _isStaffMode
                  ? Icons.admin_panel_settings_rounded
                  : Icons.person_outline_rounded,
              color: _isStaffMode ? _blue : _muted,
            ),
          ),
        PopupMenuButton<String>(
          tooltip: 'Tùy chọn bản đồ',
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (value) {
            if (value == 'help') _showHelp(context);
            if (value == 'overview') _showBuildingOverview();
          },
          itemBuilder: (_) => [
            const PopupMenuItem(value: 'help', child: Text('Hướng dẫn xem 3D')),
            if (!_routeActive)
              const PopupMenuItem(
                value: 'overview',
                child: Text('Tổng quát 3D'),
              ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildCanvas(BuildContext context, {required double headerInset}) {
    switch (_controller.status) {
      case Building3DStatus.loading:
        return const MapLoadState(
          icon: null,
          title: 'Đang tải bản đồ 3D',
          message: 'Đang tải mặt bằng tòa nhà…',
        );
      case Building3DStatus.unavailable:
        return const MapLoadState(
          icon: Icons.view_in_ar_rounded,
          title: 'Tòa nhà chưa có bản đồ 3D',
          message: 'Bản đồ trong nhà sẽ xuất hiện khi chủ tòa nhà công bố.',
        );
      case Building3DStatus.error:
        return MapLoadState(
          icon: Icons.cloud_off_rounded,
          title: 'Chưa thể tải bản đồ',
          message: _controller.errorMessage ?? 'Kiểm tra kết nối rồi thử lại.',
          onRetry: _controller.load,
        );
      case Building3DStatus.ready:
        return LayoutBuilder(
          builder: (context, canvas) => Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                bottom: _controller.detailPoiId != null && !_routeActive
                    ? (canvas.maxHeight * .25).clamp(100.0, 220.0)
                    : 0,
                child:
                    widget.mapBuilder?.call(context, _controller, _onMapTap) ??
                    OwnerThreeMapView(
                      controller: _controller,
                      onSpaceTap: _onMapTap,
                    ),
              ),
              Column(
                children: [
                  if (!_routeActive) SizedBox(height: headerInset),
                  if (_route?.phase == RoutePhase.guidance)
                    SafeArea(
                      bottom: false,
                      child: RouteInstructionBanner(
                        controller: _route!,
                        onBack: _handleMapBack,
                        journeyTitle: widget.journeyTitle,
                      ),
                    ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, controls) {
                        final compactVisitor = !_routeActive && !_isStaffMode;
                        if (compactVisitor) {
                          return Stack(
                            children: [
                              _buildCompactDisplayControl(),
                              _buildCompactRecenterControl(),
                            ],
                          );
                        }
                        return Stack(
                          children: [
                            _buildFloorBar(
                              maxHeight: (controls.maxHeight - 170).clamp(
                                48,
                                300,
                              ),
                            ),
                            _buildViewControls(),
                            _buildRouteViewSwitch(
                              vertical:
                                  controls.maxHeight >= 350 && !_routeActive,
                              top:
                                  (((_controller.floors.length +
                                                  (_controller.view2D
                                                      ? 0
                                                      : 1)) *
                                              44 +
                                          4)
                                      .toDouble()
                                      .clamp(
                                        48,
                                        (controls.maxHeight - 170).clamp(
                                          48,
                                          300,
                                        ),
                                      )) +
                                  22,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
    }
  }

  String get _compactDisplayLabel {
    final mode = _controller.view2D ? '2D' : '3D';
    final floor = _controller.selectedFloor?.shortLabel ?? 'Tất cả';
    return '$mode · $floor';
  }

  Widget _buildCompactDisplayControl() => Positioned(
    top: 12,
    right: 16,
    child: LiquidGlassSurface(
      key: const ValueKey('map-display-control'),
      borderRadius: BorderRadius.circular(24),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _showDisplayOptions,
          borderRadius: BorderRadius.circular(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.layers_outlined, color: _blue, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    _compactDisplayLabel,
                    style: const MapText.button(color: _ink),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: _blue,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _buildCompactRecenterControl() => Positioned(
    right: 16,
    bottom: 16,
    child: Material(
      color: const Color(0xF7FFFFFF),
      elevation: 2,
      shadowColor: const Color(0x1F142540),
      shape: const CircleBorder(),
      child: IconButton(
        key: const ValueKey('map-recenter-control'),
        tooltip: 'Vừa màn hình',
        onPressed: _controller.resetCamera,
        constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
        icon: const Icon(
          Icons.center_focus_strong_rounded,
          color: _blue,
          size: 22,
        ),
      ),
    ),
  );

  void _showDisplayOptions() {
    if (MediaQuery.sizeOf(context).height < 450 ||
        MediaQuery.textScalerOf(context).scale(14) > 22) {
      _showDisplayOptionsSheet();
      return;
    }
    setState(() => _displayOptionsOpen = !_displayOptionsOpen);
  }

  Widget _buildDisplayPopover({required double top}) => Positioned(
    top: top,
    right: 16,
    child: LiquidGlassSurface(
      borderRadius: BorderRadius.circular(22),
      blurSigma: 22,
      child: SizedBox(
        width: 116,
        child: Padding(
          padding: const EdgeInsets.all(9),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Chế độ',
                      style: TextStyle(
                        fontSize: 12,
                        color: _muted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: _showDisplayOptions,
                    child: const Tooltip(
                      message: 'Đóng',
                      child: Icon(
                        Icons.keyboard_arrow_up_rounded,
                        size: 18,
                        color: _blue,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              _displayOption(
                '2D',
                _controller.view2D,
                () => _setRouteView(true),
                key: const ValueKey('display-sheet-2d'),
              ),
              const SizedBox(height: 5),
              _displayOption(
                '3D',
                !_controller.view2D,
                () => _setRouteView(false),
                key: const ValueKey('display-sheet-3d'),
              ),
              const Divider(height: 22),
              const Text(
                'Tầng',
                style: TextStyle(
                  fontSize: 12,
                  color: _muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 7),
              _displayOption('Tất cả', _controller.selectedFloorId == null, () {
                _controller.setView2D(false);
                _controller.showWholeBuilding();
              }),
              for (final floor in _controller.floors) ...[
                const SizedBox(height: 5),
                _displayOption(
                  floor.shortLabel,
                  _controller.selectedFloorId == floor.floorId,
                  () => _controller.selectFloor(floor.floorId),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );

  Widget _displayOption(
    String label,
    bool selected,
    VoidCallback onTap, {
    Key? key,
  }) => Semantics(
    key: key,
    button: true,
    selected: selected,
    child: Material(
      color: selected ? _blue : Colors.white.withValues(alpha: .48),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: 38,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: selected ? Colors.white : _ink,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Future<void> _showDisplayOptionsSheet() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetContext) => ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Hiển thị bản đồ',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('Chế độ', style: MapText.button(color: _muted)),
            const SizedBox(height: 8),
            _MapSegmentedSelector(
              entries: const [('2D', true), ('3D', false)],
              selected: _controller.view2D,
              onSelected: (flat) => _setRouteView(flat),
            ),
            const SizedBox(height: 24),
            const Text('Tầng', style: MapText.button(color: _muted)),
            const SizedBox(height: 8),
            _FloorSelector(
              floors: _controller.floors,
              selectedFloorId: _controller.selectedFloorId,
              allowAll: !_controller.view2D,
              onAll: () {
                _controller.setView2D(false);
                _controller.showWholeBuilding();
              },
              onFloor: _controller.selectFloor,
            ),
            const SizedBox(height: 12),
            Text(
              _controller.selectedFloor == null
                  ? 'Hiển thị toàn bộ các tầng của tòa nhà.'
                  : 'Đang hiển thị tầng ${_controller.selectedFloor!.shortLabel}.',
              style: const MapText.caption(color: _muted),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _buildRouteViewSwitch({bool vertical = false, double top = 10}) =>
      Positioned(
        top: vertical ? top : 10,
        left: vertical ? null : 16,
        right: vertical ? 16 : null,
        child: DecoratedBox(
          key: const ValueKey('map-mode-controls'),
          decoration: MapGeometry.surface(radius: 16, floating: true),
          child: Material(
            color: Colors.white,
            borderRadius: MapGeometry.control,
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: Flex(
                direction: vertical ? Axis.vertical : Axis.horizontal,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final flat in [true, false])
                    Semantics(
                      selected: _controller.view2D == flat,
                      child: TextButton.icon(
                        key: ValueKey(flat ? 'route-view-2d' : 'route-view-3d'),
                        onPressed: () => _setRouteView(flat),
                        style: TextButton.styleFrom(
                          backgroundColor: _controller.view2D == flat
                              ? _blue
                              : Colors.white,
                          foregroundColor: _controller.view2D == flat
                              ? Colors.white
                              : _muted,
                          minimumSize: const Size(64, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: MapGeometry.control,
                          ),
                        ),
                        icon: Icon(
                          flat ? Icons.map_outlined : Icons.view_in_ar_rounded,
                          size: 16,
                        ),
                        label: Text(flat ? '2D' : '3D'),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _buildFloorBar({double maxHeight = 360}) {
    // Top floor first, like a lift panel.
    final entries = <MapFloor?>[
      if (!_controller.view2D) null,
      ..._controller.floors.reversed,
    ];
    return Positioned(
      top: 10,
      right: 16,
      child: Container(
        padding: const EdgeInsets.all(2),
        key: const ValueKey('map-floor-controls'),
        constraints: BoxConstraints(maxHeight: maxHeight),
        decoration: MapGeometry.surface(radius: 16, floating: true),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final floor in entries)
                _FloorButton(
                  label: floor == null ? 'Tất cả' : floor.shortLabel,
                  tooltip: floor == null ? 'Toàn tòa nhà' : floor.title,
                  selected: floor?.floorId == _controller.selectedFloorId,
                  onTap: () => floor == null
                      ? _controller.showWholeBuilding()
                      : _controller.selectFloor(floor.floorId),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildViewControls() {
    return Positioned(
      bottom: 8,
      right: 16,
      child: Material(
        color: Colors.white,
        borderRadius: MapGeometry.control,
        elevation: 1,
        shadowColor: const Color(0x1F142540),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!_routeActive)
              Tooltip(
                message: 'Xem toàn tòa nhà',
                child: TextButton.icon(
                  onPressed: _showBuildingOverview,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    foregroundColor: _blue,
                  ),
                  icon: const Icon(Icons.layers_outlined, size: 20),
                  label: const Text('Tổng quát 3D'),
                ),
              ),
            if (!_routeActive)
              const SizedBox(height: 24, child: VerticalDivider(width: 1)),
            IconButton(
              tooltip: 'Vừa màn hình',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.zero,
              onPressed: _controller.resetCamera,
              icon: const Icon(
                Icons.center_focus_strong_rounded,
                color: _blue,
                size: 18,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _relocating = false;
  Future<void> _relocalizeRoute(RouteController route) async {
    if (_relocating) return;
    _relocating = true;
    try {
      final scan = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        backgroundColor: const Color(0xFFF0F8FF),
        builder: (c) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.qr_code_scanner_rounded,
                  size: 28,
                  color: Color(0xFF007AFF),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Xác định lại vị trí',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Quét mã QR gần bạn để cập nhật điểm bắt đầu.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: const Text('Quét mã QR'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: const Text('Tiếp tục lộ trình'),
                ),
              ],
            ),
          ),
        ),
      );
      if (scan != true || !mounted || !identical(_route, route)) return;
      final start = await QrStartSource(
        buildingId: building.id,
        dataSource:
            widget.startPointDataSource ??
            AppDependencies.startPointRemoteDataSource,
        scannerBuilder: widget.scannerBuilder,
      ).pick(context);
      if (!mounted || start == null || !identical(_route, route)) return;
      _confirmedQrStart = start;
      route.setStart(start);
      final found = await route.findRoute();
      if (!mounted || !identical(_route, route)) return;
      if (!found) await _openSetup(route);
    } finally {
      _relocating = false;
    }
  }

  /// What is under the map: the route, else the list of places.
  Widget _buildBottom() {
    if (_controller.status != Building3DStatus.ready) {
      return const SizedBox.shrink();
    }
    final route = _route;
    final result = route?.result;
    if (route != null && result != null) {
      final titles = {for (final f in _controller.floors) f.floorId: f.title};
      switch (route.phase) {
        case RoutePhase.overview:
          return RouteOverviewPanel(
            route: result,
            floorTitles: titles,
            shownFloorId: _controller.selectedFloorId,
            onFloor: _controller.showRouteFloor,
            onStart: route.begin,
            onChange: () => _openSetup(route),
            onClose: _requestEndRoute,
          );
        case RoutePhase.guidance:
          return RouteGuidancePanel(
            controller: route,
            showInstruction: false,
            onRelocalize: () => _relocalizeRoute(route),
            floorTitle: titles[route.currentStep?.floorId] ?? '',
            onClose: _requestEndRoute,
          );
        case RoutePhase.arrived:
          if (widget.onJourneyCompleted != null &&
              route.destination.poiId == widget.initialPoiId) {
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .5,
              ),
              child: Material(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(18),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          result.endsBeside
                              ? 'Bạn đã đến gần địa điểm tổ chức'
                              : 'Bạn đã đến địa điểm tổ chức',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.journeyTitle ?? '',
                          style: const TextStyle(fontSize: 17),
                        ),
                        const SizedBox(height: 6),
                        Text(route.destination.name),
                        if (result.endsBeside)
                          const Text(
                            'Địa điểm ở bên cạnh điểm kết thúc; bản đồ chưa có lối vào chính xác.',
                          ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: widget.onJourneyCompleted,
                          child: const Text('Hoàn thành hành trình'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }
          return RouteArrivalPanel(
            destination: route.destination.name,
            endsBeside: result.endsBeside,
            onDone: _endRoute,
            onDetails: _controller.poiDetail != null ? _openFullPoi : null,
            onReview: (rating) => _openArrivalReview(route, rating),
            next: route.destination.poiId == null
                ? null
                : RecommendationBlock(
                    key: ValueKey('next:${route.destination.poiId}'),
                    surface: RecommendationSurface.afterArrival,
                    buildingId: building.id,
                    building: building,
                    poiId: route.destination.poiId,
                    limit: 3,
                    source: widget.recommendationSource,
                  ),
          );
        case RoutePhase.setup:
          break;
      }
    }
    if (_controller.detailPoiId != null) return const SizedBox.shrink();
    return _buildExplore();
  }

  Future<void> _openArrivalReview(RouteController route, int rating) async {
    final poiId = route.destination.poiId;
    if (poiId == null) return;
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VisitorReviewComposerPage(
          buildingId: building.id,
          poiId: poiId,
          placeName: route.destination.name,
          initialRating: rating,
        ),
      ),
    );
    if (created == true && mounted) _endRoute();
  }

  /// The open POI as a sheet over the map; null when none or a route is shown.
  Widget? _buildPoiSheet(double headerInset) {
    if (_controller.status != Building3DStatus.ready ||
        _controller.detailPoiId == null ||
        _routeActive) {
      return null;
    }
    final space = _controller.detailSpace;
    final detail = _controller.poiDetail;
    final floor = space == null ? null : _controller.floorOf(space);
    return Positioned.fill(
      top: headerInset + 8,
      child: PoiDetailSheet(
        key: ValueKey(_controller.detailPoiId),
        name: detail?.name ?? space?.title ?? '',
        poiId: _controller.detailPoiId,
        favorites: _isStaffMode ? null : AppDependencies.favorites,
        floorTitle: (detail?.floorTitle.isNotEmpty ?? false)
            ? detail!.floorTitle
            : (floor?.title ?? ''),
        detail: detail,
        loading: _controller.poiDetailStatus == PoiDetailStatus.loading,
        error: _controller.poiDetailError,
        now: (widget.clock ?? DateTime.now)(),
        onClose: _controller.closePoi,
        onDirections: _startDirections,
        onRetry: space == null ? null : () => _controller.openPoi(space),
        onDetails: _isStaffMode ? null : () => _openFullPoi(),
        onOpenMaps: _openMapsLink,
        onReport: () => Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => PoiIncidentReportPage(
              poiId: _controller.detailPoiId!,
              poiName: detail?.name ?? space?.title ?? '',
              buildingId: building.id,
              buildingName: building.name,
              floorName: floor?.title,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openFullPoi() async {
    final id = _controller.detailPoiId;
    if (id == null) return;
    final detail = _controller.poiDetail;
    final space = _controller.detailSpace;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => VisitorPoiDetailPage(
          poi: VisitorPoi(
            id: id,
            name: detail?.name ?? space?.title ?? '',
            buildingId: building.id,
            buildingName: building.name,
            floorId: space?.floorId,
            floorName:
                detail?.floorTitle ??
                (space == null ? null : _controller.floorOf(space)?.title),
            spaceId: space?.spaceId,
            placed: space != null,
            categoryName: detail?.categoryName,
            description: detail?.description ?? '',
            metadata: PoiMetadata(
              images: detail?.images ?? const [],
              rating: detail?.googleRating,
              reviewCount: detail?.googleReviewCount,
            ),
            openingHours: detail?.openingHours ?? const {},
          ),
          building: building,
          onDirections: () async {
            Navigator.of(context).pop();
            await _startDirections();
          },
          directionsLabel: 'Chỉ đường đến đây',
        ),
      ),
    );
  }

  Widget _buildExplore() {
    if (_controller.status != Building3DStatus.ready) {
      return const SizedBox.shrink();
    }
    if (!_exploreVisible) {
      return Semantics(
        key: const ValueKey('indoor-directory-open'),
        label: 'Danh sách ${_controller.pois.length} địa điểm',
        hint: 'Vuốt lên để mở',
        onIncrease: _openExploreDirectory,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onVerticalDragStart: _startCollapsedExploreDrag,
          onVerticalDragUpdate: _updateCollapsedExploreDrag,
          onVerticalDragEnd: _endCollapsedExploreDrag,
          child: Material(
            color: Colors.white,
            elevation: 8,
            shadowColor: const Color(0x1F142540),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(20, 10, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: WfDashColors.cardBorder,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          building.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const MapText.cardTitle(color: _ink),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.list_rounded,
                              color: _blue,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${_controller.pois.length} địa điểm',
                              style: const MapText.button(color: _blue),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    // from two characters the server search (every floor); below that the
    // POIs of the floor shown
    final searching = _mapSearch.active;
    final found = <String, SearchItem>{};
    final pois = searching
        ? [
            for (final item in _mapSearch.pois)
              if (_controller.spaceById(item.spaceId) case final space?)
                if (found.putIfAbsent(space.spaceId, () => item) == item) space,
          ]
        : _controller.pois;
    // Keep the map's published floor order and the existing order within a floor.
    // Searching remains across floors, but results are grouped for orientation.
    final groups = <String, List<MapSpace>>{};
    for (final floor in _controller.floors) {
      final items = pois.where((poi) => poi.floorId == floor.floorId).toList();
      if (items.isNotEmpty) groups[floor.floorId] = items;
    }
    for (final poi in pois) {
      if (!_controller.floors.any((floor) => floor.floorId == poi.floorId)) {
        groups.putIfAbsent(poi.floorId, () => []).add(poi);
      }
    }
    final directoryRows = <({String? title, MapSpace? space})>[];
    for (final group in groups.entries) {
      final floor = _controller.floorOf(group.value.first);
      directoryRows.add((
        title: floor == null
            ? 'Chưa rõ tầng'
            : indoorFloorLabel('Tầng ${floor.shortLabel}'),
        space: null,
      ));
      for (final space in group.value) {
        directoryRows.add((title: null, space: space));
      }
    }
    return GestureDetector(
      key: const ValueKey('building-3d-explore-sheet'),
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: _startExploreDrag,
      onVerticalDragUpdate: _updateExploreDrag,
      onVerticalDragEnd: _endExploreDrag,
      child: Container(
        width: double.infinity,
        height: _panelHeight,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: MapGeometry.sheet,
          boxShadow: DashVisitorVisuals.floatingShadow,
        ),
        child: Column(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: (_panelHeight - 104).clamp(0, _panelHeight),
              ),
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragStart: _startExploreDrag,
                      onVerticalDragUpdate: _updateExploreDrag,
                      onVerticalDragEnd: _endExploreDrag,
                      child: Center(
                        child: Container(
                          width: 32,
                          height: 4,
                          decoration: BoxDecoration(
                            color: WfDashColors.cardBorder,
                            borderRadius: MapGeometry.control,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragStart: _startExploreDrag,
                      onVerticalDragUpdate: _updateExploreDrag,
                      onVerticalDragEnd: _endExploreDrag,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              searching
                                  ? 'Kết quả tìm kiếm'
                                  : _controller.selectedFloor == null
                                  ? 'Địa điểm'
                                  : 'Địa điểm tầng ${_controller.selectedFloor!.shortLabel}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const MapText.cardTitle(color: _ink),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${pois.length} địa điểm',
                            style: const MapText.caption(color: _muted),
                          ),
                          if (_isStaffMode) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: WfDashSemantic.warningBackground,
                                borderRadius: MapGeometry.control,
                                border: Border.all(
                                  color: WfDashColors.series[3],
                                ),
                              ),
                              child: const Text(
                                'Staff',
                                style: MapText.caption(
                                  color: WfDashSemantic.warningText,
                                ),
                              ),
                            ),
                          ],
                          IconButton(
                            tooltip: _panelHeight > _collapsedHeight + 1
                                ? 'Thu gọn danh sách'
                                : 'Mở rộng danh sách',
                            onPressed: _toggleExplore,
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              _panelHeight > _collapsedHeight + 1
                                  ? Icons.keyboard_arrow_down
                                  : Icons.keyboard_arrow_up,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_panelHeight > _collapsedHeight + 1) ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: const Text('Tất cả tầng'),
                                selected: _controller.selectedFloorId == null,
                                onSelected: (_) =>
                                    _controller.selectFloor(null),
                              ),
                            ),
                            for (final floor in _controller.floors)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text('Tầng ${floor.shortLabel}'),
                                  selected:
                                      floor.floorId ==
                                      _controller.selectedFloorId,
                                  onSelected: (_) =>
                                      _controller.selectFloor(floor.floorId),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 8),
                    TextField(
                      controller: _searchController,
                      focusNode: _directoryFocus,
                      textInputAction: TextInputAction.search,
                      onChanged: (value) {
                        _controller.setQuery(value);
                        _mapSearch.changed(value);
                      },
                      onSubmitted: (_) => _mapSearch.submit(),
                      decoration: InputDecoration(
                        hintText: 'Tìm cửa hàng, tiện ích',
                        hintStyle: const MapText.caption(
                          color: WfDashColors.textSecondary,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: _blue,
                          size: 19,
                        ),
                        suffixIcon: _controller.query.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 16),
                                onPressed: () {
                                  _searchController.clear();
                                  _controller.setQuery('');
                                  _mapSearch.changed('');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: const Color(0xFFF5F7FB),
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        disabledBorder: OutlineInputBorder(
                          borderRadius: MapGeometry.control,
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: MapGeometry.control,
                          borderSide: const BorderSide(
                            color: WfDashColors.cardBorder,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: MapGeometry.control,
                          borderSide: const BorderSide(
                            color: _blue,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: pois.isEmpty
                  ? Center(
                      child: Text(
                        searching && _mapSearch.loading
                            ? 'Đang tìm…'
                            : searching && _mapSearch.error != null
                            ? _mapSearch.error!
                            : _controller.query.isEmpty
                            ? 'Tầng này chưa có địa điểm nào.'
                            : 'Không tìm thấy địa điểm phù hợp.',
                        style: const MapText.caption(color: _muted),
                      ),
                    )
                  : LayoutBuilder(
                      builder: (context, constraints) {
                        final expanded = _panelHeight > _collapsedHeight + 1;
                        final rowHeight =
                            80 *
                            (MediaQuery.textScalerOf(context).scale(14) / 14)
                                .clamp(1, 3);
                        final headingHeight =
                            40 *
                            (MediaQuery.textScalerOf(context).scale(14) / 14)
                                .clamp(1, 3);
                        var listHeight = constraints.maxHeight;
                        if (!expanded) {
                          var used = 0.0;
                          for (final row in directoryRows) {
                            final height = row.space == null
                                ? headingHeight
                                : rowHeight;
                            if (used + height > constraints.maxHeight) break;
                            used += height;
                          }
                          // Very small viewports must still allow scrolling.
                          if (used > 0) listHeight = used;
                        }
                        return Align(
                          alignment: Alignment.topCenter,
                          child: SizedBox(
                            height: listHeight.toDouble(),
                            child: ListView.builder(
                              padding: EdgeInsets.zero,
                              itemCount: directoryRows.length,
                              itemBuilder: (context, index) {
                                final row = directoryRows[index];
                                final space = row.space;
                                if (space == null) {
                                  return SizedBox(
                                    key: ValueKey(
                                      'indoor-floor-section:${row.title}',
                                    ),
                                    height: headingHeight.toDouble(),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.layers_outlined,
                                            size: 18,
                                            color: _blue,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              row.title!,
                                              style: const MapText.button(
                                                color: _ink,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                }
                                return Column(
                                  children: [
                                    _PoiTile(
                                      space: space,
                                      floor: _controller.floorOf(space),
                                      selected:
                                          space.spaceId ==
                                          _controller.selectedSpaceId,
                                      onTap: () {
                                        final item = found[space.spaceId];
                                        if (item != null) {
                                          _mapSearch.picked(item);
                                        }
                                        _selectSpace(space.spaceId);
                                      },
                                    ),
                                    const Divider(
                                      height: 1,
                                      indent: 60,
                                      color: WfDashColors.cardBorder,
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        );
                      },
                    ),
            ),
            if (pois.isNotEmpty)
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  key: const ValueKey('indoor-explore-all'),
                  onPressed: _toggleExplore,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _blue,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    side: const BorderSide(color: _blue),
                    shape: const RoundedRectangleBorder(
                      borderRadius: MapGeometry.control,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _panelHeight > _collapsedHeight + 1
                              ? 'Thu gọn danh sách'
                              : 'Xem tất cả ${pois.length} địa điểm',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Icon(
                        _panelHeight > _collapsedHeight + 1
                            ? Icons.keyboard_arrow_down
                            : Icons.chevron_right,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _MapSegmentedSelector extends StatelessWidget {
  const _MapSegmentedSelector({
    required this.entries,
    required this.selected,
    required this.onSelected,
  });

  final List<(String, bool)> entries;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(3),
    decoration: BoxDecoration(
      color: WfDashColors.background,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        for (final entry in entries)
          Expanded(
            child: Semantics(
              selected: selected == entry.$2,
              button: true,
              child: InkWell(
                key: ValueKey(
                  entry.$2 ? 'display-sheet-2d' : 'display-sheet-3d',
                ),
                onTap: () => onSelected(entry.$2),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  constraints: const BoxConstraints(minHeight: 48),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected == entry.$2 ? WfDashColors.primary : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    entry.$1,
                    style: MapText.button(
                      color: selected == entry.$2
                          ? Colors.white
                          : WfDashColors.text,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _FloorSelector extends StatelessWidget {
  const _FloorSelector({
    required this.floors,
    required this.selectedFloorId,
    required this.allowAll,
    required this.onAll,
    required this.onFloor,
  });

  final List<MapFloor> floors;
  final String? selectedFloorId;
  final bool allowAll;
  final VoidCallback onAll;
  final ValueChanged<String?> onFloor;

  @override
  Widget build(BuildContext context) {
    final items = <({String label, String? id})>[
      (label: 'Tất cả', id: null),
      for (final floor in floors) (label: floor.shortLabel, id: floor.floorId),
    ];
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: WfDashColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              flex: item.id == null ? 2 : 1,
              child: Semantics(
                selected: item.id == selectedFloorId,
                button: true,
                child: InkWell(
                  onTap: item.id == null
                      ? (allowAll ? onAll : null)
                      : () => onFloor(item.id),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    constraints: const BoxConstraints(minHeight: 48),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: item.id == selectedFloorId
                          ? WfDashColors.primary
                          : null,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      item.label,
                      maxLines: 1,
                      style: MapText.button(
                        color: item.id == selectedFloorId
                            ? Colors.white
                            : item.id == null && !allowAll
                            ? WfDashColors.textSecondary.withValues(alpha: .45)
                            : WfDashColors.text,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FloorButton extends StatelessWidget {
  const _FloorButton({
    required this.label,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        selected: selected,
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.symmetric(vertical: 1),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: selected ? WfDashColors.primary : Colors.transparent,
              borderRadius: MapGeometry.control,
            ),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: MapText.caption(
                  color: selected ? Colors.white : WfDashColors.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PoiTile extends StatelessWidget {
  const _PoiTile({
    required this.space,
    required this.floor,
    required this.selected,
    required this.onTap,
  });

  final MapSpace space;
  final MapFloor? floor;
  final bool selected;
  final VoidCallback onTap;

  static const _blue = WfDashColors.primary;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: MapGeometry.control,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        height:
            80 * (MediaQuery.textScalerOf(context).scale(14) / 14).clamp(1, 3) -
            1,
        decoration: BoxDecoration(
          color: selected ? WfDashColors.tint50 : Colors.white,
          borderRadius: MapGeometry.control,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: WfDashColors.tint50,
                borderRadius: MapGeometry.control,
              ),
              child: const Icon(
                Icons.storefront_outlined,
                color: _blue,
                size: 25,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    space.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const MapText.button(color: WfDashColors.text),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    [
                      ?indoorCategoryLabel(space.category),
                      if (floor != null)
                        indoorFloorLabel('Tầng ${floor!.shortLabel}'),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const MapText.caption(
                      color: WfDashColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Tooltip(
              message: 'Định vị ${space.title} trên bản đồ',
              child: Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  color: WfDashColors.tint50,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.location_on_outlined,
                  color: _blue,
                  size: 21,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ContainerBadge extends StatelessWidget {
  const ContainerBadge({super.key, required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: WfDashColors.tint50,
        borderRadius: MapGeometry.control,
      ),
      child: Icon(icon, color: WfDashColors.primary, size: 20),
    );
  }
}
