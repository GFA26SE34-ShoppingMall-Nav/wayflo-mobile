import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/features/home/presentation/widgets/home_map_toolbar.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/map_load_state.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/constants/goong_config.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/location/device_location.dart';
import 'package:wayflo_mobile/core/location/device_location_service.dart';
import 'package:wayflo_mobile/core/location/goong_directions_service.dart';
import 'package:wayflo_mobile/core/location/location_request_result.dart';
import 'package:wayflo_mobile/core/location/route_tracking.dart';
import 'package:wayflo_mobile/core/location/outdoor_guidance.dart';
import 'package:wayflo_mobile/core/widgets/outdoor_guidance_banner.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/features/visitor/presentation/saved_places_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_discovery_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/map_building_preview.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/profile_page.dart';
import 'package:wayflo_mobile/features/home/presentation/home_map_layers.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/home_recommendations_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key})
    : searchBuilding = null,
      searchQuery = null,
      previewBackLabel = null,
      startDirections = false,
      autoStartNavigation = false,
      onBuildingArrived = null,
      journeyTitle = null,
      routeLocationService = null,
      directionsService = null,
      mapBuilder = null;

  const HomePage.searchPreview({
    super.key,
    required BuildingModel building,
    required String query,
    this.mapBuilder,
  }) : searchBuilding = building,
       startDirections = false,
       autoStartNavigation = false,
       onBuildingArrived = null,
       journeyTitle = null,
       routeLocationService = null,
       directionsService = null,
       previewBackLabel = 'Về kết quả tìm kiếm',
       searchQuery = query;

  const HomePage.buildingPreview({
    super.key,
    required BuildingModel building,
    this.previewBackLabel = 'Quay lại bản đồ',
    this.mapBuilder,
    this.startDirections = false,
    this.autoStartNavigation = false,
    this.onBuildingArrived,
    this.journeyTitle,
    this.routeLocationService,
    this.directionsService,
  }) : searchBuilding = building,
       searchQuery = null;

  final BuildingModel? searchBuilding;
  final String? searchQuery;
  final String? previewBackLabel;
  final bool startDirections;
  final bool autoStartNavigation;
  final VoidCallback? onBuildingArrived;
  final String? journeyTitle;
  final DeviceLocationService? routeLocationService;
  final GoongDirectionsService? directionsService;

  /// Supplies a lightweight map surface for widget tests and visual previews.
  @visibleForTesting
  final WidgetBuilder? mapBuilder;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  static const _nearbyRadiusMeters = 30000.0;
  static const _initialPosition = CameraPosition(
    target: LatLng(10.7769, 106.7009),
    zoom: 15.2,
  );

  MapLibreMapController? _mapController;
  final Map<String, BuildingModel> _buildingsBySymbolId = {};
  List<BuildingModel> _buildings = const [];
  int _buildingPage = 0;
  bool _hasMoreBuildings = false;
  BuildingModel? _selectedBuilding;
  final Map<int, Widget> _tabPages = {};
  Line? _activeRouteLine;
  RouteInfo? _activeRouteInfo;
  BuildingModel? _routeDestination;
  final _routeTracking = RouteTracking();
  OutdoorGuidance? _guidance;
  Timer? _guidanceFreshnessTimer;
  EdgeInsets _outdoorMapInsets = EdgeInsets.zero;
  int _routeGeneration = 0;
  bool _isRerouting = false;
  bool _followLocation = false;
  bool _navigationStarted = false;
  bool _foreground = true;
  bool _isCalculatingRoute = false;
  int _selectedNavigationIndex = 0;
  Key _mapKey = UniqueKey();
  Timer? _mapLoadTimer;
  bool _mapLoadFailed = false;
  bool _locationPermissionGranted = false;
  bool _isLocating = false;
  bool _mapStyleReady = false;
  bool _markerImageAdded = false;
  bool _isRenderingMarkers = false;
  LatLng? _locationTarget;
  LatLng? _pendingLocationCenter;
  DateTime? _liveLocationTimestamp;
  bool _isLoadingBuildings = true;
  bool _buildingsLoadFailed = false;
  bool _showNearbyBuildingsOnly = false;
  bool _isLoadingNearbyBuildings = false;
  bool _handlingPreviewBack = false;
  bool _confirmingStop = false;
  bool _routeAttemptStarted = false;
  String? _routeError;
  bool get _isSearchPreview => widget.searchBuilding != null;
  bool get _inBuildingFlow =>
      _isSearchPreview || _selectedBuilding != null || _activeRouteInfo != null;
  bool get _mapBuildingSheetVisible =>
      !_isSearchPreview &&
      _selectedBuilding != null &&
      _activeRouteInfo == null &&
      !widget.startDirections;

  Future<void> _stopOutdoorRoute() async {
    if (_confirmingStop) return;
    if (!_navigationStarted) {
      await _clearDirections(updateView: !widget.startDirections);
      if (widget.startDirections && mounted) Navigator.of(context).pop();
      return;
    }
    _confirmingStop = true;
    try {
      if (await confirmStopDirections(context) && mounted) {
        final building = _routeDestination;
        // A route opened from a marker/detail returns to that same screen.
        // Do not resize its native map (by removing the route dock/app bar)
        // immediately before disposing it during the Navigator transition.
        await _clearDirections(updateView: !widget.startDirections);
        if (widget.startDirections && mounted) {
          Navigator.of(context).pop();
          return;
        }
        if (mounted && building != null) {
          await _selectBuildingFromSearch(building);
        }
      }
    } finally {
      _confirmingStop = false;
    }
  }

  Future<void> _backToSearch() async {
    if (_handlingPreviewBack) return;
    _handlingPreviewBack = true;
    try {
      if (_isCalculatingRoute) {
        await _clearDirections(updateView: !widget.startDirections);
        if (widget.startDirections && mounted) Navigator.of(context).pop();
        return;
      }
      if (_activeRouteInfo != null) {
        await _stopOutdoorRoute();
        return;
      }
      if (_isSearchPreview) {
        Navigator.of(context).pop();
      } else {
        setState(() => _selectedBuilding = null);
      }
    } finally {
      _handlingPreviewBack = false;
    }
  }

  Future<void> _selectBuildingFromSearch(BuildingModel building) async {
    if (_activeRouteInfo != null || _activeRouteLine != null) {
      await _clearDirections();
    }
    if (!mounted) return;

    setState(() {
      _selectedNavigationIndex = 0;
      _selectedBuilding = null;
    });
    await _openBuildingDetails(building, backLabel: 'Quay lại bản đồ');
  }

  Future<void> _openBuildingSearch() async {
    final building = await Navigator.of(context).push<BuildingModel>(
      PageRouteBuilder<BuildingModel>(
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (context, animation, secondaryAnimation) =>
            BuildingSearchPage(
              initialBuildings: _buildings,
              hasMoreBuildings: _hasMoreBuildings,
              nextBuildingPage: _buildingPage + 1,
              isLoading: _isLoadingBuildings,
              hasLoadError: _buildingsLoadFailed,
              distanceForBuilding: _calculateDistanceTo,
              onOpenBuilding: (building, query) => _openBuildingDetails(
                building,
                backLabel: 'Về kết quả tìm kiếm',
              ),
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
    if (_isSearchPreview) {
      _selectedBuilding = widget.searchBuilding;
      _buildings = [widget.searchBuilding!];
      _isLoadingBuildings = false;
    }
    _startMapLoadTimeout();
    if (!_isSearchPreview) unawaited(_loadBuildings());
    if (widget.startDirections) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _routeAttemptStarted = true;
        unawaited(_startDirectionsTo(widget.searchBuilding!));
      });
    } else {
      unawaited(_restoreAndRefreshLocation());
    }
  }

  @override
  void reassemble() {
    super.reassemble();
    if (_mapStyleReady) unawaited(_styleHomeMap());
  }

  @override
  void dispose() {
    _guidanceFreshnessTimer?.cancel();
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
    _guidance?.suspend();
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
    if (mounted && _foreground && _guidance != null) {
      setState(
        () => _guidance!.update(
          position: location.position,
          accuracy: accuracy ?? double.infinity,
          timestamp: location.timestamp,
          now: DateTime.now(),
        ),
      );
    }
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
    if (firstLiveFix &&
        !_markerCameraFocused &&
        _selectedBuilding == null &&
        _activeRouteInfo == null) {
      unawaited(_centerMapOn(location.position));
    }
    final route = _activeRouteInfo;
    final destination = _routeDestination;
    if (_navigationStarted &&
        route != null &&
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
        _drawRoute(route)
            .then(
              (_) => _followLocation && _locationTarget != null
                  ? _centerMapOn(_locationTarget!)
                  : _fitOutdoorRoute(route),
            )
            .catchError((Object error) {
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
    // Preserve Goong's original paint expressions and zoom-dependent colors.
    // Only POI visibility is filtered; WayFlo markers/routes are separate layers.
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

    await _useLocation(
      result.location!,
      updatePermission: true,
      centerMap: !_isSearchPreview,
    );
  }

  Future<void> _moveToCurrentArea({bool showNearby = false}) async {
    // Native tracking and an already known point react immediately. A new GPS
    // request must not replace the button with a blocking spinner.
    final known = _locationTarget;
    if (known != null) {
      if (showNearby) {
        unawaited(_showNearbyBuildings(loadRemaining: false));
      } else {
        unawaited(_centerMapOn(known));
      }
    }
    if (_locationPermissionGranted) {
      setState(() => _followLocation = !showNearby);
    }
    if (_isLocating) return;
    _isLocating = true;

    try {
      await _refreshLocationPermission();
      final result = await AppDependencies.locationService.getCurrentLocation(
        requestPermission: true,
        forMapCentering: true,
      );
      if (!mounted) return;

      switch (result.status) {
        case LocationRequestStatus.success:
          await _useLocation(
            result.location!,
            updatePermission: true,
            centerMap: !showNearby,
          );
          if (showNearby) {
            await _showNearbyBuildings(loadRemaining: false);
            unawaited(_refreshNearbyBuildings());
          }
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
            if (showNearby) {
              await _showNearbyBuildings(loadRemaining: true);
            } else {
              await _centerMapOn(known);
              if (!mounted) return;
              AppTopNotification.showInfo(
                context,
                'Đang dùng vị trí gần nhất. GPS sẽ cập nhật khi có tín hiệu mới.',
              );
            }
            break;
          }
          final timestamp = _liveLocationTimestamp;
          if (timestamp != null &&
              _locationTarget != null &&
              DateTime.now().difference(timestamp) <=
                  const Duration(seconds: 30)) {
            if (showNearby) {
              await _showNearbyBuildings(loadRemaining: true);
            } else {
              await _centerMapOn(_locationTarget!);
            }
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
      _isLocating = false;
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

  Future<void> _centerMapOn(LatLng target) async {
    if (!_mapStyleReady || _mapController == null) {
      _pendingLocationCenter = target;
      return;
    }
    _pendingLocationCenter = null;
    if (_activeRouteInfo != null) await _applyOutdoorMapInsets();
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
    // The native renderer otherwise follows the display refresh rate (often
    // 90/120 Hz), which is unnecessary for a navigation map and heats devices.
    unawaited(controller.setMaximumFps(30));
    final target = _locationTarget;
    if (_locationPermissionGranted && target != null && !_isSearchPreview) {
      unawaited(_centerMapOn(target));
    }
  }

  Future<void> _loadBuildings({bool next = false}) async {
    if (next && _isLoadingBuildings) return;
    if (mounted) {
      setState(() {
        _isLoadingBuildings = true;
        _buildingsLoadFailed = false;
      });
    }
    try {
      final page = next ? _buildingPage + 1 : 0;
      final result = await AppDependencies.buildingRemoteDataSource
          .getBuildingsPage(page: page);
      if (!mounted) return;

      setState(() {
        _buildings = {
          for (final b in [if (next) ..._buildings, ...result.items]) b.id: b,
        }.values.toList();
        _buildingPage = page;
        _hasMoreBuildings = result.hasMore;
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

  List<BuildingModel> get _visibleBuildings {
    final origin = _locationTarget;
    if (!_showNearbyBuildingsOnly || origin == null) return _buildings;
    return _buildings
        .where(
          (building) =>
              building.hasCoordinates &&
              _distanceMeters(origin, building) <= _nearbyRadiusMeters,
        )
        .toList(growable: false);
  }

  Future<void> _loadAllBuildingsForNearby() async {
    if (!_hasMoreBuildings || _isLoadingNearbyBuildings) return;
    setState(() => _isLoadingNearbyBuildings = true);
    try {
      final all = await AppDependencies.buildingRemoteDataSource.getBuildings();
      if (!mounted) return;
      setState(() {
        _buildings = {
          for (final building in [..._buildings, ...all]) building.id: building,
        }.values.toList();
        _hasMoreBuildings = false;
      });
    } on AppException catch (error) {
      if (mounted) AppTopNotification.showError(context, error.message);
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Chưa tải đủ danh sách tòa nhà. Đang hiển thị dữ liệu hiện có.',
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingNearbyBuildings = false);
    }
  }

  Future<void> _showNearbyBuildings({required bool loadRemaining}) async {
    final origin = _locationTarget;
    if (origin == null) return;
    setState(() {
      _showNearbyBuildingsOnly = true;
      _followLocation = false;
      _selectedBuilding = null;
    });
    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(origin, 9.8),
      duration: const Duration(milliseconds: 260),
    );
    if (_mapStyleReady) await _renderBuildingMarkers();
    if (loadRemaining) await _refreshNearbyBuildings();
  }

  Future<void> _refreshNearbyBuildings() async {
    await _loadAllBuildingsForNearby();
    if (!mounted || !_showNearbyBuildingsOnly) return;
    if (_mapStyleReady) await _renderBuildingMarkers();
    if (!mounted || _visibleBuildings.isNotEmpty) return;
    AppTopNotification.showInfo(
      context,
      'Không có tòa nhà WayFlo nào ở gần bạn.',
    );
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
        await controller.addImage(
          'wayflo-destination-pin',
          await _createDestinationMarkerImage(),
        );
        await controller.setSymbolIconAllowOverlap(true);
        _markerImageAdded = true;
      }

      await controller.clearSymbols();
      _buildingsBySymbolId.clear();

      final located = _visibleBuildings.where((b) => b.hasCoordinates).toList();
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
            iconImage: building.id == _routeDestination?.id
                ? 'wayflo-destination-pin'
                : 'wayflo-building-pin',
            iconAnchor: building.id == _routeDestination?.id
                ? 'center'
                : 'bottom',
            iconSize: building.id == _routeDestination?.id ? 1.7 : 2.2,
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
    if (_activeRouteInfo != null ||
        _isSearchPreview ||
        _buildingDetailsOpen ||
        _focusingBuildingMarker) {
      return;
    }
    final building = _buildingsBySymbolId[symbol.id];
    if (building == null || !mounted) return;
    unawaited(_focusMarkerAndShowDetails(building));
  }

  bool _buildingDetailsOpen = false;
  bool _focusingBuildingMarker = false;
  bool _markerCameraFocused = false;

  Future<void> _focusMarkerAndShowDetails(BuildingModel building) async {
    _focusingBuildingMarker = true;
    try {
      final controller = _mapController;
      if (controller != null && _mapStyleReady && building.hasCoordinates) {
        final camera = controller.cameraPosition;
        _markerCameraFocused = true;
        try {
          final insets = _markerMapInsets(MediaQuery.sizeOf(context).height);
          _outdoorMapInsets = insets;
          await controller.updateContentInsets(insets);
          await Future.wait([
            controller.animateCamera(
              CameraUpdate.newCameraPosition(
                CameraPosition(
                  target: LatLng(building.latitude!, building.longitude!),
                  zoom: max(camera?.zoom ?? 0.0, 17.0),
                  bearing: camera?.bearing ?? 0,
                  tilt: camera?.tilt ?? 0,
                ),
              ),
              duration: const Duration(milliseconds: 450),
            ),
            Future<void>.delayed(const Duration(milliseconds: 450)),
          ]);
        } catch (_) {
          _markerCameraFocused = false;
          // A camera failure must not prevent opening the selected building.
        }
      }
      if (mounted) setState(() => _selectedBuilding = building);
    } finally {
      _focusingBuildingMarker = false;
    }
  }

  EdgeInsets _markerMapInsets(double height) => EdgeInsets.only(
    top: MediaQuery.paddingOf(context).top + 128,
    bottom: min(buildingPreviewRestingHeight(context), height * .60),
  );

  Future<void> _openBuildingDetails(
    BuildingModel building, {
    String backLabel = 'Quay lại bản đồ',
  }) async {
    if (_buildingDetailsOpen) return;
    _buildingDetailsOpen = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => BuildingDetailsPage(
            building: building,
            distanceMeters: _calculateDistanceTo(building),
            backLabel: backLabel,
            onStartDirections: () => _openOutdoorRoute(building),
            onStartNavigation: () =>
                _openOutdoorRoute(building, autoStart: true),
          ),
        ),
      );
    } finally {
      _buildingDetailsOpen = false;
    }
  }

  Future<void> _openOutdoorRoute(
    BuildingModel building, {
    bool autoStart = false,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => HomePage.buildingPreview(
        building: building,
        startDirections: true,
        autoStartNavigation: autoStart,
        previewBackLabel: 'Quay lại chi tiết',
      ),
    ),
  );

  void _selectTab(int index) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedNavigationIndex = index;
      if (index != 0) {
        _tabPages.putIfAbsent(
          index,
          () => switch (index) {
            1 => VisitorAssistantPage(buildingId: () => _selectedBuilding?.id),
            2 => const HomeRecommendationsPage(),
            3 => SavedPlacesPage(
              onBuilding: (building) =>
                  _openBuildingDetails(building, backLabel: 'Quay lại đã lưu'),
              onExplore: () => _selectTab(0),
            ),
            _ => const ProfilePage(),
          },
        );
      }
    });
  }

  Future<void> _fitBuildingsInView() async {
    final controller = _mapController;
    final located = _visibleBuildings.where((b) => b.hasCoordinates).toList();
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
    final navigationHeight =
        visitorTabBarHeight(context) + MediaQuery.paddingOf(context).bottom;
    return PopScope(
      canPop:
          !_inBuildingFlow &&
          _selectedNavigationIndex == 0 &&
          _selectedBuilding == null,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_inBuildingFlow) {
          unawaited(_backToSearch());
          return;
        }
        if (_selectedNavigationIndex != 0) {
          _selectTab(0);
        } else {
          setState(() => _selectedBuilding = null);
        }
      },
      child: DashVisitorTheme(
        child: Scaffold(
          backgroundColor: _selectedNavigationIndex == 0
              ? WfDashColors.background
              : WayFloTokens.transparent,
          appBar:
              !_navigationStarted &&
                  (_activeRouteInfo != null ||
                      widget.startDirections ||
                      _isSearchPreview)
              ? MapFlowAppBar(
                  height: MapFlowAppBar.heightFor(context),
                  title: _activeRouteInfo != null || widget.startDirections
                      ? 'Chỉ đường'
                      : 'Tòa nhà',
                  subtitle:
                      widget.journeyTitle ??
                      _routeDestination?.name ??
                      _selectedBuilding?.name,
                  backLabel: _activeRouteInfo != null && !widget.startDirections
                      ? 'Quay lại tòa nhà'
                      : _isSearchPreview
                      ? widget.previewBackLabel!
                      : 'Quay lại bản đồ',
                  onBack: _backToSearch,
                )
              : null,
          body: Stack(
            children: [
              Positioned.fill(
                child: Offstage(
                  offstage: _selectedNavigationIndex != 0,
                  child: TickerMode(
                    enabled: _selectedNavigationIndex == 0,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: LayoutBuilder(
                            builder: (context, box) {
                              // Center the building in the visible map, not behind
                              // the persistent sheet covering the lower viewport.
                              _scheduleOutdoorMapInsets(
                                _activeRouteInfo == null
                                    ? _mapBuildingSheetVisible
                                          ? _markerMapInsets(box.maxHeight)
                                          : EdgeInsets.zero
                                    : EdgeInsets.fromLTRB(
                                        box.maxWidth > box.maxHeight
                                            ? min(384, box.maxWidth * .6)
                                            : 12,
                                        MediaQuery.paddingOf(context).top +
                                            12 +
                                            (box.maxWidth > box.maxHeight
                                                ? 0
                                                : _navigationStarted
                                                ? outdoorBannerHeight(
                                                    context,
                                                    box.maxHeight,
                                                  )
                                                : 126),
                                        box.maxWidth > box.maxHeight ? 80 : 12,
                                        _outdoorPanelHeight(
                                              context,
                                              box.maxHeight,
                                            ) +
                                            8,
                                      ),
                              );
                              return Padding(
                                padding: EdgeInsets.only(bottom: 0),
                                child: _buildMap(),
                              );
                            },
                          ),
                        ),
                        if (_mapLoadFailed)
                          Positioned.fill(child: _buildMapError()),
                        if (!_isSearchPreview &&
                            _activeRouteInfo == null &&
                            !widget.startDirections)
                          _buildTopContent(),
                        if (!_mapBuildingSheetVisible) _buildMapControls(),
                        if (_mapBuildingSheetVisible)
                          Positioned.fill(
                            child: BuildingDetailsSheet(
                              key: ValueKey(
                                'map-building-sheet:${_selectedBuilding!.id}',
                              ),
                              building: _selectedBuilding!,
                              distanceMeters: _calculateDistanceTo(
                                _selectedBuilding!,
                              ),
                              onStartDirections: () =>
                                  _openOutdoorRoute(_selectedBuilding!),
                              onStartNavigation: () => _openOutdoorRoute(
                                _selectedBuilding!,
                                autoStart: true,
                              ),
                              onClose: () =>
                                  setState(() => _selectedBuilding = null),
                            ),
                          ),
                        if (_activeRouteInfo != null)
                          Positioned.fill(
                            child: LayoutBuilder(
                              builder: (context, box) => Padding(
                                padding: EdgeInsets.fromLTRB(
                                  24,
                                  MediaQuery.paddingOf(context).top + 12,
                                  box.maxWidth > box.maxHeight
                                      ? max(88, box.maxWidth - 372)
                                      : 24,
                                  0,
                                ),
                                child: Align(
                                  alignment: Alignment.topLeft,
                                  child: SizedBox(
                                    width: double.infinity,
                                    height: _navigationStarted
                                        ? outdoorBannerHeight(
                                            context,
                                            box.maxHeight,
                                          )
                                        : 118,
                                    child: _navigationStarted
                                        ? OutdoorGuidanceBanner(
                                            guidance: _guidance,
                                            destination:
                                                _routeDestination?.name ??
                                                'Tòa nhà',
                                            rerouting: _isRerouting,
                                            onBack: _backToSearch,
                                            backLabel: widget.startDirections
                                                ? widget.previewBackLabel ??
                                                      'Quay lại chi tiết'
                                                : 'Quay lại tòa nhà',
                                          )
                                        : _buildRoutePreviewBanner(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        if (_activeRouteInfo != null)
                          _buildActiveRouteCard()
                        else if (widget.startDirections)
                          Positioned.fill(
                            child: MapLoadState(
                              title:
                                  _isCalculatingRoute || !_routeAttemptStarted
                                  ? 'Đang tìm đường đến tòa nhà'
                                  : 'Chưa thể tạo lộ trình',
                              message:
                                  _isCalculatingRoute || !_routeAttemptStarted
                                  ? 'Đang lấy vị trí và tính tuyến đường…'
                                  : _routeError ??
                                        'Vui lòng kiểm tra GPS hoặc kết nối rồi thử lại.',
                              icon: _isCalculatingRoute || !_routeAttemptStarted
                                  ? null
                                  : Icons.route_outlined,
                              onRetry: _isCalculatingRoute
                                  ? null
                                  : () => _startDirectionsTo(
                                      widget.searchBuilding!,
                                    ),
                            ),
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
              if (!keyboardOpen &&
                  _activeRouteInfo == null &&
                  !_mapBuildingSheetVisible)
                _buildBottomNavigation(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMap() {
    if (widget.mapBuilder != null) return widget.mapBuilder!(context);
    if (!GoongConfig.hasMaptilesKey) {
      return const _MissingMapKeyBackground();
    }

    return MapLibreMap(
      key: _mapKey,
      styleString: GoongConfig.mapStyleUrl,
      initialCameraPosition:
          _isSearchPreview && widget.searchBuilding!.hasCoordinates
          ? CameraPosition(
              target: LatLng(
                widget.searchBuilding!.latitude!,
                widget.searchBuilding!.longitude!,
              ),
              zoom: 17,
            )
          : _initialPosition,
      onMapCreated: _onMapCreated,
      onStyleLoadedCallback: _onMapStyleLoaded,
      myLocationEnabled: _locationPermissionGranted,
      locationEnginePlatforms: LocationEnginePlatforms.android(
        enableHighAccuracy: _navigationStarted,
        interval: _navigationStarted ? 1000 : 3000,
        displacement: _navigationStarted ? 0 : 5,
      ),
      onUserLocationUpdated: _onUserLocationUpdated,
      myLocationRenderMode: _locationPermissionGranted
          // Avoid a continuous compass-sensor redraw while the map is idle.
          // Navigation enables heading updates only when they are useful.
          ? (_navigationStarted
                ? MyLocationRenderMode.compass
                : MyLocationRenderMode.normal)
          : MyLocationRenderMode.normal,
      myLocationTrackingMode: _locationPermissionGranted && _followLocation
          ? (_activeRouteInfo != null
                ? MyLocationTrackingMode.trackingGps
                : MyLocationTrackingMode.tracking)
          : MyLocationTrackingMode.none,
      onCameraTrackingDismissed: () {
        if (mounted && _followLocation) setState(() => _followLocation = false);
      },
      compassEnabled: false,
      rotateGesturesEnabled: _navigationStarted,
      tiltGesturesEnabled: false,
      attributionButtonMargins: Point(8, 120),
      attributionButtonPosition: AttributionButtonPosition.bottomLeft,
      // Keep the native info glyph hidden on the visitor map.
      attributionButtonColor: WayFloTokens.transparent,
      logoViewMargins: const Point(8, 90),
    );
  }

  Widget _buildMapError() {
    return ColoredBox(
      color: WfDashColors.background,
      child: CustomPaint(
        painter: _MapGridPainter(),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 75),
            child: WayFloCard(
              child: WayFloStateView(
                tone: WayFloStateTone.error,
                title: 'Chưa thể tải bản đồ',
                message:
                    'Kiểm tra kết nối rồi thử lại. Nếu lỗi tiếp diễn, hãy liên hệ quản trị.',
                actionLabel: 'Thử lại',
                onAction: _retryMap,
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
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          HomeMapToolbar(
            onSearch: _openBuildingSearch,
            onVoice: () => _showComingSoon('Tìm kiếm bằng giọng nói'),
            onNearby: () => _moveToCurrentArea(showNearby: true),
            onEvents: () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) =>
                    VisitorEventsPage(buildings: _buildings, live: true),
              ),
            ),
            onOffers: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (context) => VisitorOffersPage(
                  onExplore: () => Navigator.of(context).pop(),
                  live: true,
                ),
              ),
            ),
          ),
          if (_hasMoreBuildings && !_isSearchPreview)
            WayFloButton(
              label: _isLoadingBuildings ? 'Đang tải…' : 'Tải thêm tòa nhà',
              icon: Icons.add_location_alt_outlined,
              tone: WayFloButtonTone.secondary,
              compact: true,
              expand: false,
              loading: _isLoadingBuildings,
              onPressed: _isLoadingBuildings
                  ? null
                  : () => _loadBuildings(next: true),
            ),
        ],
      ),
    );
  }

  Widget _buildMapControls() {
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, box) {
          final bottom = _activeRouteInfo != null
              ? _outdoorPanelHeight(context, box.maxHeight) + 16
              : 100 + MediaQuery.paddingOf(context).bottom;
          return Stack(
            children: [
              Positioned(
                right: 16,
                top: _activeRouteInfo != null && box.maxWidth > box.maxHeight
                    ? MediaQuery.paddingOf(context).top + 12
                    : null,
                bottom: _activeRouteInfo != null && box.maxWidth > box.maxHeight
                    ? null
                    : bottom,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_activeRouteInfo != null) ...[
                      WayFloMapControl(
                        icon: Icons.route_rounded,
                        label: 'Xem toàn tuyến',
                        onPressed: () {
                          setState(() => _followLocation = false);
                          unawaited(_fitOutdoorRoute(_activeRouteInfo!));
                        },
                      ),
                      const SizedBox(height: 10),
                    ],
                    WayFloMapControl(
                      icon: Icons.my_location_rounded,
                      label: 'Cập nhật vị trí của tôi',
                      circular: _activeRouteInfo == null,
                      selected: _followLocation,
                      onPressed: _moveToCurrentArea,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  double? _calculateDistanceTo(BuildingModel building) {
    if (_locationTarget == null || !building.hasCoordinates) return null;
    return _distanceMeters(_locationTarget!, building);
  }

  double _distanceMeters(LatLng origin, BuildingModel building) {
    const p = 0.017453292519943295;
    final a =
        0.5 -
        cos((building.latitude! - origin.latitude) * p) / 2 +
        cos(origin.latitude * p) *
            cos(building.latitude! * p) *
            (1 - cos((building.longitude! - origin.longitude) * p)) /
            2;
    return 12742000 * asin(sqrt(a));
  }

  void _showDirectionsError(String message) {
    if (!mounted) return;
    setState(() => _routeError = message);
    if (!widget.startDirections) AppTopNotification.showError(context, message);
  }

  Future<void> _startDirectionsTo(
    BuildingModel building, {
    bool autoStart = false,
  }) async {
    if (!building.hasCoordinates) {
      _showDirectionsError('Tòa nhà chưa có tọa độ vị trí để chỉ đường.');
      return;
    }

    if (_isCalculatingRoute) return;
    setState(() {
      _isCalculatingRoute = true;
      _routeError = null;
    });
    var generation = _routeGeneration;

    try {
      await _clearDirections(resetCalculating: false);
      generation = _routeGeneration;
      if (!mounted || generation != _routeGeneration) return;
      final locationResult =
          await (widget.routeLocationService ?? AppDependencies.locationService)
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
        _showDirectionsError(message);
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

      final route =
          await (widget.directionsService ?? AppDependencies.directionsService)
              .getDirections(origin: origin, destination: destination);

      if (!mounted || generation != _routeGeneration) return;

      if (route == null || route.points.isEmpty) {
        _showDirectionsError('Không thể tìm thấy tuyến đường đến tòa nhà này.');
        return;
      }

      await _drawRoute(route);
      if (!mounted || generation != _routeGeneration) return;
      final startImmediately = autoStart || widget.autoStartNavigation;
      setState(() {
        _activeRouteInfo = route;
        _routeDestination = building;
        _navigationStarted = startImmediately;
        _followLocation = startImmediately;
        _selectedBuilding = building;
      });
      await _renderBuildingMarkers();
      if (startImmediately) _setGuidance(route);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && generation == _routeGeneration) {
          unawaited(
            startImmediately ? _centerMapOn(origin) : _fitOutdoorRoute(route),
          );
        }
      });
    } catch (_) {
      if (mounted && generation == _routeGeneration) {
        _showDirectionsError('Đã xảy ra lỗi khi tính toán tuyến đường.');
      }
    } finally {
      if (mounted && generation == _routeGeneration) {
        setState(() => _isCalculatingRoute = false);
      }
    }
  }

  Future<void> _clearDirections({
    bool resetCalculating = true,
    bool updateView = true,
  }) async {
    _routeGeneration++;
    _routeTracking.reset();
    _guidanceFreshnessTimer?.cancel();
    _guidanceFreshnessTimer = null;
    _guidance = null;
    _outdoorMapInsets = EdgeInsets.zero;
    if (updateView) unawaited(_applyOutdoorMapInsets());
    _routeDestination = null;
    _isRerouting = false;
    _followLocation = false;
    _navigationStarted = false;
    final line = _activeRouteLine;
    _activeRouteLine = null;
    if (line != null && _mapController != null) {
      try {
        await _mapController!.removeLine(line);
      } catch (_) {}
    }
    if (mounted && updateView) {
      setState(() {
        _activeRouteInfo = null;
        if (resetCalculating) _isCalculatingRoute = false;
      });
      unawaited(_renderBuildingMarkers());
    }
  }

  Future<void> _fitOutdoorRoute(RouteInfo route) async {
    final controller = _mapController;
    if (controller == null || !_mapStyleReady || route.points.isEmpty) return;
    await _applyOutdoorMapInsets();
    final lat = route.points.map((p) => p.latitude);
    final lng = route.points.map((p) => p.longitude);
    try {
      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(lat.reduce(min), lng.reduce(min)),
            northeast: LatLng(lat.reduce(max), lng.reduce(max)),
          ),
          left: 36,
          right: 36,
          top: 36,
          bottom: 36,
        ),
        duration: const Duration(milliseconds: 350),
      );
    } catch (_) {
      // Camera failure must not discard a valid route or hide the stop action.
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
        setState(() {
          _activeRouteInfo = route;
          _setGuidance(route);
        });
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

  double _outdoorPanelHeight(BuildContext context, double available) =>
      widget.onBuildingArrived == null
      ? outdoorRoutePanelHeight(context, available)
      : available * .42;

  Widget _buildActiveRouteCard() {
    final route = _activeRouteInfo!;
    final progress = _guidance?.progress;
    final fresh =
        _guidance?.state == OutdoorFixState.tracking ||
        _guidance?.state == OutdoorFixState.arrived;
    if (widget.onBuildingArrived != null) {
      final arrived = _guidance?.state == OutdoorFixState.arrived;
      return Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Material(
          color: WayFloTokens.bgPrimary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          child: SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .42,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: WayFloTokens.separatorOpaque,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    Text(
                      arrived
                          ? 'Bạn đã đến ${_routeDestination?.name ?? 'tòa nhà'}'
                          : _routeDestination?.name ?? 'Đến trung tâm',
                      style: const TextStyle(
                        fontSize: WayFloTypography.title2Size,
                        fontWeight: WayFloTypography.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.journeyTitle ?? '',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      fresh && progress != null
                          ? '${outdoorDistance(progress.remainingMeters)} · ${outdoorDuration(progress.remainingSeconds)}'
                          : '${route.distanceText} · ${route.durationText}',
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () async {
                        if (!arrived) {
                          final yes = await showDialog<bool>(
                            context: context,
                            builder: (c) => AlertDialog(
                              title: const Text('Bạn đã đến tòa nhà?'),
                              content: const Text(
                                'Chỉ tiếp tục khi bạn đã ở tòa nhà. Vị trí trong nhà sẽ được chọn riêng ở bước tiếp theo.',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(c, false),
                                  child: const Text('Chưa đến nơi'),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(c, true),
                                  child: const Text('Tôi đã đến'),
                                ),
                              ],
                            ),
                          );
                          if (yes != true || !mounted) return;
                        }
                        widget.onBuildingArrived?.call();
                      },
                      child: const Text('Đã đến trung tâm'),
                    ),
                    TextButton(
                      onPressed: _stopOutdoorRoute,
                      child: const Text('Dừng'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, box) => Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: double.infinity,
            height: outdoorRoutePanelHeight(context, box.maxHeight),
            child: OutdoorRoutePanel(
              destination: _routeDestination?.name ?? 'Tòa nhà',
              distance: progress != null && fresh
                  ? outdoorDistance(progress.remainingMeters)
                  : route.distanceText,
              duration: progress != null && fresh
                  ? outdoorDuration(progress.remainingSeconds)
                  : route.durationText,
              status: !_navigationStarted
                  ? 'Xem trước tuyến đường'
                  : progress != null && fresh
                  ? 'Thời gian ước tính'
                  : 'Đang chờ vị trí chính xác',
              remaining: progress != null && fresh,
              rerouting: _isRerouting,
              onStart: _navigationStarted ? null : _beginOutdoorNavigation,
              arrival: _navigationStarted
                  ? _arrivalTime(route.durationSeconds)
                  : null,
              onStop: _stopOutdoorRoute,
            ),
          ),
        ),
      ),
    );
  }

  void _setGuidance(RouteInfo route) {
    _guidance = OutdoorGuidance(route);
    _guidanceFreshnessTimer?.cancel();
    _guidanceFreshnessTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_foreground || _guidance == null) return;
      final previous = _guidance!.state;
      _guidance!.expire(DateTime.now());
      if (previous != _guidance!.state) setState(() {});
    });
  }

  String _arrivalTime(int remainingSeconds) {
    final arrival = DateTime.now().add(Duration(seconds: remainingSeconds));
    return 'Đến lúc ${arrival.hour.toString().padLeft(2, '0')}:${arrival.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildRoutePreviewBanner() => Material(
    key: const ValueKey('outdoor-route-preview-header'),
    color: WayFloTokens.bgPrimary,
    elevation: 2,
    shadowColor: WayFloTokens.shadowFloating,
    borderRadius: BorderRadius.circular(18),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 3),
            child: Column(
              children: [
                Icon(
                  Icons.my_location_rounded,
                  color: WayFloTokens.actionBlue,
                  size: 19,
                ),
                SizedBox(height: 4),
                SizedBox(
                  height: 22,
                  child: VerticalDivider(
                    width: 1,
                    thickness: 1.5,
                    color: WayFloTokens.lightAccent,
                  ),
                ),
                SizedBox(height: 4),
                Icon(
                  Icons.location_on_rounded,
                  color: WayFloTokens.destructive,
                  size: 21,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Vị trí của bạn',
                  style: TextStyle(
                    fontSize: WayFloTypography.calloutSize,
                    fontWeight: WayFloTypography.semibold,
                  ),
                ),
                const Divider(height: 25, color: WayFloTokens.surfaceBorder),
                Text(
                  _routeDestination?.name ?? 'Tòa nhà',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: WayFloTypography.calloutSize,
                    fontWeight: WayFloTypography.semibold,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Đổi điểm đi và điểm đến',
            onPressed: () => _showComingSoon('Đổi điểm đi và điểm đến'),
            icon: const Icon(Icons.swap_vert_rounded),
            style: IconButton.styleFrom(
              backgroundColor: WayFloTokens.bgSecondary,
            ),
          ),
        ],
      ),
    ),
  );

  void _beginOutdoorNavigation() {
    final route = _activeRouteInfo;
    if (route == null || _navigationStarted) return;
    setState(() {
      _navigationStarted = true;
      _followLocation = true;
      _setGuidance(route);
    });
    final location = _locationTarget;
    if (location != null) unawaited(_centerMapOn(location));
  }

  void _scheduleOutdoorMapInsets(EdgeInsets insets) {
    if (_outdoorMapInsets == insets) return;
    _outdoorMapInsets = insets;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_applyOutdoorMapInsets());
    });
  }

  Future<void> _applyOutdoorMapInsets() async {
    final controller = _mapController;
    if (controller == null || !_mapStyleReady) return;
    try {
      // Keep map tiles edge-to-edge, but camera targets in the unobscured area.
      await controller.updateContentInsets(_outdoorMapInsets);
    } catch (_) {
      // A platform camera failure must not remove GPS instructions or Back.
    }
  }

  Widget _buildBottomNavigation() {
    const items = [
      AppNavItem(Icons.map_outlined, 'Bản đồ', activeIcon: Icons.map_rounded),
      AppNavItem(
        Icons.auto_awesome_outlined,
        'Trợ lý',
        activeIcon: Icons.auto_awesome_rounded,
      ),
      AppNavItem(
        Icons.explore_outlined,
        'Dành cho bạn',
        activeIcon: Icons.explore_rounded,
      ),
      AppNavItem(
        Icons.bookmark_border_rounded,
        'Đã lưu',
        activeIcon: Icons.bookmark_rounded,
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
        visitorStyle: true,
        highlightBackground: true,
        mapStyle: true,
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
      color: WfDashColors.background,
      child: CustomPaint(
        painter: _MapGridPainter(),
        child: const Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: 80),
            child: Text(
              'Chưa cấu hình GOONG_MAPTILES_KEY',
              style: MapText.caption(color: WfDashColors.textSecondary),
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
  final circle = ui.Path()..addOval(const ui.Rect.fromLTWH(7, 8, 50, 50));
  canvas.drawShadow(circle, WayFloTokens.shadowFloating, 4, true);
  canvas.drawPath(circle, ui.Paint()..color = WayFloTokens.bgPrimary);
  final blue = ui.Paint()..color = WfDashColors.primary;
  canvas.drawRRect(
    ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(21, 29, 22, 22),
      const ui.Radius.circular(4),
    ),
    blue,
  );
  canvas.drawArc(
    const ui.Rect.fromLTWH(26, 20, 12, 19),
    pi,
    pi,
    false,
    ui.Paint()
      ..color = WfDashColors.primary
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 3,
  );

  final picture = recorder.endRecording();
  final image = await picture.toImage(width.toInt(), height.toInt());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();

  if (png == null) throw StateError('Could not render building marker image.');
  return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
}

Future<Uint8List> _createDestinationMarkerImage() async {
  const size = 72.0;
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  const center = ui.Offset(size / 2, size / 2);
  canvas.drawCircle(center, 32, ui.Paint()..color = WayFloTokens.accentOverlay);
  canvas.drawCircle(center, 24, ui.Paint()..color = WayFloTokens.accentOverlay);
  final shadow = ui.Path()
    ..addOval(ui.Rect.fromCircle(center: center, radius: 15));
  canvas.drawShadow(shadow, WayFloTokens.accentOverlay, 4, true);
  canvas.drawCircle(center, 15, ui.Paint()..color = WayFloTokens.bgPrimary);
  canvas.drawCircle(center, 11, ui.Paint()..color = WayFloTokens.brandBlue);

  final picture = recorder.endRecording();
  final image = await picture.toImage(size.toInt(), size.toInt());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  if (png == null) throw StateError('Could not render destination marker.');
  return png.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
}

class _MapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = WfDashColors.cardBorder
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
