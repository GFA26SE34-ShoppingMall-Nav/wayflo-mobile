import 'dart:async';

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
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
    this.enableStaffTools = false,
    this.onStaffOperations,
    this.onBack,
    this.searchSource,
    this.recommendationSource,
  });

  final BuildingModel building;
  final String? initialSpaceId;
  final String? initialPoiId;
  final bool enableStaffTools;
  final VoidCallback? onStaffOperations;
  final VoidCallback? onBack;
  final BuildingMapRemoteDataSource? dataSource;
  final IndoorMapBuilder? mapBuilder;

  /// The POI search of the map; the app's API when null.
  final SearchSource? searchSource;

  final RecommendationSource? recommendationSource;

  final RouteRemoteDataSource? routeDataSource;

  /// The route mode to start from; the visitor's saved preference when null.
  final RouteMode? defaultRouteMode;

  /// "Now" for the opening hours (a test fixes it).
  final DateTime Function()? clock;

  @override
  State<Building3DPage> createState() => _Building3DPageState();
}

class _Building3DPageState extends State<Building3DPage> {
  static const _blue = WfColors.actionPrimary;
  static const _ink = WfColors.textHeading;
  static const _muted = WfColors.textSecondary;
  static const _bgLight = WfColors.backgroundViewer;

  final TextEditingController _searchController = TextEditingController();
  late final Building3DController _controller;

  bool _exploreVisible = true;
  double? _exploreHeight;
  double _availableHeight = 600;
  double _dragDistance = 0;
  bool _dragStartedCollapsed = true;

  double get _collapsedHeight => (_availableHeight * .45).clamp(0, 280);
  double get _expandedHeight => _availableHeight * .78;
  double get _panelHeight => (_exploreHeight ?? _collapsedHeight).clamp(
    _collapsedHeight,
    _expandedHeight,
  );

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

