import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/search/data/utility_group.dart';
import 'utility_map_page.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/sheet_scroll_content.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/route_calculation_panel.dart';
import 'package:wayflo_mobile/core/widgets/directions_loading_view.dart';
import 'building_poi_list_page.dart';
import '../widgets/indoor_map_ui.dart';
import '../../data/models/poi_metadata.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:wayflo_mobile/core/widgets/app_sheet_handle.dart';
import 'package:wayflo_mobile/core/widgets/approved_entry_background.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/map_load_state.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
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
import 'package:wayflo_mobile/features/navigation/presentation/widgets/amenity_sheet.dart';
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
import 'package:wayflo_mobile/features/incidents/presentation/incident_report_page.dart';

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
    this.prepareInitialPoi = false,
    this.showInitialMapLoading = false,
    this.journeyTitle,
    this.onJourneyCompleted,
    this.preparedRoute,
    this.initialRouteDestination,
    this.onBack,
    this.searchSource,
    this.initialCatalogTab,
    this.recommendationSource,
    this.catalogSource,
    this.startPointDataSource,
    this.scannerBuilder,
    this.openedFrom = ViewSource.home,
    this.initialPoiSource,
  });

  final BuildingModel building;
  final ViewSource openedFrom;
  final ViewSource? initialPoiSource;
  final String? initialSpaceId;
  final String? initialPoiId;
  final bool openDirectionsToInitialPoi;
  final bool prepareInitialPoi;
  final bool showInitialMapLoading;
  final String? journeyTitle;
  final VoidCallback? onJourneyCompleted;

  /// A route already worked out (the assistant knows where the visitor stands): the map opens showing it.
  final PreparedRoute? preparedRoute;

  /// A destination without an asserted current position: opens the start-point picker.
  final RouteDestination? initialRouteDestination;
  final VoidCallback? onBack;
  final BuildingPoiSource? catalogSource;
  final BuildingMapRemoteDataSource? dataSource;
  final IndoorMapBuilder? mapBuilder;

  /// Legacy map search source retained for existing callers.
  final SearchSource? searchSource;
  final int? initialCatalogTab;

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

