import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/constants/goong_config.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/location/device_location.dart';
import 'package:wayflo_mobile/core/location/goong_directions_service.dart';
import 'package:wayflo_mobile/core/location/location_request_result.dart';
import 'package:wayflo_mobile/core/location/route_tracking.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/features/visitor/presentation/saved_places_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_discovery_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/profile_page.dart';
import 'package:wayflo_mobile/features/home/presentation/home_map_palette.dart';
import 'package:wayflo_mobile/features/home/presentation/home_map_layers.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const _primary = WfColors.actionPrimary;
  static const _initialPosition = CameraPosition(
    target: LatLng(10.7769, 106.7009),
    zoom: 15.2,
  );

  MapLibreMapController? _mapController;
  final Map<String, BuildingModel> _buildingsBySymbolId = {};
  List<BuildingModel> _buildings = const [];
  BuildingModel? _selectedBuilding;
  bool _buildingExpanded = false;
  final Map<int, Widget> _tabPages = {};
  Line? _activeRouteLine;
  RouteInfo? _activeRouteInfo;
  BuildingModel? _routeDestination;
  final _routeTracking = RouteTracking();
  int _routeGeneration = 0;
  bool _isRerouting = false;
  bool _followLocation = false;
  bool _foreground = true;
  bool _isCalculatingRoute = false;
  int _selectedNavigationIndex = 0;
  Key _mapKey = UniqueKey();
  Timer? _mapLoadTimer;
  bool _mapLoadFailed = false;
  bool _locationPermissionGranted = false;
  bool _isLocating = false;
  HomeMapTheme _mapTheme = HomeMapTheme.standard;
  bool _mapStyleReady = false;
  bool _markerImageAdded = false;
  bool _isRenderingMarkers = false;
  LatLng? _locationTarget;
  LatLng? _pendingLocationCenter;
  DateTime? _liveLocationTimestamp;
  bool _isLoadingBuildings = true;
  bool _buildingsLoadFailed = false;

  Future<void> _selectBuildingFromSearch(BuildingModel building) async {
    if (_activeRouteInfo != null || _activeRouteLine != null) {
      await _clearDirections();
    }
    if (!mounted) return;

    setState(() {
      _selectedNavigationIndex = 0;
      _selectedBuilding = building;
      _buildingExpanded = true;
    });

    if (building.hasCoordinates) {
      unawaited(
        _mapController?.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(building.latitude!, building.longitude!),
            17,
          ),
        ),
      );
    }
  }

  Future<void> _openBuildingSearch() async {
    final building = await Navigator.of(context).push<BuildingModel>(
      PageRouteBuilder<BuildingModel>(
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (context, animation, secondaryAnimation) =>
            BuildingSearchPage(
              initialBuildings: _buildings,
              isLoading: _isLoadingBuildings,
              hasLoadError: _buildingsLoadFailed,
              distanceForBuilding: _calculateDistanceTo,
            ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          final offsetAnimation = Tween<Offset>(
            begin: const Offset(0.08, 0),
            end: Offset.zero,
          ).chain(CurveTween(curve: Curves.easeOutCubic)).animate(animation);
          return SlideTransition(position: offsetAnimation, child: child);
        },
      ),
    );

    if (building != null && mounted) {
      await _selectBuildingFromSearch(building);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startMapLoadTimeout();
    unawaited(_loadBuildings());
    unawaited(_restoreAndRefreshLocation());
  }

  @override
  void reassemble() {
    super.reassemble();
    if (_mapStyleReady) unawaited(_styleHomeMap());
  }

  @override
  void dispose() {
    _routeGeneration++;
    WidgetsBinding.instance.removeObserver(this);
    _mapLoadTimer?.cancel();
    _mapController?.onSymbolTapped.remove(_onBuildingSymbolTapped);
    _mapController?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshLocationPermission());
    }
  }

  Future<void> _refreshLocationPermission() async {
    final granted = await AppDependencies.locationService
        .hasLocationPermission();
    if (mounted && granted != _locationPermissionGranted) {
      setState(() => _locationPermissionGranted = granted);
    }
  }

  void _onUserLocationUpdated(UserLocation location) {
    final age = DateTime.now().difference(location.timestamp);
    final accuracy = location.horizontalAccuracy;
    if (!mounted ||
        !_foreground ||
        age.isNegative ||
        age > const Duration(seconds: 30) ||
        accuracy == null ||
        !accuracy.isFinite ||
        accuracy <= 0 ||
        accuracy > 200) {
      return;
    }
    final firstLiveFix = _liveLocationTimestamp == null;
    setState(() {
      _locationTarget = location.position;
      _liveLocationTimestamp = location.timestamp;
    });
    // Do not follow every update while the user is exploring the map.
    if (firstLiveFix && _selectedBuilding == null && _activeRouteInfo == null) {
      unawaited(_centerMapOn(location.position));
    }
    final route = _activeRouteInfo;
    final destination = _routeDestination;
    if (route != null &&
        destination != null &&
        !_isRerouting &&
        _routeTracking.shouldReroute(
          position: location.position,
          accuracy: accuracy,
          timestamp: location.timestamp,
          now: DateTime.now(),
          route: route.points,
        )) {
      unawaited(_rerouteFrom(location.position, destination));
    }
  }

  void _startMapLoadTimeout() {
    _mapLoadTimer?.cancel();
    if (!GoongConfig.hasMaptilesKey) return;

    _mapLoadTimer = Timer(const Duration(seconds: 12), () {
      if (mounted) setState(() => _mapLoadFailed = true);
    });
  }

  void _onMapStyleLoaded() {
    _mapLoadTimer?.cancel();
    _mapStyleReady = true;
    if (_mapLoadFailed && mounted) {
      setState(() => _mapLoadFailed = false);
    }
    unawaited(_styleHomeMap());
    unawaited(_renderBuildingMarkers());
    final pending = _pendingLocationCenter;
    if (pending != null) unawaited(_centerMapOn(pending));
    final route = _activeRouteInfo;
    if (route != null) {
      unawaited(
        _drawRoute(route).catchError((Object error) {
          if (mounted) {
            AppTopNotification.showError(
              context,
              'Chưa thể hiển thị tuyến trên bản đồ.',
            );
          }
        }),
      );
    }
  }

  Future<void> _styleHomeMap() async {
    final controller = _mapController;
    if (controller == null) return;
    await applyHomeMapPalette(
      theme: _mapTheme,
      getLayerIds: controller.getLayerIds,
      getProperties: controller.getLayerProperties,
      setPaint: (id, paint) async {
        await controller.setLayerProperties(id, paint);
      },
    );
    await hideHomeBasePoiLayers(
      getLayerIds: controller.getLayerIds,
      setVisibility: (id, visible) async {
        await controller.setLayerVisibility(id, visible);
      },
    );
  }

  void _retryMap() {
    _mapController?.onSymbolTapped.remove(_onBuildingSymbolTapped);
    _mapController = null;
    _activeRouteLine = null;
    _mapStyleReady = false;
    _markerImageAdded = false;
    _buildingsBySymbolId.clear();
    setState(() {
      _mapLoadFailed = false;
      _mapKey = UniqueKey();
    });
    _startMapLoadTimeout();
  }

  void _showComingSoon(String feature) {
    AppTopNotification.showInfo(
      context,
      '$feature sẽ được kết nối ở bước tiếp theo.',
    );
  }

  Future<void> _restoreAndRefreshLocation() async {
    await _refreshLocationPermission();
    DeviceLocation? savedLocation;
    try {
      savedLocation = await AppDependencies.locationService.readLastLocation();
    } on Object {
      // An unavailable cache must not prevent live location acquisition.
    }
    if (!mounted) return;

    if (savedLocation != null) {
      // Keep the cached point for distance labels, but don't animate to it:
      // the fresh GPS fix below is the one that should center the map.
      await _useLocation(
        savedLocation,
        updatePermission: false,
        centerMap: false,
      );
    }

    final result = await AppDependencies.locationService.getCurrentLocation(
      requestPermission: false,
      forMapCentering: true,
    );
    if (!mounted || result.status != LocationRequestStatus.success) return;

    await _useLocation(result.location!, updatePermission: true);
  }

  Future<void> _moveToCurrentArea() async {
    // Native tracking and an already known point react immediately. A new GPS
    // request must not replace the button with a blocking spinner.
    final known = _locationPermissionGranted ? _locationTarget : null;
    if (known != null) unawaited(_centerMapOn(known));
    if (_locationPermissionGranted) {
      setState(() => _followLocation = true);
    }
    if (_isLocating) return;
    setState(() => _isLocating = true);

    try {
      await _refreshLocationPermission();
      final result = await AppDependencies.locationService.getCurrentLocation(
        requestPermission: true,
        forMapCentering: true,
      );
      if (!mounted) return;

      switch (result.status) {
        case LocationRequestStatus.success:
          await _useLocation(result.location!, updatePermission: true);
        case LocationRequestStatus.serviceDisabled:
          AppTopNotification.showInfo(
            context,
            'Hãy bật dịch vụ vị trí để WayFlo xác định vị trí của bạn.',
          );
          await AppDependencies.locationService.openLocationSettings();
        case LocationRequestStatus.permissionDenied:
          AppTopNotification.showInfo(
            context,
            'Bạn cần cho phép truy cập vị trí để dùng tính năng này.',
          );
        case LocationRequestStatus.permissionDeniedForever:
          AppTopNotification.showInfo(
            context,
            'Quyền vị trí đang bị tắt. Hãy bật lại trong cài đặt ứng dụng.',
          );
          await AppDependencies.locationService.openAppSettings();
        case LocationRequestStatus.unavailable:
          if (known != null) {
            AppTopNotification.showInfo(
              context,
              'Đang dùng vị trí gần nhất. GPS sẽ cập nhật khi có tín hiệu mới.',
            );
            break;
          }
          final timestamp = _liveLocationTimestamp;
          if (timestamp != null &&
              _locationTarget != null &&
              DateTime.now().difference(timestamp) <=
                  const Duration(seconds: 30)) {
            await _centerMapOn(_locationTarget!);
            break;
          }
          AppTopNotification.showError(
            context,
            'Chưa thể lấy vị trí hiện tại. Vui lòng thử lại.',
          );
      }
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Chưa cập nhật được GPS. Kiểm tra quyền và dịch vụ vị trí.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLocating = false);
      if (mounted) unawaited(_refreshLocationPermission());
    }
  }

  Future<void> _useLocation(
    DeviceLocation location, {
    required bool updatePermission,
    bool centerMap = true,
  }) async {
    final target = LatLng(location.latitude, location.longitude);
    if (mounted) {
      setState(() {
        _locationTarget = target;
        if (updatePermission) _locationPermissionGranted = true;
      });
    }
    if (centerMap) await _centerMapOn(target);
  }

  Future<void> _chooseMapTheme() async {
    final selected = await showModalBottomSheet<HomeMapTheme>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Kiểu bản đồ',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
            ),
            for (final theme in HomeMapTheme.values)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                selected: theme == _mapTheme,
                selectedColor: WfColors.actionPrimary,
                selectedTileColor: const Color(0xFFEFF5FF),
                title: Text(
                  theme.label,
                  style: TextStyle(
                    fontWeight: theme == _mapTheme
                        ? FontWeight.w700
                        : FontWeight.w400,
                  ),
                ),
                trailing: theme == _mapTheme
                    ? const Text(
                        'Đang chọn',
                        style: TextStyle(
                          fontSize: 12,
                          color: WfColors.actionPrimary,
                        ),
                      )
                    : null,
                onTap: () => Navigator.pop(sheetContext, theme),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (!mounted || selected == null || selected == _mapTheme) return;
    setState(() => _mapTheme = selected);
    // Paint-only changes keep camera, building pins and the active route intact.
    if (_mapStyleReady) await _styleHomeMap();
  }

  Future<void> _centerMapOn(LatLng target) async {
    if (!_mapStyleReady || _mapController == null) {
      _pendingLocationCenter = target;
      return;
    }
    _pendingLocationCenter = null;
    await _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(CameraPosition(target: target, zoom: 16)),
      duration: const Duration(milliseconds: 350),
    );
  }

  void _onMapCreated(MapLibreMapController controller) {
    _mapController?.onSymbolTapped.remove(_onBuildingSymbolTapped);
    _mapController = controller;
    _mapStyleReady = false;
    _markerImageAdded = false;
    _buildingsBySymbolId.clear();
    controller.onSymbolTapped.add(_onBuildingSymbolTapped);
    final target = _locationTarget;
    if (_locationPermissionGranted && target != null) {
      unawaited(_centerMapOn(target));
    }
  }

  Future<void> _loadBuildings() async {
    if (mounted) {
      setState(() {
        _isLoadingBuildings = true;
        _buildingsLoadFailed = false;
      });
    }
    try {
      final buildings = await AppDependencies.buildingRemoteDataSource
          .getBuildings();
      if (!mounted) return;

      setState(() {
        _buildings = buildings;
        _isLoadingBuildings = false;
        _buildingsLoadFailed = false;
      });
      if (_mapStyleReady) await _renderBuildingMarkers();
    } on AppException catch (error) {
      if (mounted) {
        setState(() {
          _isLoadingBuildings = false;
          _buildingsLoadFailed = true;
        });
        AppTopNotification.showError(context, error.message);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingBuildings = false;
          _buildingsLoadFailed = true;
        });
        AppTopNotification.showError(
          context,
          'Không thể tải danh sách tòa nhà. Vui lòng thử lại.',
        );
      }
    }
  }

  Future<void> _renderBuildingMarkers() async {
    final controller = _mapController;
    if (!_mapStyleReady ||
        controller == null ||
        _buildings.isEmpty ||
        _isRenderingMarkers) {
      return;
    }

    _isRenderingMarkers = true;
    try {
      if (!_markerImageAdded) {
        await controller.addImage(
          'wayflo-building-pin',
          await _createBuildingMarkerImage(),
        );
        await controller.setSymbolIconAllowOverlap(true);
        _markerImageAdded = true;
      }

      await controller.clearSymbols();
      _buildingsBySymbolId.clear();

      final located = _buildings.where((b) => b.hasCoordinates).toList();
      final coordinateCounts = <String, int>{};
      for (final building in located) {
        final key = _coordinateKey(building);
        coordinateCounts.update(key, (count) => count + 1, ifAbsent: () => 1);
      }

      final coordinateIndexes = <String, int>{};
      final options = <SymbolOptions>[];
      final data = <Map<String, dynamic>>[];
      for (final building in located) {
        final key = _coordinateKey(building);
        final duplicateCount = coordinateCounts[key]!;
        final duplicateIndex = coordinateIndexes[key] ?? 0;
        coordinateIndexes[key] = duplicateIndex + 1;
        final horizontalOffset = duplicateCount > 1
            ? (duplicateIndex - (duplicateCount - 1) / 2) * 25.0
            : 0.0;

        options.add(
          SymbolOptions(
            geometry: LatLng(building.latitude!, building.longitude!),
            iconImage: 'wayflo-building-pin',
            iconAnchor: 'bottom',
            iconSize: 2.2,
            iconOffset: Offset(horizontalOffset, 0),
          ),
        );
        data.add({'buildingId': building.id});
      }

      final symbols = await controller.addSymbols(options, data);
      for (var index = 0; index < symbols.length; index++) {
        _buildingsBySymbolId[symbols[index].id] = located[index];
      }

      if (_locationTarget == null) await _fitBuildingsInView();
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Không thể hiển thị marker tòa nhà trên bản đồ.',
        );
      }
    } finally {
      _isRenderingMarkers = false;
    }
  }

  String _coordinateKey(BuildingModel building) =>
      '${building.latitude!.toStringAsFixed(6)},${building.longitude!.toStringAsFixed(6)}';

  void _onBuildingSymbolTapped(Symbol symbol) {
    final building = _buildingsBySymbolId[symbol.id];
    if (building == null || !mounted) return;
    setState(() {
      _selectedBuilding = building;
      _buildingExpanded = false;
    });
  }

  void _selectTab(int index) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedNavigationIndex = index;
      if (index == 3) {
        // Refresh device bookmarks when returning from a building or POI.
        _tabPages[3] = SavedPlacesPage(
          key: UniqueKey(),
          onBuilding: (building) => _selectBuildingFromSearch(building),
          onExplore: () => _selectTab(0),
        );
      } else if (index != 0) {
        _tabPages.putIfAbsent(
          index,
          () => switch (index) {
            1 => const VisitorAssistantPage(),
            2 => VisitorOffersPage(onExplore: () => _selectTab(0)),
            _ => const ProfilePage(),
          },
        );
      }
    });
  }

  Future<void> _fitBuildingsInView() async {
    final controller = _mapController;
    final located = _buildings.where((b) => b.hasCoordinates).toList();
    if (controller == null || located.isEmpty) return;

    if (located.length == 1) {
      final building = located.single;
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(building.latitude!, building.longitude!),
          15,
        ),
      );
      return;
    }

    final latitudes = located.map((building) => building.latitude!).toList();
    final longitudes = located.map((building) => building.longitude!).toList();
    await controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(latitudes.reduce(min), longitudes.reduce(min)),
          northeast: LatLng(latitudes.reduce(max), longitudes.reduce(max)),
        ),
        left: 28,
        top: 142,
        right: 28,
        bottom: 280 + MediaQuery.paddingOf(context).bottom,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final navigationHeight = 72 + MediaQuery.paddingOf(context).bottom;
    return PopScope(
      canPop: _selectedNavigationIndex == 0 && _selectedBuilding == null,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_selectedNavigationIndex != 0) {
          _selectTab(0);
        } else {
          setState(() => _selectedBuilding = null);
        }
      },
      child: DiscoveryTheme(
        child: Scaffold(
          backgroundColor: WfColors.backgroundPage,
          body: Stack(
            children: [
              Positioned.fill(
                child: Offstage(
                  offstage: _selectedNavigationIndex != 0,
                  child: TickerMode(
                    enabled: _selectedNavigationIndex == 0,
                    child: Stack(
                      children: [
                        Positioned.fill(child: _buildMap()),
                        if (_mapLoadFailed)
                          Positioned.fill(child: _buildMapError()),
                        _buildTopContent(),
                        _buildMapControls(),
                        if (_activeRouteInfo == null &&
                            _selectedBuilding == null)
                          _buildRecommendations(),
                        if (_activeRouteInfo != null)
                          _buildActiveRouteCard()
                        else if (_selectedBuilding != null)
                          BuildingDetailsSheet(
                            key: ValueKey(
                              '${_selectedBuilding!.id}:$_buildingExpanded',
                            ),
                            building: _selectedBuilding!,
                            initiallyExpanded: _buildingExpanded,
                            distanceMeters: _calculateDistanceTo(
                              _selectedBuilding!,
                            ),
                            onClose: () =>
                                setState(() => _selectedBuilding = null),
                            onStartDirections: () =>
                                _startDirectionsTo(_selectedBuilding!),
                            isRouting: _isCalculatingRoute,
                            bottomInset:
                                72 + MediaQuery.paddingOf(context).bottom,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              for (final entry in _tabPages.entries)
                Positioned.fill(
                  bottom: keyboardOpen ? 0 : navigationHeight,
                  child: Offstage(
                    offstage: _selectedNavigationIndex != entry.key,
                    child: TickerMode(
                      enabled: _selectedNavigationIndex == entry.key,
                      child: entry.value,
                    ),
                  ),
                ),
              if (!keyboardOpen) _buildBottomNavigation(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMap() {
    if (!GoongConfig.hasMaptilesKey) {
      return const _MissingMapKeyBackground();
    }

    return MapLibreMap(
      key: _mapKey,
      styleString: GoongConfig.mapStyleUrl,
      initialCameraPosition: _initialPosition,
      onMapCreated: _onMapCreated,
      onStyleLoadedCallback: _onMapStyleLoaded,
      myLocationEnabled: _locationPermissionGranted,
      locationEnginePlatforms: LocationEnginePlatforms.android(
        enableHighAccuracy: _activeRouteInfo != null,
        interval: _activeRouteInfo != null ? 1000 : 3000,
        displacement: _activeRouteInfo != null ? 0 : 5,
      ),
      onUserLocationUpdated: _onUserLocationUpdated,
      myLocationRenderMode: _locationPermissionGranted
          // Device orientation must update even while standing still.
          // GPS course/speed can remain stale or jitter while stationary.
          ? MyLocationRenderMode.compass
          : MyLocationRenderMode.normal,
      myLocationTrackingMode: _locationPermissionGranted && _followLocation
          ? MyLocationTrackingMode.tracking
          : MyLocationTrackingMode.none,
      onCameraTrackingDismissed: () {
        if (mounted && _followLocation) setState(() => _followLocation = false);
      },
      compassEnabled: false,
      rotateGesturesEnabled: false,
      tiltGesturesEnabled: false,
      attributionButtonMargins: Point(8, 120),
      attributionButtonPosition: AttributionButtonPosition.bottomLeft,
      logoViewMargins: const Point(8, 90),
    );
  }

  Widget _buildMapError() {
    return ColoredBox(
      color: AppColors.background,
      child: CustomPaint(
        painter: _MapGridPainter(),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 75),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F102A56),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Không tải được bản đồ Goong',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Vui lòng kiểm tra Maptiles Key hoặc giới hạn sử dụng key.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextButton(
                    onPressed: _retryMap,
                    child: const Text('Thử lại'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopContent() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              constraints: const BoxConstraints(minHeight: 52),
              margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1A102A56),
                    blurRadius: 18,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, color: _primary, size: 23),
                  const SizedBox(width: 9),
                  Expanded(
                    child: TextField(
                      readOnly: true,
                      onTap: _openBuildingSearch,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Tìm tòa nhà, POI, sự kiện…',
                        hintStyle: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _showComingSoon('Tìm kiếm bằng giọng nói'),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.mic_none_rounded,
                      color: WfColors.actionPrimary,
                      size: 21,
                    ),
                  ),
                  Container(width: 1, height: 22, color: AppColors.border),
                  IconButton(
                    onPressed: () => _showComingSoon('Quét mã'),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.qr_code_scanner_rounded,
                      color: WfColors.actionPrimary,
                      size: 21,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _HomeChip(
                    icon: Icons.apartment_rounded,
                    label: 'Tòa nhà 3D',
                    selected: true,
                    onTap: _fitBuildingsInView,
                  ),
                  _HomeChip(
                    icon: Icons.near_me_outlined,
                    label: 'Gần tôi',
                    onTap: _moveToCurrentArea,
                  ),
                  _HomeChip(
                    icon: Icons.event_outlined,
                    label: 'Sự kiện',
                    iconColor: WfColors.actionPrimary,
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => VisitorEventsPage(
                          buildings: _buildings,
                          live: true,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecommendations() {
    if (_buildings.isEmpty || _previewDismissed) return const SizedBox.shrink();
    final sorted = List<BuildingModel>.of(_buildings)
      ..sort(
        (a, b) => (_calculateDistanceTo(a) ?? double.infinity).compareTo(
          _calculateDistanceTo(b) ?? double.infinity,
        ),
      );
    final building = sorted.first;
    return BuildingDetailsSheet(
      key: ValueKey('home-preview:${building.id}'),
      building: building,
      distanceMeters: _calculateDistanceTo(building),
      bottomInset: 72 + MediaQuery.paddingOf(context).bottom,
      onClose: () => setState(() => _previewDismissed = true),
      onStartDirections: () => _startDirectionsTo(building),
      isRouting: _isCalculatingRoute,
    );
  }

  bool _previewDismissed = false;

  Widget _buildMapControls() {
    return Positioned(
      right: 16,
      bottom:
          (_activeRouteInfo == null &&
                  (_selectedBuilding != null ||
                      (_buildings.isNotEmpty && !_previewDismissed))
              ? 270
              : 92) +
          MediaQuery.paddingOf(context).bottom,
      child: Column(
        children: [
          if (_buildings.length > 1) ...[
            _RoundMapButton(
              icon: Icons.public_rounded,
              iconColor: _primary,
              onTap: _fitBuildingsInView,
            ),
            const SizedBox(height: 10),
          ],
          _RoundMapButton(icon: Icons.layers_rounded, onTap: _chooseMapTheme),
          const SizedBox(height: 10),
          _RoundMapButton(
            icon: Icons.my_location_rounded,
            iconColor: _primary,
            isLoading: false,
            onTap: _moveToCurrentArea,
          ),
        ],
      ),
    );
  }

  double? _calculateDistanceTo(BuildingModel building) {
    if (_locationTarget == null || !building.hasCoordinates) return null;
    const p = 0.017453292519943295;
    final a =
        0.5 -
        cos((building.latitude! - _locationTarget!.latitude) * p) / 2 +
        cos(_locationTarget!.latitude * p) *
            cos(building.latitude! * p) *
            (1 - cos((building.longitude! - _locationTarget!.longitude) * p)) /
            2;
    return 12742000 * asin(sqrt(a));
  }

  Future<void> _startDirectionsTo(BuildingModel building) async {
    if (!building.hasCoordinates) {
      AppTopNotification.showInfo(
        context,
        'Tòa nhà chưa có tọa độ vị trí để chỉ đường.',
      );
      return;
    }

    if (_isCalculatingRoute) return;
    setState(() => _isCalculatingRoute = true);

    try {
      await _clearDirections();
      final generation = _routeGeneration;
      if (!mounted || generation != _routeGeneration) return;
      final locationResult = await AppDependencies.locationService
          .getCurrentLocation(requestPermission: true, forRouting: true);
      if (!mounted || generation != _routeGeneration) return;
      if (locationResult.status != LocationRequestStatus.success ||
          locationResult.location == null) {
        final message = switch (locationResult.status) {
          LocationRequestStatus.serviceDisabled =>
            'Vui lòng bật GPS để chỉ đường từ vị trí của bạn.',
          LocationRequestStatus.permissionDenied ||
          LocationRequestStatus.permissionDeniedForever =>
            'Vui lòng cấp quyền vị trí chính xác cho WayFlo trong cài đặt.',
          _ =>
            'Chưa lấy được GPS đủ chính xác. Hãy đến nơi thoáng hơn và thử lại.',
        };
        AppTopNotification.showError(context, message);
        return;
      }
      final origin = LatLng(
        locationResult.location!.latitude,
        locationResult.location!.longitude,
      );
      setState(() {
        _locationTarget = origin;
        _locationPermissionGranted = true;
      });

      final destination = LatLng(building.latitude!, building.longitude!);

      final route = await AppDependencies.directionsService.getDirections(
        origin: origin,
        destination: destination,
      );

      if (!mounted || generation != _routeGeneration) return;

      if (route == null || route.points.isEmpty) {
        AppTopNotification.showError(
          context,
          'Không thể tìm thấy tuyến đường đến tòa nhà này.',
        );
        return;
      }

      await _drawRoute(route);
      if (!mounted || generation != _routeGeneration) return;
      setState(() {
        _activeRouteInfo = route;
        _routeDestination = building;
        _followLocation = true;
        _selectedBuilding = building;
      });
      await _centerMapOn(origin);
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Đã xảy ra lỗi khi tính toán tuyến đường.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isCalculatingRoute = false);
      }
    }
  }

  Future<void> _clearDirections() async {
    _routeGeneration++;
    _routeTracking.reset();
    _routeDestination = null;
    _isRerouting = false;
    _followLocation = false;
    final line = _activeRouteLine;
    _activeRouteLine = null;
    if (line != null && _mapController != null) {
      try {
        await _mapController!.removeLine(line);
      } catch (_) {}
    }
    if (mounted) {
      setState(() {
        _activeRouteInfo = null;
      });
    }
  }

  Future<void> _drawRoute(RouteInfo route) async {
    final controller = _mapController;
    if (!_mapStyleReady || controller == null) return;
    final generation = _routeGeneration;
    final line = await controller.addLine(
      LineOptions(
        geometry: route.points,
        lineColor: '#155BDF',
        lineWidth: 6,
        lineOpacity: 0.9,
        lineJoin: 'round',
      ),
    );
    if (!mounted ||
        generation != _routeGeneration ||
        controller != _mapController) {
      try {
        await controller.removeLine(line);
      } catch (_) {}
      return;
    }
    final previous = _activeRouteLine;
    _activeRouteLine = line;
    if (previous != null) {
      try {
        await controller.removeLine(previous);
      } catch (_) {}
    }
  }

  Future<void> _rerouteFrom(LatLng origin, BuildingModel building) async {
    final generation = _routeGeneration;
    setState(() => _isRerouting = true);
    try {
      final route = await AppDependencies.directionsService.getDirections(
        origin: origin,
        destination: LatLng(building.latitude!, building.longitude!),
      );
      if (!mounted || generation != _routeGeneration || !_foreground) return;
      if (route == null || route.points.length < 2) {
        AppTopNotification.showInfo(
          context,
          'Chưa cập nhật được tuyến. Đang giữ tuyến hiện tại.',
        );
        return;
      }
      await _drawRoute(route);
      if (mounted && generation == _routeGeneration) {
        setState(() => _activeRouteInfo = route);
      }
    } catch (_) {
      if (mounted && generation == _routeGeneration && _foreground) {
        AppTopNotification.showInfo(
          context,
          'Chưa cập nhật được tuyến. Đang giữ tuyến hiện tại.',
        );
      }
    } finally {
      if (mounted && generation == _routeGeneration) {
        setState(() => _isRerouting = false);
      }
    }
  }

  Widget _buildActiveRouteCard() {
    final route = _activeRouteInfo!;
    final building = _routeDestination;

    return Positioned(
      left: 16,
      right: 16,
      bottom: 84 + MediaQuery.paddingOf(context).bottom,
      child: Material(
        color: Colors.white,
        elevation: 10,
        shadowColor: const Color(0x33102A56),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: _isRerouting
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.navigation_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Tới ${building?.name ?? 'tòa nhà'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (route.distanceText.isNotEmpty) ...[
                          Text(
                            route.distanceText,
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        if (route.durationText.isNotEmpty) ...[
                          Container(
                            width: 4,
                            height: 4,
                            decoration: const BoxDecoration(
                              color: AppColors.textMuted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            route.durationText,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: _clearDirections,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFE53935),
                  backgroundColor: const Color(0xFFFFEBEE),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                icon: const Icon(Icons.close_rounded, size: 18),
                label: const Text(
                  'Dừng',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBottomNavigation() {
    const items = [
      AppNavItem(Icons.home_outlined, 'Bản đồ', activeIcon: Icons.home_rounded),
      AppNavItem(
        Icons.chat_bubble_outline_rounded,
        'Trợ lý',
        activeIcon: Icons.chat_bubble_rounded,
      ),
      AppNavItem(Icons.sell_outlined, 'Ưu đãi', activeIcon: Icons.sell_rounded),
      AppNavItem(
        Icons.favorite_border_rounded,
        'Đã lưu',
        activeIcon: Icons.favorite_rounded,
      ),
      AppNavItem(
        Icons.person_outline_rounded,
        'Tôi',
        activeIcon: Icons.person_rounded,
      ),
    ];

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: AppBottomNavigation(
        highlightBackground: false,
        items: items,
        selectedIndex: _selectedNavigationIndex,
        onSelected: _selectTab,
      ),
    );
  }
}

class _MissingMapKeyBackground extends StatelessWidget {
  const _MissingMapKeyBackground();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: CustomPaint(
        painter: _MapGridPainter(),
        child: const Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: 80),
            child: Text(
              'Chưa cấu hình GOONG_MAPTILES_KEY',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
        ),
      ),
    );
  }
}

Future<Uint8List> _createBuildingMarkerImage() async {
  const width = 64.0;
  const height = 82.0;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  final pin = ui.Path()
    ..moveTo(32, 79)
    ..cubicTo(25, 67, 6, 49, 6, 31)
    ..cubicTo(6, 16, 17, 5, 32, 5)
    ..cubicTo(47, 5, 58, 16, 58, 31)
    ..cubicTo(58, 49, 39, 67, 32, 79)
    ..close();

  canvas.drawShadow(pin, const ui.Color(0x55122555), 4, true);
  canvas.drawPath(pin, ui.Paint()..color = WfColors.actionPrimary);
  canvas.drawPath(
    pin,
    ui.Paint()
      ..color = Colors.white
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 2,
  );

  final buildingPaint = ui.Paint()..color = Colors.white;
  canvas.drawRRect(
    ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(22, 18, 20, 25),
      const ui.Radius.circular(2),
    ),
    buildingPaint,
  );
  final windowPaint = ui.Paint()..color = WfColors.actionPrimary;
  for (final x in [26.0, 33.0]) {
    for (final y in [23.0, 30.0, 37.0]) {
      canvas.drawRect(ui.Rect.fromLTWH(x, y, 3, 3), windowPaint);
    }
  }

  final picture = recorder.endRecording();
  final image = await picture.toImage(width.toInt(), height.toInt());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();

  if (png == null) throw StateError('Could not render building marker image.');
  return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFDDE7F4)
      ..strokeWidth = 0.7;
    for (double x = 0; x < size.width; x += 42) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += 42) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _HomeChip extends StatelessWidget {
  const _HomeChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: selected ? AppColors.surfaceSoft : Colors.white,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? const Color(0xFFBFD3FF) : AppColors.border,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 17,
                  color:
                      iconColor ??
                      (selected ? AppColors.primary : AppColors.textSecondary),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RoundMapButton extends StatelessWidget {
  const _RoundMapButton({
    required this.icon,
    required this.onTap,
    this.iconColor,
    this.isLoading = false,
  });
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 2,
      shadowColor: const Color(0x33102A56),
      child: InkWell(
        onTap: isLoading ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 48,
          height: 48,
          child: isLoading
              ? const Center(
                  child: SizedBox(
                    width: 21,
                    height: 21,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : Icon(
                  icon,
                  color: iconColor ?? const Color(0xFF415069),
                  size: 21,
                ),
        ),
      ),
    );
  }
}