  /// The way-finding in progress; the panels and the setup page all read it.
  RouteController? _route;
  RoutePhase? _lastPhase;
  int _lastStep = -1;
  int _lastRevision = 0;
  bool _isStaffMode = false;
  bool _searchEnabled = true;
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
      await _selectSpace(spaceId);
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
    super.dispose();
  }

  Future<void> _selectSpace(String spaceId) async {
    await _controller.selectSpace(spaceId);
    final space = _controller.selectedSpace;
    if (space != null) unawaited(_controller.openPoi(space));
  }

  bool get _routeActive =>
      _route?.result != null && _route!.phase != RoutePhase.setup;

  Future<void> _onMapTap(String? spaceId) async {
    if (_routeActive) return;
    await _controller.selectSpace(spaceId, fly: false);
    final space = _controller.selectedSpace;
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
    final route = RouteController(
      buildingId: building.id,
      destination: RouteDestination(
        poiId: poiId,
        name: name,
        floorTitle: floor?.title,
      ),
      dataSource:
          widget.routeDataSource ?? AppDependencies.routeRemoteDataSource,
      mode: widget.defaultRouteMode ?? RouteMode.fastest,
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
    setState(() => _attachRoute(route));
    if (widget.defaultRouteMode == null) unawaited(_applyPreferredMode(route));
    await _openSetup(route);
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
    final found = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RouteSetupPage(
          controller: route,
          sources: [
            PoiStartSource(
              pois: _controller.allPois,
              floors: _controller.floors,
              excludePoiId: route.destination.poiId,
            ),
            const QrStartSource(),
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
    if (!_controller.view2D && route.phase != RoutePhase.setup) {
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

  Future<void> _displayRoute(RouteResult result) async {
    await _controller.showRoute(result);
    if (mounted && !_controller.view2D) _controller.showWholeBuilding();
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

  void _showQrPreview() {
    showDialog<void>(
      context: context,
      builder: (dialog) => DiscoveryTheme(
        child: Dialog(
          backgroundColor: Colors.white,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 32,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: const BoxDecoration(
                      color: WfColors.backgroundSubtle,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.qr_code_scanner_rounded,
                      size: 72,
                      color: _blue,
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Xác định vị trí bằng QR',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Tính năng đang được chuẩn bị',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      color: _blue,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Quét mã tại tòa nhà sẽ giúp xác định điểm xuất phát trong nhà khi dịch vụ được kết nối.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, height: 1.65, color: _muted),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: const Text('Đã hiểu'),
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

  void _showHelp(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Khám phá không gian 3D',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: _ink,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Hướng dẫn thao tác xem mô hình 3D trong tòa nhà:',
                style: TextStyle(color: _muted, height: 1.5),
              ),
              const SizedBox(height: 16),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ContainerBadge(icon: Icons.swipe_outlined),
                title: Text(
                  'Xoay và di chuyển',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  'Kéo một ngón để xoay 360°. Kéo hai ngón để di chuyển bản đồ.',
                ),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ContainerBadge(icon: Icons.pinch_outlined),
                title: Text(
                  'Phóng to và thu nhỏ',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('Chụm hoặc tách hai ngón để phóng to, thu nhỏ.'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ContainerBadge(icon: Icons.touch_app_outlined),
                title: Text(
                  'Chọn địa điểm & POI',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text('Chạm một phòng hoặc chọn trong danh sách.'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Đã hiểu',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
          if (_route != null) {
            _endRoute();
          } else if (_controller.detailPoiId != null) {
            _controller.closePoi();
          } else {
            widget.onBack?.call();
          }
        },
        child: DiscoveryTheme(
          child: Scaffold(
            backgroundColor: _bgLight,
            appBar: _buildAppBar(context),
            body: SafeArea(
              top: false,
              child: Stack(
                children: [
                  LayoutBuilder(
                    builder: (context, constraints) {
                      _availableHeight = constraints.maxHeight;
                      return Column(
                        children: [
                          Expanded(child: _buildCanvas(context)),
                          _buildBottom(),
                        ],
                      );
                    },
                  ),
                  ?_buildPoiSheet(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String get _floorLabel => _controller.selectedFloor?.title ?? 'Toàn tòa nhà';

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      foregroundColor: _ink,
      elevation: 0,
      toolbarHeight: 70,
      leading: IconButton(
        tooltip: 'Quay lại bản đồ',
        onPressed: widget.onBack ?? () => Navigator.maybePop(context),
        icon: const Icon(Icons.arrow_back_rounded),
      ),
      titleSpacing: 0,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            building.name.isEmpty ? 'Tòa nhà 3D' : building.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: _ink,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.pin_drop_rounded, size: 12, color: _blue),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  _isStaffMode ? 'Bản đồ Staff' : 'Bản đồ trong nhà',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: _muted),
                ),
              ),
            ],
          ),
        ],
      ),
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
              AppTopNotification.showInfo(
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
        IconButton(
          tooltip: 'Hướng dẫn xem 3D',
          onPressed: () => _showHelp(context),
          icon: const Icon(Icons.help_outline_rounded),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildCanvas(BuildContext context) {
    switch (_controller.status) {
      case Building3DStatus.loading:
        return const _CanvasMessage(
          icon: null,
          title: 'Đang tải bản đồ 3D',
          body: 'Đang lấy các tầng của tòa nhà…',
        );
      case Building3DStatus.unavailable:
        return const _CanvasMessage(
          icon: Icons.view_in_ar_rounded,
          title: 'Tòa nhà chưa có bản đồ 3D',
          body: 'Bản đồ trong nhà sẽ xuất hiện khi chủ tòa nhà công bố.',
        );
      case Building3DStatus.error:
        return _CanvasMessage(
          icon: Icons.cloud_off_rounded,
          title: 'Không tải được bản đồ 3D',
          body: _controller.errorMessage ?? 'Vui lòng thử lại.',
          onRetry: _controller.load,
        );
      case Building3DStatus.ready:
        return Stack(
          children: [
            Positioned.fill(
              child:
                  widget.mapBuilder?.call(context, _controller, _onMapTap) ??
                  OwnerThreeMapView(
                    controller: _controller,
                    onSpaceTap: _onMapTap,
                  ),
            ),
            _buildFloorChip(),
            _buildFloorBar(),
            _buildViewControls(),
            _buildRouteViewSwitch(),
          ],
        );
    }
  }

  Widget _buildFloorChip() {
    return Positioned(
      top: 10,
      left: 10,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [
            BoxShadow(
              color: Color(0x14142540),
              blurRadius: 8,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.layers_rounded, size: 14, color: _blue),
            const SizedBox(width: 4),
            Text(
              _floorLabel,
              style: const TextStyle(
                color: _ink,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRouteViewSwitch() => Positioned(
    top: 10,
    right: 10,
    child: Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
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
                    minimumSize: const Size(64, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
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
  );

  Widget _buildFloorBar() {
    // Top floor first, like a lift panel.
    final entries = <MapFloor?>[
      if (!_controller.view2D) null,
      ..._controller.floors.reversed,
    ];
    return Positioned(
      top: 70,
      right: 10,
      child: Container(
        padding: const EdgeInsets.all(2),
        constraints: const BoxConstraints(maxHeight: 360),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1F142540),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final floor in entries)
                _FloorButton(
                  label: floor == null ? 'ALL' : floor.shortLabel,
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
      right: 10,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            elevation: 2,
            shadowColor: const Color(0x1F142540),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                _controller.setView2D(false);
                _controller.showWholeBuilding();
                _controller.resetCamera();
              },
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.apartment_rounded, color: _blue, size: 18),
                    SizedBox(width: 4),
                    Text(
                      'Xem toàn tòa nhà',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            elevation: 2,
            shadowColor: const Color(0x1F142540),
            child: IconButton(
              tooltip: 'Đặt lại góc nhìn 3D',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.zero,
              onPressed: _controller.resetCamera,
              icon: const Icon(
                Icons.center_focus_strong_rounded,
                color: _blue,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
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
            onClose: _endRoute,
          );
        case RoutePhase.guidance:
          return RouteGuidancePanel(
            controller: route,
            floorTitle: titles[route.currentStep?.floorId] ?? '',
            onClose: _endRoute,
          );
        case RoutePhase.arrived:
          return RouteArrivalPanel(
            destination: route.destination.name,
            endsBeside: result.endsBeside,
            onDone: _endRoute,
            onReview: route.backToOverview,
            next: RecommendationBlock(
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
    return Positioned.fill(
      child: PoiDetailSheet(
        key: ValueKey(_controller.detailPoiId),
        name: detail?.name ?? space?.title ?? '',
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

  Widget _buildExplore() {
    if (_controller.status != Building3DStatus.ready) {
      return const SizedBox.shrink();
    }
    if (!_exploreVisible) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: FilledButton.icon(
          onPressed: () => setState(() {
            _exploreVisible = true;
            _exploreHeight = null;
          }),
          style: FilledButton.styleFrom(
            backgroundColor: _blue,
            minimumSize: const Size(double.infinity, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.layers_outlined, size: 18),
          label: const Text(
            'Khám phá tòa nhà',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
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
    return GestureDetector(
      key: const ValueKey('building-3d-explore-sheet'),
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: _startExploreDrag,
      onVerticalDragUpdate: _updateExploreDrag,
      onVerticalDragEnd: _endExploreDrag,
      child: Container(
        width: double.infinity,
        height: _panelHeight,
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Color(0x1F142540),
              blurRadius: 14,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: Column(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: (_panelHeight - 90).clamp(0, _panelHeight),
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
                            color: AppColors.border,
                            borderRadius: BorderRadius.circular(4),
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
                          const Flexible(
                            child: Text(
                              'Khám phá tòa nhà',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w700,
                                color: _ink,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSoft,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${pois.length} địa điểm',
                              style: const TextStyle(
                                color: _blue,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (_isStaffMode) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF3E0),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFFFFB74D),
                                ),
                              ),
                              child: const Text(
                                'Staff',
                                style: TextStyle(
                                  color: Color(0xFFE65100),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (building.address.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        building.address,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    TextField(
                      controller: _searchController,
                      enabled: _searchEnabled,
                      textInputAction: TextInputAction.search,
                      onChanged: (value) {
                        _controller.setQuery(value);
                        _mapSearch.changed(value);
                      },
                      onSubmitted: (_) => _mapSearch.submit(),
                      decoration: InputDecoration(
                        hintText: 'Tìm phòng, cửa hàng, tiện ích',
                        hintStyle: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                        prefixIcon: GestureDetector(
                          onTap: () =>
                              setState(() => _searchEnabled = !_searchEnabled),
                          child: const Icon(
                            Icons.search_rounded,
                            color: _blue,
                            size: 19,
                          ),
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
                        fillColor: AppColors.surfaceSoft,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                        disabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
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
                        style: const TextStyle(color: _muted, fontSize: 12),
                      ),
                    )
                  : ListView.separated(
                      itemCount: pois.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 6),
                      itemBuilder: (context, index) => _PoiTile(
                        space: pois[index],
                        floor: _controller.floorOf(pois[index]),
                        selected:
                            pois[index].spaceId == _controller.selectedSpaceId,
                        onTap: () {
                          final item = found[pois[index].spaceId];
                          if (item != null) _mapSearch.picked(item);
                          _selectSpace(pois[index].spaceId);
                        },
                      ),
                    ),
            ),
          ],
        ),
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
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(vertical: 1),
          width: 48,
          height: 44,
          decoration: BoxDecoration(
            color: selected ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Center(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? Colors.white : AppColors.textPrimary,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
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

  static const _blue = WfColors.actionPrimary;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(10),
        constraints: const BoxConstraints(minHeight: 72),
        decoration: BoxDecoration(
          color: selected ? WfColors.backgroundSubtle : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? _blue : AppColors.border,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: selected ? _blue : AppColors.surfaceSoft,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                Icons.storefront_rounded,
                color: selected ? Colors.white : _blue,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    space.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    floor?.title ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Text(
              selected ? 'Đang xem' : 'Định vị 3D',
              style: TextStyle(
                color: _blue,
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CanvasMessage extends StatelessWidget {
  const _CanvasMessage({
    required this.icon,
    required this.title,
    required this.body,
    this.onRetry,
  });

  final IconData? icon;
  final String title;
  final String body;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.surfaceSoft, Color(0xFFF4F7FC)],
        ),
      ),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon == null)
                const SizedBox(
                  width: 32,
                  height: 32,
                  child: CircularProgressIndicator(strokeWidth: 3),
                )
              else
                Icon(icon, size: 40, color: AppColors.primary),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                body,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 12),
                FilledButton(onPressed: onRetry, child: const Text('Thử lại')),
              ],
            ],
          ),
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
        color: AppColors.surfaceSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: AppColors.primary, size: 20),
    );
  }
}