class _Building3DPageState extends State<Building3DPage>
    with SingleTickerProviderStateMixin {
  final _nativeMapKey = GlobalKey();
  static const _blue = WfDashColors.primary;
  static const _ink = WfDashColors.text;
  static const _muted = WfDashColors.textSecondary;

  final _catalogSearchFocus = FocusNode();
  StartPoint? _confirmedQrStart;
  late final Building3DController _controller;

  late bool _exploreVisible = widget.initialCatalogTab != null;
  bool _displayOptionsOpen = false;
  bool _initialDataReady = false;
  bool _scenePresented = false;
  bool _poiPresented = false;
  Timer? _initialLoadingDeadline;

  void _releaseInitialLoading() {
    if (!mounted || !_showInitialLoading || !_initialDataReady) return;
    final failed = _controller.status != Building3DStatus.ready;
    final mapPresented = _scenePresented || widget.mapBuilder != null;
    final poiReady = _controller.detailPoiId == null || _poiPresented;
    if (failed || (mapPresented && poiReady)) {
      _dismissInitialLoading();
    }
  }

  void _dismissInitialLoading() {
    _initialLoadingDeadline?.cancel();
    if (mounted && _showInitialLoading) {
      setState(() => _showInitialLoading = false);
    }
  }

  late bool _showInitialLoading =
      widget.openDirectionsToInitialPoi ||
      widget.prepareInitialPoi ||
      widget.showInitialMapLoading;
  final _compactDirectoryKey = GlobalKey();
  late final _directoryCoversMap = ValueNotifier(widget.initialCatalogTab == 0);
  final _poiCoversMap = ValueNotifier(false);
  late DraggableScrollableController _poiSheetController =
      _newPoiSheetController();
  String? _poiSheetPoiId;

  DraggableScrollableController _newPoiSheetController() =>
      DraggableScrollableController()..addListener(_updatePoiMapVisibility);

  DraggableScrollableController _poiSheetControllerFor(String poiId) {
    if (_poiSheetPoiId != null && _poiSheetPoiId != poiId) {
      final old = _poiSheetController..removeListener(_updatePoiMapVisibility);
      _poiSheetController = _newPoiSheetController();
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
    _poiSheetPoiId = poiId;
    return _poiSheetController;
  }

  void _updatePoiMapVisibility() {
    if (!_poiSheetController.isAttached) return;
    final coversMap = _poiSheetController.size >= 1;
    if (_poiCoversMap.value == coversMap) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _poiCoversMap.value =
            _poiSheetController.isAttached && _poiSheetController.size >= 1;
      }
    });
  }

  AnimationController? _exploreMotionController;
  AnimationController get _exploreMotion =>
      _exploreMotionController ??= AnimationController.unbounded(
        vsync: this,
        value: widget.initialCatalogTab == 0 ? 1 : 0,
      )..addListener(_updateMapVisibility);
  double _availableHeight = 600;
  double _compactExtent = 0;
  double _dragDistance = 0;
  double? _dragOrigin;

  double get _collapsedHeight => _availableHeight * .5;
  double get _expandedHeight => _availableHeight;
  bool get _directoryOverlay =>
      _exploreVisible &&
      !_routeActive &&
      _controller.detailPoiId == null &&
      _amenity == null &&
      _controller.status == Building3DStatus.ready;
  // Zero leaves a settled sheet at its natural compact or half height.
  double get _panelHeight => _exploreMotion.value == 0
      ? (_exploreVisible ? _collapsedHeight : _compactExtent)
      : (_exploreMotion.value * _availableHeight).clamp(
          _compactExtent,
          _expandedHeight,
        );

  void _updateMapVisibility() {
    _directoryCoversMap.value = _panelHeight >= _expandedHeight - 1;
  }

  void _measureCompactDirectory() {
    _compactExtent = (_compactDirectoryKey.currentContext?.size?.height ?? 0)
        .clamp(0.0, _collapsedHeight);
  }

  void _snapExplore(double height, {bool compact = false}) {
    _exploreMotion
        .animateTo(
          height / _availableHeight,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        )
        .then((_) {
          if (!mounted || !compact) return;
          setState(() => _exploreVisible = false);
          _exploreMotion.value = 0;
        });
  }

  void _toggleExplore() {
    final height = _panelHeight;
    _exploreMotion.value = height / _availableHeight;
    _snapExplore(
      height > (_collapsedHeight + _expandedHeight) / 2
          ? _collapsedHeight
          : _expandedHeight,
    );
  }

  void _showBuildingOverview() {
    FocusManager.instance.primaryFocus?.unfocus();
    // Use the existing published multi-floor model, never a fabricated exterior.
    _controller.closePoi();
    _controller.setView2D(false);
    _controller.showWholeBuilding();
    _controller.resetCamera();
    setState(() {
      _exploreVisible = true;
      _exploreMotion.value = 0;
    });
  }

  void _startExploreDrag(DragStartDetails details) {
    _catalogSearchFocus.unfocus();
    _measureCompactDirectory();
    _exploreMotion.stop();
    _dragDistance = 0;
    _dragOrigin = _panelHeight;
  }

  void _updateExploreDrag(DragUpdateDetails details) {
    final origin = _dragOrigin;
    if (origin == null) return;
    _dragDistance += details.delta.dy;
    final compact = !_exploreVisible;
    _exploreMotion.value =
        (origin - _dragDistance).clamp(
          _compactExtent,
          compact ? _collapsedHeight : _expandedHeight,
        ) /
        _availableHeight;
  }

  void _endExploreDrag(DragEndDetails details) {
    final origin = _dragOrigin;
    if (origin == null) return;
    _dragOrigin = null;
    final velocity = details.primaryVelocity ?? 0;
    final up = velocity < -300 || (velocity <= 300 && _dragDistance < -24);
    if (!_exploreVisible) {
      if (up) {
        _openExploreDirectory(expanded: true);
      } else {
        _snapExplore(_compactExtent, compact: true);
      }
      return;
    }
    final fromFull = origin > (_collapsedHeight + _expandedHeight) / 2;
    final down = velocity > 300 || (velocity >= -300 && _dragDistance >= 24);
    if ((fromFull && down) ||
        (!fromFull && _dragDistance > 60 && velocity >= -300)) {
      _snapExplore(_compactExtent, compact: true);
      return;
    }
    _snapExplore(up || fromFull ? _expandedHeight : _collapsedHeight);
  }

  void _cancelExploreDrag() {
    final origin = _dragOrigin;
    if (origin == null) return;
    _dragOrigin = null;
    if (!_exploreVisible) {
      _snapExplore(_compactExtent, compact: true);
    } else {
      _snapExplore(
        origin > (_collapsedHeight + _expandedHeight) / 2
            ? _expandedHeight
            : _collapsedHeight,
      );
    }
  }

  Widget _exploreDragArea(Widget child) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onVerticalDragStart: _startExploreDrag,
    onVerticalDragUpdate: _updateExploreDrag,
    onVerticalDragEnd: _endExploreDrag,
    onVerticalDragCancel: _cancelExploreDrag,
    child: child,
  );

  void _openExploreDirectory({bool expanded = false}) {
    if (_exploreVisible) return;
    _measureCompactDirectory();
    _exploreMotion.value = _panelHeight / _availableHeight;
    setState(() => _exploreVisible = true);
    _snapExplore(expanded ? _expandedHeight : _collapsedHeight);
  }

  /// The way-finding in progress; the panels and the setup page all read it.
  RouteController? _route;
  RoutePhase? _lastPhase;
  int _lastStep = -1;
  int _lastRevision = 0;

  BuildingModel get building => widget.building;

  @override
  void initState() {
    super.initState();
    _controller = Building3DController(
      buildingId: building.id,
      anchor: GeoAnchor(building.latitude ?? 0, building.longitude ?? 0),
      dataSource:
          widget.dataSource ?? AppDependencies.buildingMapRemoteDataSource,
      loadMapBlocks: widget.dataSource == null
          ? AppDependencies.blockRemoteDataSource.mapBlocks
          : null,
      viewSource: widget.openedFrom,
    );
    if (_showInitialLoading) {
      // Let the map and POI show their own loading or error states if the
      // combined presentation is delayed or the WebView misses a frame.
      _initialLoadingDeadline = Timer(
        const Duration(seconds: 12),
        _dismissInitialLoading,
      );
    }
    unawaited(_loadInitialMap());
  }

  Future<void> _loadInitialMap() async {
    try {
      await _prepareInitialMap();
    } finally {
      if (mounted && _showInitialLoading) {
        _initialDataReady = true;
        _releaseInitialLoading();
      }
    }
  }

  Future<void> _prepareInitialMap() async {
    await _controller.load();
    final prepared = widget.preparedRoute;
    if (mounted &&
        prepared != null &&
        _controller.status == Building3DStatus.ready) {
      await _startPrepared(prepared);
      return;
    }
    final destination = widget.initialRouteDestination;
    if (mounted &&
        destination != null &&
        _controller.status == Building3DStatus.ready) {
      final route = _newRoute(
        destination,
        widget.defaultRouteMode ?? RouteMode.fastest,
      );
      setState(() => _attachRoute(route));
      if (widget.defaultRouteMode == null) {
        unawaited(_applyPreferredMode(route));
      }
      await _openSetup(route);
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
          await _controller.openPoi(
            space,
            source: widget.initialPoiSource ?? widget.openedFrom,
          );
          if (mounted) await _startDirections();
        }
      } else {
        await _selectSpace(
          spaceId,
          source: widget.initialPoiSource ?? widget.openedFrom,
        );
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
    _initialLoadingDeadline?.cancel();
    _exploreMotionController?.dispose();
    _directoryCoversMap.dispose();
    _poiSheetController.dispose();
    _poiCoversMap.dispose();
    _route?.removeListener(_onRouteChanged);
    _controller.dispose();
    _catalogSearchFocus.dispose();
    super.dispose();
  }

  Future<void> _selectSpace(
    String spaceId, {
    ViewSource source = ViewSource.map,
  }) async {
    await _controller.selectSpace(spaceId);
    final space = _controller.selectedSpace;
    if (space == null) return;
    if (space.hasKiosk) {
      setState(() => _kioskSpace = space);
      return;
    }
    if (space.isAmenity) {
      setState(
        () => _amenity = _Amenity.ofSpace(space, _floorTitle(space.floorId)),
      );
      return;
    }
    unawaited(_controller.openPoi(space, source: source));
  }

  Future<bool> _selectCatalogPoi(String poiId, ViewSource source) async {
    final space = _controller.allPois
        .where((space) => space.poiId == poiId)
        .firstOrNull;
    if (space == null) return false;
    FocusScope.of(context).unfocus();
    await _selectSpace(space.spaceId, source: source);
    return true;
  }

  MapSpace? _kioskSpace;

  /// The restroom, baby care room, info desk or lift picked in the search or
  /// tapped on the map: shown in its sheet, with the way there.
  _Amenity? _amenity;

  String _floorTitle(String? floorId) =>
      _controller.floors
          .where((f) => f.floorId == floorId)
          .firstOrNull
          ?.title ??
      '';

  UtilityGroup? _utilityMapGroup;
  String? _utilityPreviousFloor;

  void _openUtilityMap(UtilityGroup group) {
    FocusScope.of(context).unfocus();
    _utilityPreviousFloor = _controller.selectedFloorId;
    setState(() => _utilityMapGroup = group);
  }

  Future<void> _closeUtilityMap([SearchItem? picked]) async {
    setState(() => _utilityMapGroup = null);
    await _controller.selectSpace(null, fly: false);
    await _controller.selectFloor(_utilityPreviousFloor);
    if (!mounted || picked == null) return;
    await _openAmenity(picked);
    if (!mounted) return;
    if (picked.type == SearchResultType.kiosk) {
      await _startKioskDirections();
    } else {
      await _startAmenityDirections();
    }
  }

  Future<void> _openAmenity(SearchItem item) async {
    if (item.type == SearchResultType.kiosk) {
      FocusScope.of(context).unfocus();
      final space = _controller.spaceById(item.spaceId);
      if (space != null && space.hasKiosk && space.kioskId == item.id) {
        await _selectSpace(space.spaceId);
      }
      return;
    }
    FocusScope.of(context).unfocus();
    if (_controller.detailPoiId != null) _controller.closePoi();
    setState(() {
      _kioskSpace = null;
      _amenity = _Amenity.ofItem(item, _floorTitle(item.floorId));
    });
    if (_controller.spaceById(item.spaceId) != null) {
      await _controller.selectSpace(item.spaceId);
    } else if (item.floorId != null) {
      await _controller.selectFloor(item.floorId);
    }
  }

  Widget? _buildAmenitySheet() {
    final amenity = _amenity;
    if (_controller.status != Building3DStatus.ready ||
        amenity == null ||
        _routeActive) {
      return null;
    }
    return Positioned.fill(
      child: AmenitySheet(
        key: ValueKey('amenity:${amenity.key}'),
        kind: amenity.kind,
        buildingName: building.name,
        name: amenity.name,
        floorTitle: amenity.floorTitle,
        note: amenity.note,
        internalLift: amenity.internalLift,
        onClose: () {
          setState(() => _amenity = null);
          unawaited(_controller.selectSpace(null, fly: false));
        },
        onDirections: _startAmenityDirections,
      ),
    );
  }

  Future<void> _startAmenityDirections() async {
    final amenity = _amenity;
    if (amenity == null) return;
    final route = _newRoute(
      RouteDestination(
        name: amenity.name,
        floorTitle: amenity.floorTitle,
        to: amenity.to,
      ),
      widget.defaultRouteMode ?? RouteMode.fastest,
    );
    setState(() {
      _amenity = null;
      _attachRoute(route);
    });
    if (widget.defaultRouteMode == null) unawaited(_applyPreferredMode(route));
    await _openSetup(route);
  }

  bool _routePreviewRequested = false;
  bool get _routeActive =>
      (_routePreviewRequested && _route != null) ||
      (_route?.result != null && _route!.phase != RoutePhase.setup);

  Future<void> _onMapTap(String? spaceId) async {
    if (_routeActive) return;
    await _controller.selectSpace(spaceId, fly: _controller.view2D);
    if (!mounted) return;
    final space = _controller.selectedSpace;
    if (space != null && space.hasKiosk) {
      if (_controller.detailPoiId != null) _controller.closePoi();
      setState(() {
        _amenity = null;
        _kioskSpace = space;
      });
      return;
    }
    if (space != null && space.isAmenity) {
      if (_controller.detailPoiId != null) _controller.closePoi();
      setState(() {
        _kioskSpace = null;
        _amenity = _Amenity.ofSpace(space, _floorTitle(space.floorId));
      });
      return;
    }
    if (_kioskSpace != null || _amenity != null) {
      setState(() {
        _kioskSpace = null;
        _amenity = null;
      });
    }
    if (space != null && space.hasPoi) {
      unawaited(_controller.openPoi(space, source: ViewSource.map));
    } else if (_controller.detailPoiId != null) {
      _controller.closePoi();
    }
  }

  void _attachRoute(RouteController route) {
    _routePreviewRequested = false;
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
    setState(() {
      _attachRoute(route);
    });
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
          ? (_) => _controller.refreshMapBlocks()
          : null,
      // the visitor's way-findings are logged (a page given a route source is a test: nothing is sent)
      navigationLog: widget.routeDataSource == null
          ? AppDependencies.navigationLogSource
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
          buildingName: building.name,
          journeyTitle: widget.journeyTitle,
          sources: [
            PoiStartSource(
              pois: _controller.allPois,
              floors: _controller.floors,
              loadLogo: (poiId) async {
                final brand = _controller.poiBrand(poiId);
                final url = brand.url;
                if (url != null && url.trim().isNotEmpty) return url;
                final brandId = brand.brandId;
                return brandId == null || brandId.isEmpty
                    ? null
                    : _controller.getBrandLogo(brandId);
              },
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
    if (found == true) {
      setState(() => _routePreviewRequested = true);
      _controller.clearRoute();
      await route.findRoute();
    } else {
      _endRoute();
      _controller.closePoi();
      setState(() => _kioskSpace = null);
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
      return;
    }
    if (!changed || result == null) return;
    if (!_controller.view2D && route.phase == RoutePhase.overview) {
      _controller.showWholeBuilding();
      return;
    }
    switch (route.phase) {
      case RoutePhase.guidance:
        _controller.focusStep(route.stepIndex);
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
    setState(() {
      _routePreviewRequested = false;
      _route = null;
    });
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

  bool _returningToRouteSetup = false;
  Future<void> _returnToRouteSetup(RouteController route) async {
    if (_returningToRouteSetup) return;
    _returningToRouteSetup = true;
    try {
      await _openSetup(route);
    } finally {
      _returningToRouteSetup = false;
    }
  }

  void _handleMapBack() {
    final route = _route;
    if (route?.phase == RoutePhase.overview &&
        route?.status == RouteStatus.ready) {
      unawaited(_returnToRouteSetup(route!));
    } else if (route != null) {
      _requestEndRoute();
    } else if (_controller.detailPoiId != null) {
      _controller.closePoi();
    } else if (widget.onBack != null) {
      widget.onBack!();
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _displayRoute(RouteResult result) async {
    await _controller.showRoute(result, wholeBuilding: !_controller.view2D);
    if (mounted &&
        identical(_route?.result, result) &&
        _route?.phase == RoutePhase.guidance) {
      await _controller.focusStep(_route!.stepIndex);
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
    if (!mounted) return;
    final route = _newRoute(
      const RouteDestination.unselected(),
      widget.defaultRouteMode ?? RouteMode.fastest,
    )..setStart(start);
    setState(() => _attachRoute(route));
    if (widget.defaultRouteMode == null) unawaited(_applyPreferredMode(route));
    await _openSetup(route);
  }

  void _showQrPreview() => showDialog<void>(
    context: context,
    barrierColor: WayFloTokens.scrim,
    builder: (dialog) => DashVisitorTheme(
      child: WayFloGlassDialog(
        title: const Text('Định vị bằng QR'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quét mã QR tại trung tâm để xác định điểm bắt đầu.',
              textAlign: TextAlign.start,
            ),
            const SizedBox(height: 16),
            Text(
              _confirmedQrStart?.title ?? 'Chưa chọn điểm bắt đầu',
              textAlign: TextAlign.start,
              style: WayFloTypography.body.copyWith(color: _muted),
            ),
          ],
        ),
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

  void _showHelp(BuildContext context) => showWayFloGlassSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: WayFloTokens.bgTint,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => const IndoorMapHelp(),
  );

  @override
  Widget build(BuildContext context) {
    // Read before Scaffold/SafeArea remove the system top inset from descendants.
    final statusBarInset = MediaQuery.paddingOf(context).top;
    final headerInset = statusBarInset + _headerHeight(context);
    final insetBodyTop = _routeActive && !_visitorGuidance;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) => LiquidGlassPerformanceScope(
        allowBackdropBlur: _controller.view2D,
        child: PopScope(
          // Edge swipes on the map must not navigate away. Use the visible back control.
          canPop: !TickerMode.of(context),
          child: DashVisitorTheme(
            child: VisitorFlowScaffold(
              backgroundColor: WayFloTokens.mapCanvas,
              extendBodyBehindAppBar: true,
              appBar:
                  _utilityMapGroup != null ||
                      _routeActive ||
                      _showInitialLoading ||
                      _controller.detailPoiId != null ||
                      _directoryOverlay
                  ? null
                  : _buildAppBar(context),
              body: Stack(
                fit: StackFit.expand,
                children: [
                  // Paint the system inset as part of the compact directory.
                  // The SafeArea still keeps the interactive content above it.
                  if (bottomInset > 0 &&
                      _controller.status == Building3DStatus.ready &&
                      !_routeActive &&
                      !_showInitialLoading &&
                      !_directoryOverlay &&
                      _utilityMapGroup == null &&
                      _controller.detailPoiId == null)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: bottomInset,
                      child: const ColoredBox(color: WayFloTokens.bgPrimary),
                    ),
                  SafeArea(
                    top: insetBodyTop,
                    // Route panels and the POI sheet pad their own content.
                    bottom: !_routeActive && !_poiSheetExtendsToBottom,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        _availableHeight =
                            constraints.maxHeight -
                            MediaQuery.paddingOf(context).top;
                        return ClipRect(
                          child: Stack(
                            children: [
                              Positioned.fill(
                                child: TickerMode(
                                  enabled: _utilityMapGroup == null,
                                  child: Offstage(
                                    offstage: _utilityMapGroup != null,
                                    child: Stack(
                                      children: [
                                        // POI and directory panels must not resize the native map.
                                        if (_controller.status ==
                                                Building3DStatus.ready &&
                                            !_routeActive &&
                                            _utilityMapGroup == null)
                                          Positioned.fill(
                                            // Let the sheet cover the home indicator without resizing the map.
                                            bottom: _poiSheetExtendsToBottom
                                                ? bottomInset
                                                : 0,
                                            child: _buildMapSurface(context),
                                          ),
                                        Column(
                                          children: [
                                            Expanded(
                                              child: Stack(
                                                fit: StackFit.expand,
                                                children: [
                                                  if (_routeActive &&
                                                      _controller.status ==
                                                          Building3DStatus
                                                              .ready)
                                                    _buildMapSurface(context),
                                                  _buildCanvas(
                                                    context,
                                                    topInset: insetBodyTop
                                                        ? 0
                                                        : statusBarInset,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            PointerInterceptor(
                                              child: _buildBottom(),
                                            ),
                                          ],
                                        ),
                                        if (!_routeActive &&
                                            (_controller.detailPoiId != null ||
                                                _directoryOverlay))
                                          Positioned(
                                            top: 0,
                                            left: 0,
                                            right: 0,
                                            height: headerInset,
                                            child: _buildAppBar(context),
                                          ),
                                        if (_directoryOverlay)
                                          Positioned.fill(
                                            child: _buildExplore(),
                                          ),
                                        ?_buildPoiSheet(),
                                        ?_buildKioskSheet(),
                                        ?_buildAmenitySheet(),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  if (_utilityMapGroup case final group?)
                    Positioned.fill(
                      child: UtilityMapPage(
                        controller: _controller,
                        building: building,
                        group: group,
                        mapBuilder: widget.mapBuilder,
                        nativeMapKey: _nativeMapKey,
                        onClose: () => unawaited(_closeUtilityMap()),
                        onDirections: (item) =>
                            unawaited(_closeUtilityMap(item)),
                      ),
                    ),
                  if (_showInitialLoading)
                    Positioned.fill(
                      child: BlockSemantics(
                        child: PointerInterceptor(
                          child: DirectionsLoadingView(
                            label: widget.openDirectionsToInitialPoi
                                ? 'Đang tải bản đồ…'
                                : 'Đang tải bản đồ 3D…',
                            onBack:
                                widget.onBack ??
                                () {
                                  final navigator = Navigator.of(context);
                                  if (navigator.canPop()) navigator.pop();
                                },
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  bool get _visitorGuidance => _route?.phase == RoutePhase.guidance;

  String get _floorLabel => _controller.selectedFloor == null
      ? 'Tổng quát 3D'
      : 'Tầng ${_controller.selectedFloor!.shortLabel}';

  double _headerHeight(BuildContext context) =>
      _route == null ? 60 : MapFlowAppBar.heightFor(context);

  void _reportIncident() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => IncidentReportPage(
          buildingId: building.id,
          buildingName: building.name,
          initialFloorId: _controller.selectedFloor?.floorId,
          initialFloorName: _controller.selectedFloor?.name,
          mapSource: widget.dataSource,
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    if (_route == null) {
      return IndoorMapHeader(
        backLabel: _controller.detailPoiId == null
            ? 'Quay lại tòa nhà'
            : 'Đóng thông tin địa điểm',
        height: _headerHeight(context),
        onBack: _handleMapBack,
      );
    }
    return MapFlowAppBar(
      backgroundColor: WayFloTokens.transparent,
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
      subtitle: _route != null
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
        PopupMenuButton<String>(
          tooltip: 'Tùy chọn bản đồ',
          icon: const Icon(Icons.more_vert_rounded),
          onSelected: (value) {
            if (value == 'help') _showHelp(context);
            if (value == 'overview') _showBuildingOverview();
            if (value == 'incident') _reportIncident();
          },
          itemBuilder: (_) => [
            const PopupMenuItem(
              value: 'incident',
              child: Text('Báo cáo sự cố'),
            ),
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

  Widget _buildMapSurface(BuildContext context) =>
      widget.mapBuilder?.call(context, _controller, _onMapTap) ??
      ListenableBuilder(
        listenable: Listenable.merge([_directoryCoversMap, _poiCoversMap]),
        builder: (context, _) => OwnerThreeMapView(
          key: _nativeMapKey,
          renderingEnabled:
              TickerMode.of(context) &&
              !(_directoryOverlay && _directoryCoversMap.value) &&
              !(!_routeActive &&
                  _controller.detailPoiId != null &&
                  _poiCoversMap.value &&
                  _poiSheetController.isAttached &&
                  _poiSheetController.size >= 1),
          controller: _controller,
          building: widget.building,
          onSpaceTap: _onMapTap,
          routeStart: _routeActive ? _route?.start?.endpoint : null,
          routeDestination: _routeActive ? _route?.destination.endpoint : null,
          onPresentationChanged: !_showInitialLoading
              ? null
              : (ready) {
                  _scenePresented = ready;
                  _releaseInitialLoading();
                },
        ),
      );

  Widget _buildCanvas(BuildContext context, {required double topInset}) {
    switch (_controller.status) {
      case Building3DStatus.loading:
        return const ColoredBox(
          color: WayFloTokens.mapCanvas,
          child: WayFloLoading(
            label: 'Đang tải bản đồ 3D…',
            icon: Icons.layers_outlined,
          ),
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
        return Padding(
          padding: EdgeInsets.only(top: topInset),
          child: LayoutBuilder(
            builder: (context, controls) => Stack(
              fit: StackFit.expand,
              children: [
                if (_visitorGuidance ||
                    (_routeActive && _route?.phase != RoutePhase.arrived))
                  Positioned(
                    top: WayFloTokens.space12,
                    left: WayFloTokens.pageInset,
                    child: AppBackButton(
                      raised: true,
                      tooltip: _visitorGuidance
                          ? 'Quay lại'
                          : _route?.phase == RoutePhase.overview &&
                                _route?.status == RouteStatus.ready
                          ? 'Thiết lập lộ trình'
                          : 'Đóng lộ trình',
                      onPressed: _handleMapBack,
                    ),
                  ),
                _buildCompactDisplayControl(),
                _buildCompactRecenterControl(),
                if (_displayOptionsOpen)
                  _buildDisplayPopover(controls.maxHeight),
              ],
            ),
          ),
        );
    }
  }

  String get _compactDisplayLabel {
    final mode = _controller.view2D ? '2D' : '3D';
    final floor = _controller.selectedFloor?.shortLabel ?? 'Tất cả';
    return '$mode · ${_controller.selectedFloor == null ? floor : 'Tầng $floor'}';
  }

  Widget _buildCompactDisplayControl() => Positioned(
    top: WayFloTokens.space12,
    right: WayFloTokens.pageInset,
    child: LiquidGlassSurface(
      key: const ValueKey('map-display-control'),
      boxShadow: WayFloTokens.shadowRaisedControl,
      borderRadius: BorderRadius.circular(24),
      child: Material(
        color: WayFloTokens.transparent,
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
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: (MediaQuery.sizeOf(context).width - 168)
                          .clamp(72.0, 280.0)
                          .toDouble(),
                    ),
                    child: Text(
                      _compactDisplayLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: WayFloTypography.button.copyWith(color: _ink),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    _displayOptionsOpen
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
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
    bottom:
        16 +
        (_controller.detailPoiId != null && !_routeActive
            ? _availableHeight * _poiRestingSize(_selectedVisitorPoi())
            : 0),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildMapActionButton(
          key: const ValueKey('map-incident-control'),
          tooltip: 'Báo cáo sự cố',
          icon: Icons.report_outlined,
          iconColor: WayFloTokens.dangerText,
          onPressed: _reportIncident,
        ),
        const SizedBox(height: WayFloTokens.space8),
        _buildMapActionButton(
          key: const ValueKey('map-recenter-control'),
          tooltip: 'Vừa màn hình',
          icon: Icons.center_focus_strong_rounded,
          onPressed: _controller.resetCamera,
        ),
      ],
    ),
  );

  Widget _buildMapActionButton({
    required Key key,
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
    Color? iconColor,
  }) => LiquidGlassSurface(
    boxShadow: WayFloTokens.shadowRaisedControl,
    borderRadius: BorderRadius.circular(26),
    blurSigma: 22,
    child: Material(
      color: WayFloTokens.transparent,
      child: IconButton(
        key: key,
        tooltip: tooltip,
        onPressed: onPressed,
        constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
        icon: Icon(icon, color: iconColor ?? _blue, size: 22),
      ),
    ),
  );

  void _showDisplayOptions() =>
      setState(() => _displayOptionsOpen = !_displayOptionsOpen);

  Widget _buildDisplayPopover(double availableHeight) => Positioned(
    top:
        WayFloTokens.space12 +
        WayFloTokens.mapControlSize +
        WayFloTokens.space8,
    right: WayFloTokens.pageInset,
    child: LiquidGlassSurface(
      borderRadius: WayFloTokens.radiusCard,
      blurSigma: 22,
      child: ConstrainedBox(
        key: const ValueKey('map-display-popover'),
        constraints: BoxConstraints(
          maxHeight:
              (availableHeight -
                      76 -
                      (_controller.detailPoiId == null || _routeActive
                          ? 0
                          : _availableHeight *
                                _poiRestingSize(_selectedVisitorPoi())))
                  .clamp(0.0, availableHeight),
          maxWidth: 120,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(WayFloTokens.space8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Chế độ',
                      style: WayFloTypography.caption.copyWith(color: _muted),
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
              Row(
                children: [
                  for (final flat in [true, false]) ...[
                    if (!flat) const SizedBox(width: 5),
                    Expanded(
                      child: _displayOption(
                        flat ? '2D' : '3D',
                        _controller.view2D == flat,
                        () => _setRouteView(flat),
                        key: ValueKey(
                          flat ? 'display-sheet-2d' : 'display-sheet-3d',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const Divider(height: WayFloTokens.space12),
              Text(
                'Tầng',
                style: WayFloTypography.caption.copyWith(color: _muted),
              ),
              const SizedBox(height: WayFloTokens.space4),
              if (_controller.route?.singleFloorId == null)
                _displayOption(
                  'Tất cả',
                  _controller.selectedFloorId == null,
                  () {
                    setState(() => _displayOptionsOpen = false);
                    _controller.setView2D(false);
                    _controller.showWholeBuilding();
                  },
                ),
              for (final floor in _controller.floors.where(
                (floor) =>
                    (_controller.route?.singleFloorId ?? floor.floorId) ==
                    floor.floorId,
              )) ...[
                const SizedBox(height: WayFloTokens.space4),
                _displayOption(
                  floor.shortLabel,
                  _controller.selectedFloorId == floor.floorId,
                  () {
                    setState(() => _displayOptionsOpen = false);
                    unawaited(_controller.selectFloor(floor.floorId));
                  },
                  key: ValueKey('display-floor-${floor.floorId}'),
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
  }) => IndoorMapDisplayOption(
    key: key,
    label: label,
    selected: selected,
    onTap: onTap,
  );

  bool _relocating = false;
  Future<void> _relocalizeRoute(RouteController route) async {
    if (_relocating) return;
    _relocating = true;
    try {
      final scan = await showWayFloGlassSheet<bool>(
        context: context,
        showDragHandle: true,
        isScrollControlled: true,
        backgroundColor: WayFloTokens.bgTint,
        builder: (c) => SafeArea(
          child: SheetScrollContent(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            header: [
              const Icon(
                Icons.qr_code_scanner_rounded,
                size: 28,
                color: WayFloTokens.brandBlue,
              ),
              const SizedBox(height: 12),
              const Text(
                'Xác định lại vị trí',
                textAlign: TextAlign.center,
                style: WayFloTypography.title2,
              ),
              const SizedBox(height: 8),
            ],
            children: [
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
    if (_routePreviewRequested &&
        route != null &&
        (route.status == RouteStatus.loading ||
            route.status == RouteStatus.error)) {
      return RouteCalculationPanel(
        error: route.status == RouteStatus.error
            ? route.errorMessage ?? 'Không thể tìm đường.'
            : null,
        onRetry: () => route.findRoute(),
        onChange: () => _openSetup(route),
      );
    }
    if (route != null && result != null) {
      final titles = {for (final f in _controller.floors) f.floorId: f.title};
      switch (route.phase) {
        case RoutePhase.overview:
          return RouteOverviewPanel(
            controller: route,
            route: result,
            onOverview: () {
              _controller.setView2D(false);
              _controller.showRoute(result, wholeBuilding: true);
            },
            onStart: () {
              _controller.setView2D(false);
              route.begin();
            },
            onChange: () => _openSetup(route),
            onClose: _requestEndRoute,
          );
        case RoutePhase.guidance:
          return RouteGuidancePanel(
            controller: route,
            showInstruction: _visitorGuidance,
            journeyTitle: _visitorGuidance ? widget.journeyTitle : null,
            onRelocalize: () => _relocalizeRoute(route),
            floorTitle: titles[route.currentStep?.floorId] ?? '',
            floorOrders: {
              for (final floor in _controller.floors)
                floor.floorId: floor.displayOrder,
            },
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
                color: WayFloTokens.bgPrimary,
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
                          style: WayFloTypography.title3,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.journeyTitle ?? '',
                          style: WayFloTypography.body,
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
    if (_controller.status != Building3DStatus.ready) {
      return const SizedBox.shrink();
    }
    return Offstage(
      offstage: _directoryOverlay,
      child: _buildCompactDirectory(),
    );
  }

  Future<void> _openArrivalReview(RouteController route, int rating) async {
    final poiId = route.destination.poiId;
    if (poiId == null) return;
    final created = await openVisitorReviewComposer(
      context,
      buildingId: building.id,
      poiId: poiId,
      placeName: route.destination.name,
      initialRating: rating,
    );
    if (created == true && mounted) _endRoute();
  }

  bool get _poiSheetExtendsToBottom =>
      _controller.status == Building3DStatus.ready &&
      !_routeActive &&
      _utilityMapGroup == null &&
      _controller.detailPoiId != null;

  /// The open POI as a sheet over the map; null when none or a route is shown.
  Widget? _buildPoiSheet() {
    if (_controller.status != Building3DStatus.ready ||
        _controller.detailPoiId == null ||
        _routeActive) {
      return null;
    }
    final space = _controller.detailSpace;
    final detail = _controller.poiDetail;
    final floor = space == null ? null : _controller.floorOf(space);
    final poi = _selectedVisitorPoi();
    final sheetController = _poiSheetControllerFor(_controller.detailPoiId!);
    final restingSize = _poiRestingSize(poi);
    return Positioned.fill(
      top: MediaQuery.paddingOf(context).top,
      child: PoiDetailSheet(
        showScrim: false,
        controller: sheetController,
        restingSize: restingSize,
        key: ValueKey(_controller.detailPoiId),
        name: detail?.name ?? space?.title ?? '',
        poiId: _controller.detailPoiId,
        favorites: AppDependencies.favorites,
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
        onOpenMaps: _openMapsLink,
        contentBuilder: (_, scroll) => VisitorPoiDetailPage(
          poi: poi,
          building: building,
          sheetScrollController: scroll,
          sheetDragRegion: (child) => _PoiSheetDragRegion(
            controller: sheetController,
            restingSize: restingSize,
            child: child,
          ),
          onSheetReady: () {
            _poiPresented = true;
            _releaseInitialLoading();
          },
          sheetLoading: _controller.poiDetailStatus == PoiDetailStatus.loading,
          sheetError: _controller.poiDetailError,
          onSheetRetry: space == null ? null : () => _controller.openPoi(space),
          onDirections: _startDirections,
          clock: widget.clock,
          mapsUrl: detail?.googleMapsUrl,
          onOpenMaps: _openMapsLink,
        ),
      ),
    );
  }

  double _poiRestingSize(VisitorPoi poi) {
    final scaler = MediaQuery.textScalerOf(context);
    final safeInsets = MediaQuery.paddingOf(context);
    final width =
        MediaQuery.sizeOf(context).width -
        safeInsets.horizontal -
        WayFloTokens.pageInset * 2;

    double textHeight(String text, TextStyle style, double maxWidth) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textScaler: scaler,
        textDirection: Directionality.of(context),
      )..layout(maxWidth: maxWidth.clamp(1.0, double.infinity));
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final titleHeight = textHeight(
      poi.name,
      WayFloTypography.title1,
      width -
          WayFloTokens.space40 -
          WayFloTokens.space12 -
          WayFloTokens.mapControlSize * 2,
    ).clamp(WayFloTokens.mapControlSize, double.infinity);
    final location = [
      poi.buildingName,
      poi.floorName,
    ].whereType<String>().join(' · ');
    final metadataWidth = width - 29;
    final locationHeight = textHeight(
      location.isEmpty ? 'Chưa cập nhật vị trí' : location,
      WayFloTypography.subheadline,
      metadataWidth,
    ).clamp(20.0, double.infinity);
    final metadataLineHeight = textHeight(
      'Chưa cập nhật giờ mở cửa',
      WayFloTypography.subheadline,
      metadataWidth,
    ).clamp(20.0, double.infinity);
    final actionHeight =
        (scaler.scale(WayFloTypography.bodySize) *
                    WayFloTypography.button.height! +
                WayFloTokens.space12 * 2)
            .clamp(WayFloTokens.controlHeight, double.infinity);

    // Match the compact POI content and account for the home inset only once.
    final height =
        WayFloTokens.space12 +
        const AppSheetHandle().height +
        WayFloTokens.space12 +
        titleHeight +
        10 +
        locationHeight +
        WayFloTokens.space12 +
        metadataLineHeight +
        WayFloTokens.space8 +
        metadataLineHeight +
        WayFloTokens.space12 +
        actionHeight +
        safeInsets.bottom.clamp(WayFloTokens.space12, double.infinity);
    return (height / _availableHeight).clamp(.15, .70);
  }

  VisitorPoi _selectedVisitorPoi() {
    final id = _controller.detailPoiId!;
    final detail = _controller.poiDetail;
    final space = _controller.detailSpace;
    final brand = _controller.poiBrand(id);
    return VisitorPoi(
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
        logoUrl: detail?.logoUrl ?? brand.url,
        brandId: detail?.brandId ?? brand.brandId,
        images: detail?.images ?? const [],
        rating: detail?.googleRating,
        reviewCount: detail?.googleReviewCount,
      ),
      openingHours: detail?.openingHours ?? const {},
    );
  }

  Future<void> _openFullPoi() async {
    if (_controller.detailPoiId == null) return;
    final poi = _selectedVisitorPoi();
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => VisitorPoiDetailPage(
          poi: poi,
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

  Widget _buildCompactDirectory() => AnimatedBuilder(
    animation: _exploreMotion,
    builder: (context, child) {
      final travel = _exploreVisible ? 0.0 : _panelHeight - _compactExtent;
      return Transform.translate(offset: Offset(0, -travel), child: child);
    },
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: WayFloTokens.space24,
          bottom: -_collapsedHeight,
          left: 0,
          right: 0,
          child: const IgnorePointer(
            child: ColoredBox(color: WayFloTokens.bgPrimary),
          ),
        ),
        KeyedSubtree(
          key: _compactDirectoryKey,
          child: Semantics(
            key: const ValueKey('indoor-directory-open'),
            label: 'Danh sách ${_controller.pois.length} địa điểm',
            hint: 'Vuốt lên để mở',
            onIncrease: () => _openExploreDirectory(expanded: true),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _openExploreDirectory,
              onVerticalDragStart: _startExploreDrag,
              onVerticalDragUpdate: _updateExploreDrag,
              onVerticalDragEnd: _endExploreDrag,
              onVerticalDragCancel: _cancelExploreDrag,
              child: Material(
                color: WayFloTokens.bgPrimary,
                elevation: 8,
                shadowColor: WayFloTokens.shadowFloating,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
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
                              style: WayFloTypography.headline.copyWith(
                                color: _ink,
                              ),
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
                                Expanded(
                                  child: Text(
                                    '${_controller.pois.length} địa điểm',
                                    style: WayFloTypography.button.copyWith(
                                      color: _blue,
                                    ),
                                  ),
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
          ),
        ),
      ],
    ),
  );

  Widget _buildExplore() => ClipRect(
    child: AnimatedBuilder(
      animation: _exploreMotion,
      builder: (context, child) {
        final height = _panelHeight;
        final viewport = height > _collapsedHeight
            ? _expandedHeight
            : _collapsedHeight;
        return Align(
          alignment: Alignment.bottomCenter,
          child: Transform.translate(
            offset: Offset(0, viewport - height),
            child: SizedBox(
              height: viewport,
              width: double.infinity,
              child: WayFloRefreshScope(
                enabled: height >= _expandedHeight - 1,
                child: child!,
              ),
            ),
          ),
        );
      },
      child: RepaintBoundary(child: _buildDirectoryContent()),
    ),
  );

  Widget _buildDirectoryContent() => Material(
    key: const ValueKey('building-3d-explore-sheet'),
    color: WayFloTokens.bgPrimary,
    borderRadius: WayFloTokens.radiusSheet,
    clipBehavior: Clip.antiAlias,
    child: Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(child: IndoorMapSheetBackground()),
        Column(
          children: [
            _exploreDragArea(
              SizedBox(
                width: double.infinity,
                child: IconButton(
                  tooltip: 'Đổi chiều cao danh sách',
                  onPressed: _toggleExplore,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: WayFloTokens.space40,
                    minHeight: WayFloTokens.controlHeight,
                  ),
                  style: const ButtonStyle(
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const AppSheetHandle(height: WayFloTokens.space24),
                ),
              ),
            ),
            Expanded(
              child: BuildingPoiListPage(
                building: building,
                embedded: true,
                source: widget.catalogSource,
                headerDragBuilder: _exploreDragArea,
                onSelectOnMap: _selectCatalogPoi,
                amenitySource:
                    widget.searchSource ?? AppDependencies.searchSource,
                onSelectAmenity: (item) => unawaited(_openAmenity(item)),
                utilityItems: _controller.utilityItems,
                onSelectUtilityGroup: _openUtilityMap,
                searchFocusNode: _catalogSearchFocus,
                onScanQr: _showQrPreview,
                initialTab: widget.initialCatalogTab ?? 0,
                recommendationSource: widget.recommendationSource,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// What the amenity sheet shows and where a route to it ends.
/// The pinned grab handle moves the panel even while its content is scrolled.
class _PoiSheetDragRegion extends StatefulWidget {
  const _PoiSheetDragRegion({
    required this.controller,
    required this.restingSize,
    required this.child,
  });

  final DraggableScrollableController controller;
  final double restingSize;
  final Widget child;

  @override
  State<_PoiSheetDragRegion> createState() => _PoiSheetDragRegionState();
}

class _PoiSheetDragRegionState extends State<_PoiSheetDragRegion> {
  double _startY = 0;

  void _snap({required bool expand}) {
    final controller = widget.controller;
    if (!controller.isAttached) return;
    final target = expand
        ? 1.0
        : controller.size > widget.restingSize + .01
        ? widget.restingSize
        : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      controller.jumpTo(target);
    } else {
      unawaited(
        controller.animateTo(
          target,
          duration: WayFloTokens.motionStandard,
          curve: WayFloTokens.motionCurve,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Điều chỉnh thẻ địa điểm',
    onIncrease: () => _snap(expand: true),
    onDecrease: () => _snap(expand: false),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragDown: (details) => _startY = details.globalPosition.dy,
      onVerticalDragEnd: (details) {
        final distance = details.globalPosition.dy - _startY;
        final velocity = details.primaryVelocity ?? 0;
        if (distance.abs() >= 24) {
          _snap(expand: distance < 0);
        } else if (velocity.abs() >= 150) {
          _snap(expand: velocity < 0);
        }
      },
      child: widget.child,
    ),
  );
}

class _Amenity {
  const _Amenity({
    required this.key,
    required this.kind,
    required this.name,
    required this.floorTitle,
    required this.to,
    this.note,
    this.internalLift = false,
  });

  /// The search result's id or the room's.
  final String key;
  final String? kind;
  final String name;
  final String floorTitle;
  final String? note;
  final bool internalLift;
  final RouteEndpoint to;

  factory _Amenity.ofItem(SearchItem item, String floorTitle) => _Amenity(
    key: item.id,
    kind: item.amenity,
    name: item.name,
    floorTitle: floorTitle.isNotEmpty ? floorTitle : (item.floorName ?? ''),
    note: item.note,
    internalLift: item.isLift && !item.routable,
    to: item.connectorStopId != null
        ? ConnectorStopEndpoint(item.connectorStopId!)
        : SpaceEndpoint(item.spaceId ?? item.id),
  );

  factory _Amenity.ofSpace(MapSpace space, String floorTitle) => _Amenity(
    key: space.spaceId,
    kind: space.amenityKind,
    name: space.title,
    floorTitle: floorTitle,
    note: space.amenityNote,
    to: SpaceEndpoint(space.spaceId),
  );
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
