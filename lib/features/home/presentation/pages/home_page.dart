import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';
import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/features/notifications/presentation/open_notification.dart';
import 'package:wayflo_mobile/features/home/presentation/widgets/nearby_building_card.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/core/location/native_map_rendering.dart';
import 'package:wayflo_mobile/core/widgets/reveal_lazy_list_item.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import '../outdoor_route_endpoint.dart';
import 'package:wayflo_mobile/core/widgets/app_sheet_handle.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:flutter/foundation.dart';
import '../home_building_marker.dart';
import 'package:wayflo_mobile/features/home/presentation/widgets/home_map_toolbar.dart';
import 'package:wayflo_mobile/features/home/presentation/widgets/voice_search_dialog.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:async';
import 'dart:math';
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
      routeLocationUpdates = null,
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
       routeLocationUpdates = null,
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
    this.routeLocationUpdates,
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

  /// Allows a preview harness to feed the same updates as the native map.
  @visibleForTesting
  final Stream<UserLocation>? routeLocationUpdates;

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
  OutdoorRouteEndpoint? _routeOriginEndpoint;
  OutdoorRouteEndpoint? _routeTargetEndpoint;
  bool get _hasRouteEditor => _routeOriginEndpoint != null;
  bool get _canContinueJourney =>
      widget.onBuildingArrived != null &&
      _routeTargetEndpoint?.building?.id == widget.searchBuilding?.id;
  String get _routeTargetLabel =>
      _routeTargetEndpoint?.label ?? _routeDestination?.name ?? 'Tòa nhà';
  final _routeTracking = RouteTracking();
  OutdoorGuidance? _guidance;
  Timer? _guidanceFreshnessTimer;
  StreamSubscription<UserLocation>? _routeLocationSubscription;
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
  Timer? _markerIdleTimer;
  bool _mapLoadFailed = false;
  bool _locationPermissionGranted = false;
  bool _isLocating = false;
  bool _mapStyleReady = false;
  bool _markerImageAdded = false;
  bool _isRenderingMarkers = false;
  bool _markerRenderPending = false;
  bool _initialMarkerFit = false;
  int _markerStyleRevision = 0;
  List<Object?> _markerLayout = [];
  final _buildingMarkerImages = <String, String>{};
  final _markerLogos = <String, ui.Image?>{};

  void _requestMarkerLogo(String url) {
    if (_markerLogos.containsKey(url)) return;
    _markerLogos[url] = null;
    unawaited(
      loadBuildingMarkerLogo(url).then((image) {
        if (!mounted) {
          image?.dispose();
          return;
        }
        _markerLogos[url] = image;
        if (image != null) unawaited(_renderBuildingMarkers());
      }),
    );
  }

  final _clustersBySymbolId = <String, LatLng>{};
  LatLng? _locationTarget;
  LatLng? _pendingLocationCenter;
  DateTime? _liveLocationTimestamp;
  bool _isLoadingBuildings = true;
  bool _buildingsLoadFailed = false;
  bool _showNearbyBuildingsOnly = false;
  String? _nearbySelectedId;
  double get _nearbyRestingExtent {
    final available =
        MediaQuery.sizeOf(context).height -
        visitorTabBarHeight(context) -
        MediaQuery.paddingOf(context).bottom;
    final desiredHeight =
        248 +
        (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(0, 100) * 8;
    return (desiredHeight / max(1, available)).clamp(
      .30,
      _nearbyExpandedExtent,
    );
  }

  static const _nearbyExpandedExtent = .84;
  final _nearbySheetController = DraggableScrollableController();
  double _nearbyHeaderDrag = 0;
  ScrollController? _nearbyListScrollController;
  final _nearbyCardKeys = <String, GlobalKey>{};
  Set<String>? _nearbySavedIds;
  final _nearbySaving = <String>{};

  void _closeNearby() {
    setState(() {
      _showNearbyBuildingsOnly = false;
      _nearbySelectedId = null;
    });
    unawaited(_renderBuildingMarkers());
  }

  Future<void> _loadNearbyFavorites() async {
    try {
      final ids = await AppDependencies.favorites.ids();
      if (mounted) setState(() => _nearbySavedIds = ids.buildingIds.toSet());
    } catch (_) {
      // The nearby list remains usable if favorites are unavailable.
    }
  }

  Future<void> _toggleNearbyFavorite(BuildingModel building) async {
    final ids = _nearbySavedIds;
    if (ids == null || _nearbySaving.contains(building.id)) return;
    setState(() => _nearbySaving.add(building.id));
    final save = !ids.contains(building.id);
    try {
      await AppDependencies.favorites.setBuilding(building.id, save);
      if (!mounted) return;
      setState(() {
        if (save) {
          _nearbySavedIds?.add(building.id);
        } else {
          _nearbySavedIds?.remove(building.id);
        }
      });
    } on AppException catch (error) {
      if (mounted) AppTopNotification.showError(context, error.message);
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Không thể cập nhật địa điểm đã lưu.',
        );
      }
    } finally {
      if (mounted) setState(() => _nearbySaving.remove(building.id));
    }
  }

  bool _isLoadingNearbyBuildings = false;
  bool _handlingPreviewBack = false;
  bool _confirmingStop = false;
  bool _routeAttemptStarted = false;
  String? _routeError;
  bool get _isSearchPreview => widget.searchBuilding != null;
  bool get _inBuildingFlow =>
      _isSearchPreview ||
      _selectedBuilding != null ||
      _activeRouteInfo != null ||
      _hasRouteEditor;
  bool get _mapBuildingSheetVisible =>
      !_isSearchPreview &&
      _selectedBuilding != null &&
      _activeRouteInfo == null &&
      !_hasRouteEditor &&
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
      if (_activeRouteInfo != null || _hasRouteEditor) {
        await _stopOutdoorRoute();
        return;
      }
      if (_isSearchPreview) {
        Navigator.of(context).pop();
      } else {
        _setSelectedBuilding(null);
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
    unawaited(_renderBuildingMarkers());
    await _openBuildingDetails(
      building,
      backLabel: 'Quay lại bản đồ',
      openedFrom: ViewSource.search,
    );
  }

  Future<void> _openBuildingSearch({String initialQuery = ''}) async {
    final building = await Navigator.of(context).push<BuildingModel>(
      MaterialPageRoute<BuildingModel>(
        builder: (context) => BuildingSearchPage(
          initialQuery: initialQuery,
          initialBuildings: _buildings,
          hasMoreBuildings: _hasMoreBuildings,
          nextBuildingPage: _buildingPage + 1,
          isLoading: _isLoadingBuildings,
          hasLoadError: _buildingsLoadFailed,
          distanceForBuilding: _calculateDistanceTo,
          onOpenBuilding: (building, query) => _openBuildingDetails(
            building,
            backLabel: 'Về kết quả tìm kiếm',
            openedFrom: ViewSource.search,
          ),
        ),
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
    if (!_isSearchPreview) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          AppDependencies.androidPush.attachOpenHandler((data) async {
            if (mounted) await openPushNotification(context, data);
          });
        }
      });
    }
    _routeLocationSubscription = widget.routeLocationUpdates?.listen(
      _onUserLocationUpdated,
    );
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
    _markerIdleTimer?.cancel();
    for (final image in _markerLogos.values) {
      image?.dispose();
    }
    _nearbySheetController.dispose();
    unawaited(_routeLocationSubscription?.cancel());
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
    final destination = _routeTargetEndpoint;
    if ((_navigationStarted ||
            _routeOriginEndpoint?.isCurrentLocation == true) &&
        route != null &&
        destination != null &&
        !_isRerouting &&
        !_isCalculatingRoute &&
        _routeTracking.shouldReroute(
          position: location.position,
          accuracy: accuracy,
          timestamp: location.timestamp,
          now: DateTime.now(),
          route: route.points,
        )) {
      unawaited(_rerouteFrom(location.position, destination.position));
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
    _resetMarkerStyle();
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
    _resetMarkerStyle();
    setState(() {
      _mapLoadFailed = false;
      _mapKey = UniqueKey();
    });
    _startMapLoadTimeout();
  }

  bool _voiceSearchOpen = false;

  Future<void> _openVoiceSearch() async {
    if (_voiceSearchOpen) return;
    _voiceSearchOpen = true;
    try {
      final query = await showDialog<String>(
        context: context,
        builder: (_) => const VoiceSearchDialog(),
      );
      if (mounted && query != null && ModalRoute.isCurrentOf(context) == true) {
        await _openBuildingSearch(initialQuery: query);
      }
    } finally {
      _voiceSearchOpen = false;
    }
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
    _resetMarkerStyle();
    controller.onSymbolTapped.add(_onBuildingSymbolTapped);
    // Allow smooth camera gestures while bounding high-refresh GPU work.
    unawaited(controller.setMaximumFps(nativeMapMaximumFps));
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
    final nearby =
        [
            for (final building in _buildings)
              if (building.hasCoordinates)
                (building: building, meters: _distanceMeters(origin, building)),
          ].where((entry) => entry.meters <= _nearbyRadiusMeters).toList()
          ..sort((a, b) {
            final distance = a.meters.compareTo(b.meters);
            return distance == 0
                ? a.building.id.compareTo(b.building.id)
                : distance;
          });
    return [for (final entry in nearby) entry.building];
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
    unawaited(_loadNearbyFavorites());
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

  void _resetMarkerStyle() {
    _markerStyleRevision++;
    _markerImageAdded = false;
    _initialMarkerFit = false;
    _markerLayout = [];
    _buildingMarkerImages.clear();
    _buildingsBySymbolId.clear();
    _clustersBySymbolId.clear();
  }

  Future<void> _renderBuildingMarkers() async {
    final controller = _mapController;
    if (!_mapStyleReady || controller == null || !mounted) return;
    if (controller.isCameraMoving) {
      _markerRenderPending = true;
      return;
    }
    if (_isRenderingMarkers) {
      _markerRenderPending = true;
      return;
    }

    _markerRenderPending = false;
    _isRenderingMarkers = true;
    final styleRevision = _markerStyleRevision;
    bool isCurrent() =>
        mounted &&
        styleRevision == _markerStyleRevision &&
        !controller.isCameraMoving;
    final camera = controller.cameraPosition ?? _initialPosition;
    final nearby = _showNearbyBuildingsOnly && _activeRouteInfo == null;
    final nearbySelectedId = _nearbySelectedId;
    final selected = _selectedBuilding;
    final destinationId = _routeDestination?.id;
    final pixelRatio = View.of(context).devicePixelRatio;
    final android = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    final viewport = MediaQuery.sizeOf(context);
    try {
      final located = {
        for (final b in _hasRouteEditor ? <BuildingModel>[] : _visibleBuildings)
          if (b.hasCoordinates) b.id: b,
        if (!_hasRouteEditor && selected != null && selected.hasCoordinates)
          selected.id: selected,
      }.values.toList();
      final coordinates = [
        for (final b in located) LatLng(b.latitude!, b.longitude!),
      ];
      final projected = coordinates.isEmpty
          ? <Point>[]
          : await controller.toScreenLocationBatch(coordinates);
      if (!isCurrent()) return;
      final points = [
        for (final p in projected)
          Offset(p.x.toDouble(), p.y.toDouble()) / (android ? pixelRatio : 1),
      ];
      final center = viewport.center(Offset.zero);
      final indices = List.generate(located.length, (i) => i)
        ..sort((a, b) {
          if (a == b) return 0;
          if (located[a].id == selected?.id) return -1;
          if (located[b].id == selected?.id) return 1;
          final distance = (points[a] - center).distanceSquared.compareTo(
            (points[b] - center).distanceSquared,
          );
          return distance == 0
              ? located[a].id.compareTo(located[b].id)
              : distance;
        });
      final groups = <List<int>>[];
      final assigned = <int>{};
      for (final i in indices) {
        if (!assigned.add(i)) continue;
        final group = [i];
        if (!nearby &&
            camera.zoom < 14 &&
            located[i].id != selected?.id &&
            located[i].id != destinationId) {
          for (final j in indices) {
            if (assigned.contains(j) ||
                located[j].id == selected?.id ||
                located[j].id == destinationId) {
              continue;
            }
            if ((points[i] - points[j]).distance <= 48) {
              assigned.add(j);
              group.add(j);
            }
          }
        }
        groups.add(group);
      }

      final markerOffsets = <int, double>{};
      final colocated = <LatLng, List<int>>{};
      for (final group in groups.where((group) => group.length == 1)) {
        (colocated[coordinates[group.first]] ??= []).add(group.first);
      }
      for (final matches in colocated.values) {
        for (var i = 0; i < matches.length; i++) {
          markerOffsets[matches[i]] = (i - (matches.length - 1) / 2) * 40;
        }
      }
      final occupied = <Rect>[];
      for (final group in groups) {
        final i = group.first;
        occupied.add(
          Rect.fromCenter(
            center: points[i] + Offset(markerOffsets[i] ?? 0, 0),
            width: buildingMarkerHeight,
            height: buildingMarkerHeight,
          ),
        );
      }

      if (!_markerImageAdded) {
        await controller.addImage(
          'wayflo-destination-pin',
          await _createDestinationMarkerImage(pixelRatio),
        );
        await controller.addImage(
          'wayflo-route-origin',
          await _createRouteOriginMarkerImage(pixelRatio),
        );
        await controller.setSymbolIconAllowOverlap(true);
        if (!isCurrent()) return;
        _markerImageAdded = true;
      }
      final options = <SymbolOptions>[];
      final buildings = <BuildingModel?>[];
      final layout = <Object?>[];
      for (var slot = 0; slot < groups.length; slot++) {
        final group = groups[slot];
        final i = group.first;
        final building = located[i];
        final isSelected = nearby
            ? building.id == nearbySelectedId ||
                  (nearbySelectedId == null && i == 0)
            : building.id == selected?.id;
        final isDestination = building.id == destinationId;
        final count = group.length > 1 ? group.length : null;
        final position = coordinates[i];
        final offset = markerOffsets[i] ?? 0;
        String? label;
        if (count == null &&
            !isDestination &&
            showBuildingMarkerLabel(camera.zoom)) {
          final name = buildingMarkerName(building.name, building.shortName);
          final labelBounds = Rect.fromCenter(
            center: points[i] + Offset(offset, -buildingMarkerHeight / 2),
            width: buildingMarkerLabelWidth,
            height: buildingMarkerHeight,
          );
          if (name.isNotEmpty &&
              (isSelected ||
                  (labelBounds.left >= 0 &&
                      labelBounds.right <= viewport.width &&
                      !occupied.indexed.any(
                        (entry) =>
                            entry.$1 != slot &&
                            entry.$2.overlaps(labelBounds.inflate(4)),
                      )))) {
            label = name;
            occupied[slot] = labelBounds;
          }
        }
        final logoUrl = building.logoUrl?.trim();
        if (count == null &&
            !isDestination &&
            logoUrl != null &&
            logoUrl.isNotEmpty) {
          _requestMarkerLogo(logoUrl);
        }
        final logo = _markerLogos[logoUrl];
        final imageKey = isDestination
            ? 'destination'
            : count != null
            ? 'cluster:${min(count, 100)}'
            : '${isSelected ? 'selected' : 'building'}:${label ?? ''}:${building.name}:${logoUrl ?? ''}:${logo != null}';
        var image = isDestination
            ? 'wayflo-destination-pin'
            : _buildingMarkerImages[imageKey];
        if (image == null) {
          final bytes = await drawBuildingMarker(
            pixelRatio: pixelRatio,
            label: label,
            count: count,
            selected: isSelected,
            logo: logo,
            fallbackName: building.name,
          );
          if (!isCurrent()) return;
          image = 'wayflo-marker-${_buildingMarkerImages.length}';
          await controller.addImage(image, bytes);
          if (!isCurrent()) return;
          _buildingMarkerImages[imageKey] = image;
        }
        layout.addAll([building.id, position, imageKey, offset]);
        options.add(
          SymbolOptions(
            geometry: position,
            iconImage: image,
            iconAnchor: count != null ? 'center' : 'bottom',
            iconSize: isDestination
                ? 1.7
                : kIsWeb
                ? 1 / pixelRatio
                : 1,
            iconOffset: Offset(offset * (android ? pixelRatio : 1), 0),
          ),
        );
        buildings.add(count == null ? building : null);
      }

      if (_hasRouteEditor) {
        final origin = _routeOriginEndpoint!;
        final target = _routeTargetEndpoint!;
        for (final entry in [(origin, false), (target, true)]) {
          layout.addAll([entry.$1.position, entry.$2]);
          options.add(
            SymbolOptions(
              geometry: entry.$1.position,
              iconImage: entry.$2
                  ? 'wayflo-destination-pin'
                  : 'wayflo-route-origin',
              iconAnchor: entry.$2 ? 'bottom' : 'center',
              iconSize: (kIsWeb ? 1 / pixelRatio : 1) * (entry.$2 ? 1.25 : 1),
              // Keep the destination pin independent of map label placement.
              // Its name is already visible in the route editor and summary.
            ),
          );
          buildings.add(null);
        }
      }

      if (!listEquals(_markerLayout, layout)) {
        // A camera move can interrupt the update after symbols are cleared.
        // Invalidate now so the next idle render restores the endpoint pins.
        _markerLayout = [];
        await controller.clearSymbols();
        if (!isCurrent()) return;
        _buildingsBySymbolId.clear();
        _clustersBySymbolId.clear();
        final symbols = options.isEmpty
            ? <Symbol>[]
            : await controller.addSymbols(options);
        if (!isCurrent()) return;
        for (var i = 0; i < symbols.length; i++) {
          final building = buildings[i];
          if (building != null) {
            _buildingsBySymbolId[symbols[i].id] = building;
          } else if (!_hasRouteEditor) {
            _clustersBySymbolId[symbols[i].id] = options[i].geometry!;
          }
        }
        _markerLayout = layout;
      }
      if (!_initialMarkerFit &&
          located.isNotEmpty &&
          _locationTarget == null &&
          !_isSearchPreview) {
        _initialMarkerFit = true;
        await _fitBuildingsInView();
      }
    } catch (_) {
      if (mounted && styleRevision == _markerStyleRevision) {
        AppTopNotification.showError(
          context,
          'Không thể hiển thị marker tòa nhà trên bản đồ.',
        );
      }
    } finally {
      _isRenderingMarkers = false;
      if (_markerRenderPending && mounted && !controller.isCameraMoving) {
        _markerRenderPending = false;
        unawaited(_renderBuildingMarkers());
      }
    }
  }

  void _setSelectedBuilding(BuildingModel? building) {
    setState(() => _selectedBuilding = building);
    unawaited(_renderBuildingMarkers());
  }

  void _onBuildingSymbolTapped(Symbol symbol) {
    if (_activeRouteInfo != null ||
        _isSearchPreview ||
        _buildingDetailsOpen ||
        _focusingBuildingMarker) {
      return;
    }
    final cluster = _clustersBySymbolId[symbol.id];
    final controller = _mapController;
    if (cluster != null && controller != null) {
      final zoom = controller.cameraPosition?.zoom ?? _initialPosition.zoom;
      unawaited(
        controller.animateCamera(
          CameraUpdate.newLatLngZoom(cluster, min(zoom + 2, 17)),
        ),
      );
      return;
    }
    final building = _buildingsBySymbolId[symbol.id];
    if (building == null || !mounted) return;
    if (_showNearbyBuildingsOnly) {
      _selectNearbyBuilding(building);
      unawaited(_revealNearbyCard(building.id));
      return;
    }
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
      if (mounted) _setSelectedBuilding(building);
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
    ViewSource openedFrom = ViewSource.home,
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
            openedFrom: openedFrom,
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
    if (index == 1) {
      unawaited(
        Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const VisitorAssistantPage()),
        ),
      );
      return;
    }
    setState(() {
      _selectedNavigationIndex = index;
      if (index != 0) {
        _tabPages.putIfAbsent(
          index,
          () => switch (index) {
            1 => const VisitorAssistantPage(),
            2 => const HomeRecommendationsPage(),
            3 => SavedPlacesPage(
              onBuilding: (building) => _openBuildingDetails(
                building,
                backLabel: 'Quay lại đã lưu',
                openedFrom: ViewSource.saved,
              ),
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
          !_showNearbyBuildingsOnly &&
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
        } else if (_showNearbyBuildingsOnly) {
          _closeNearby();
        } else {
          _setSelectedBuilding(null);
        }
      },
      child: DashVisitorTheme(
        child: Scaffold(
          backgroundColor: _selectedNavigationIndex == 0
              ? WfDashColors.background
              : WayFloTokens.transparent,
          appBar:
              !_navigationStarted &&
                  !_hasRouteEditor &&
                  _activeRouteInfo == null &&
                  !widget.startDirections &&
                  _isSearchPreview
              ? MapFlowAppBar(
                  height: MapFlowAppBar.heightFor(context),
                  title: _activeRouteInfo != null || widget.startDirections
                      ? 'Chỉ đường'
                      : 'Tòa nhà',
                  subtitle: _activeRouteInfo != null
                      ? null
                      : widget.journeyTitle ?? _selectedBuilding?.name,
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
                                _activeRouteInfo == null && !_hasRouteEditor
                                    ? _mapBuildingSheetVisible
                                          ? _markerMapInsets(box.maxHeight)
                                          : _showNearbyBuildingsOnly
                                          ? EdgeInsets.only(
                                              top:
                                                  MediaQuery.paddingOf(
                                                    context,
                                                  ).top +
                                                  128,
                                              bottom:
                                                  navigationHeight +
                                                  _nearbySheetHeight,
                                            )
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
                                                : _routePreviewBannerHeight(
                                                        context,
                                                      ) +
                                                      8),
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
                            !_hasRouteEditor &&
                            _activeRouteInfo == null &&
                            !widget.startDirections)
                          _buildTopContent(),
                        if (!_mapBuildingSheetVisible) _buildMapControls(),
                        if (_showNearbyBuildingsOnly &&
                            _activeRouteInfo == null &&
                            !keyboardOpen) ...[
                          // Extend the sheet surface behind the floating tabs.
                          // Its scrollable content still ends above them.
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: navigationHeight,
                            child: const ColoredBox(
                              color: WayFloTokens.bgPrimary,
                            ),
                          ),
                          Positioned.fill(
                            bottom: navigationHeight,
                            child: _buildNearbySheet(),
                          ),
                        ],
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
                              onClose: () => _setSelectedBuilding(null),
                            ),
                          ),
                        if (_activeRouteInfo != null || _hasRouteEditor)
                          Positioned.fill(
                            child: LayoutBuilder(
                              builder: (context, box) => Padding(
                                padding: EdgeInsets.fromLTRB(
                                  16,
                                  MediaQuery.paddingOf(context).top + 12,
                                  box.maxWidth > box.maxHeight
                                      ? max(88, box.maxWidth - 372)
                                      : 16,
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
                                        : _routePreviewBannerHeight(context),
                                    child: _navigationStarted
                                        ? OutdoorGuidanceBanner(
                                            guidance: _guidance,
                                            destination: _routeTargetLabel,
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
                        else if (widget.startDirections || _hasRouteEditor)
                          Positioned.fill(
                            top: _hasRouteEditor
                                ? MediaQuery.paddingOf(context).top +
                                      12 +
                                      _routePreviewBannerHeight(context)
                                : 0,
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
                                  : _retryOutdoorRoute,
                            ),
                          ),
                        if (widget.startDirections && !_hasRouteEditor)
                          Positioned(
                            top: MediaQuery.paddingOf(context).top + 12,
                            left: 16,
                            child: AppBackButton(onPressed: _backToSearch),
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
                  !_hasRouteEditor &&
                  !widget.startDirections &&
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
      trackCameraPosition: true,
      onCameraIdle: () {
        _markerIdleTimer?.cancel();
        _markerIdleTimer = Timer(const Duration(milliseconds: 120), () {
          if (mounted) unawaited(_renderBuildingMarkers());
        });
      },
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
            onVoice: _openVoiceSearch,
            onNearby: () => _showNearbyBuildingsOnly
                ? _closeNearby()
                : unawaited(_moveToCurrentArea(showNearby: true)),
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
          final bottom = _activeRouteInfo != null || _hasRouteEditor
              ? _outdoorPanelHeight(context, box.maxHeight) + 16
              : _showNearbyBuildingsOnly
              ? _nearbySheetHeight +
                    visitorTabBarHeight(context) +
                    MediaQuery.paddingOf(context).bottom +
                    WayFloTokens.space8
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
                    if (_activeRouteInfo != null && _navigationStarted) ...[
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
                      glass: true,
                      circular: true,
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
      setState(() {
        _routeOriginEndpoint = OutdoorRouteEndpoint.current(origin);
        _routeTargetEndpoint = OutdoorRouteEndpoint.fromBuilding(building);
      });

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
    _routeOriginEndpoint = null;
    _routeTargetEndpoint = null;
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
    final points = [
      ...route.points,
      if (_routeOriginEndpoint != null) _routeOriginEndpoint!.position,
      if (_routeTargetEndpoint != null) _routeTargetEndpoint!.position,
    ];
    final lat = points.map((p) => p.latitude);
    final lng = points.map((p) => p.longitude);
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

  Future<void> _rerouteFrom(LatLng origin, LatLng destination) async {
    final generation = _routeGeneration;
    setState(() => _isRerouting = true);
    try {
      final route =
          await (widget.directionsService ?? AppDependencies.directionsService)
              .getDirections(origin: origin, destination: destination);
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
          _routeTracking.reset();
          _routeOriginEndpoint = OutdoorRouteEndpoint.current(origin);
          if (_navigationStarted) _setGuidance(route);
        });
        if (!_navigationStarted) unawaited(_fitOutdoorRoute(route));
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
      _canContinueJourney
      ? available * .42
      : _navigationStarted
      ? outdoorRoutePanelHeight(context, available)
      : outdoorPreviewPanelHeight(context, available);

  Widget _buildActiveRouteCard() {
    final route = _activeRouteInfo!;
    final progress = _guidance?.progress;
    final fresh =
        _guidance?.state == OutdoorFixState.tracking ||
        _guidance?.state == OutdoorFixState.arrived;
    if (_canContinueJourney) {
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
                      style: WayFloTypography.title2,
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
                            barrierColor: WayFloTokens.scrim,
                            builder: (c) => WayFloGlassDialog(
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
            height: _outdoorPanelHeight(context, box.maxHeight),
            child: OutdoorRoutePanel(
              destination: _routeTargetLabel,
              destinationImageUrl:
                  (_routeTargetEndpoint?.building ?? _routeDestination)
                      ?.images
                      .firstOrNull,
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
              preview: !_navigationStarted,
              startLabel: _canStartFromCurrentLocation
                  ? 'Bắt đầu'
                  : 'Xem lộ trình',
              loading: _isCalculatingRoute || _isRerouting,
              onStart: _navigationStarted || _isCalculatingRoute || _isRerouting
                  ? null
                  : _beginOutdoorNavigation,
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

  double _routePreviewBannerHeight(BuildContext context) =>
      (MediaQuery.orientationOf(context) == Orientation.landscape ? 96 : 152) +
      (MediaQuery.textScalerOf(context).scale(16) - 16) * 4;

  Widget _buildRoutePreviewBanner() {
    final endpoints = OutdoorRouteEndpointsCard(
      key: const ValueKey('outdoor-route-preview-header'),
      origin: _routeOriginEndpoint?.label ?? 'Vị trí của bạn',
      destination: _routeTargetLabel,
      loading: _isCalculatingRoute || _isRerouting,
      onOrigin: () => _editRouteEndpoint(origin: true),
      onDestination: () => _editRouteEndpoint(origin: false),
      onSwap: _swapOutdoorEndpoints,
    );
    final back = AppBackButton(
      tooltip: widget.previewBackLabel ?? 'Quay lại bản đồ',
      onPressed: _backToSearch,
    );
    if (MediaQuery.orientationOf(context) == Orientation.landscape) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          back,
          const SizedBox(width: 12),
          Expanded(child: SingleChildScrollView(child: endpoints)),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        back,
        const SizedBox(height: 8),
        Flexible(child: SingleChildScrollView(child: endpoints)),
      ],
    );
  }

  Future<void> _retryOutdoorRoute() async {
    final origin = _routeOriginEndpoint;
    final target = _routeTargetEndpoint;
    if (origin != null && target != null) {
      await _changeOutdoorEndpoints(origin, target);
    } else if (widget.searchBuilding != null) {
      await _startDirectionsTo(widget.searchBuilding!);
    }
  }

  Future<void> _swapOutdoorEndpoints() async {
    final origin = _routeOriginEndpoint;
    final target = _routeTargetEndpoint;
    if (origin == null || target == null) return;
    await _changeOutdoorEndpoints(target, origin);
  }

  Future<void> _editRouteEndpoint({required bool origin}) async {
    final endpoint = await showWayFloGlassSheet<OutdoorRouteEndpoint>(
      context: context,
      isScrollControlled: true,
      backgroundColor: WayFloTokens.bgPrimary,
      shape: const RoundedRectangleBorder(
        borderRadius: WayFloTokens.radiusSheet,
      ),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                origin ? 'Chọn điểm đi' : 'Chọn điểm đến',
                style: WayFloTypography.title2,
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(
                  Icons.my_location_rounded,
                  color: WayFloTokens.brandBlue,
                ),
                title: const Text('Vị trí của bạn'),
                onTap: () => Navigator.pop(
                  sheetContext,
                  OutdoorRouteEndpoint.current(
                    _locationTarget ?? _routeOriginEndpoint!.position,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.search_rounded),
                title: const Text('Tìm tòa nhà'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () async {
                  final building = await Navigator.of(sheetContext)
                      .push<BuildingModel>(
                        MaterialPageRoute(
                          builder: (_) => BuildingSearchPage(
                            initialBuildings: _buildings,
                            isLoading: false,
                            hasLoadError: _buildingsLoadFailed,
                            distanceForBuilding: _calculateDistanceTo,
                          ),
                        ),
                      );
                  if (sheetContext.mounted && building != null) {
                    if (!building.hasCoordinates) {
                      AppTopNotification.showError(
                        sheetContext,
                        'Tòa nhà chưa có tọa độ để chỉ đường.',
                      );
                      return;
                    }
                    Navigator.pop(
                      sheetContext,
                      OutdoorRouteEndpoint.fromBuilding(building),
                    );
                  }
                },
              ),
              for (final building in _buildings.where((b) => b.hasCoordinates))
                ListTile(
                  leading: const Icon(Icons.apartment_rounded),
                  title: Text(building.name),
                  subtitle: building.address.isEmpty
                      ? null
                      : Text(
                          building.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                  onTap: () => Navigator.pop(
                    sheetContext,
                    OutdoorRouteEndpoint.fromBuilding(building),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || endpoint == null || !_hasRouteEditor) return;
    await _changeOutdoorEndpoints(
      origin ? endpoint : _routeOriginEndpoint!,
      origin ? _routeTargetEndpoint! : endpoint,
    );
  }

  /// Endpoint edits replace the request, never reverse the old geometry.
  /// A generation guards GPS, HTTP, native drawing and delayed camera updates.
  Future<void> _changeOutdoorEndpoints(
    OutdoorRouteEndpoint origin,
    OutdoorRouteEndpoint target,
  ) async {
    final generation = ++_routeGeneration;
    final previousLine = _activeRouteLine;
    _activeRouteLine = null;
    _guidanceFreshnessTimer?.cancel();
    _guidanceFreshnessTimer = null;
    _guidance = null;
    _routeTracking.reset();
    setState(() {
      _routeOriginEndpoint = origin;
      _routeTargetEndpoint = target;
      _routeDestination = target.building;
      _activeRouteInfo = null;
      _isCalculatingRoute = true;
      _routeAttemptStarted = true;
      _routeError = null;
      _navigationStarted = false;
      _isRerouting = false;
      _followLocation = false;
    });
    try {
      if (previousLine != null && _mapController != null) {
        try {
          await _mapController!.removeLine(previousLine);
        } catch (_) {}
      }
      if (!mounted || generation != _routeGeneration) return;
      // Refresh current location once per edit. A destination snapshot remains
      // fixed throughout the subsequent trip; it must not follow the driver.
      if (origin.isCurrentLocation || target.isCurrentLocation) {
        final result =
            await (widget.routeLocationService ??
                    AppDependencies.locationService)
                .getCurrentLocation(requestPermission: true, forRouting: true);
        if (!mounted || generation != _routeGeneration) return;
        if (result.status != LocationRequestStatus.success ||
            result.location == null) {
          _showDirectionsError(
            'Chưa lấy được vị trí chính xác. Hãy kiểm tra GPS và thử lại.',
          );
          return;
        }
        final current = LatLng(
          result.location!.latitude,
          result.location!.longitude,
        );
        origin = origin.isCurrentLocation
            ? OutdoorRouteEndpoint.current(current)
            : origin;
        target = target.isCurrentLocation
            ? OutdoorRouteEndpoint.current(current)
            : target;
        setState(() {
          _routeOriginEndpoint = origin;
          _routeTargetEndpoint = target;
          _locationTarget = current;
          _locationPermissionGranted = true;
        });
      }
      if (OutdoorGuidance.metersBetween(origin.position, target.position) <
          10) {
        _showDirectionsError(
          'Điểm đi và điểm đến quá gần nhau. Hãy chọn điểm khác.',
        );
        return;
      }
      unawaited(_renderBuildingMarkers());
      final route =
          await (widget.directionsService ?? AppDependencies.directionsService)
              .getDirections(
                origin: origin.position,
                destination: target.position,
              );
      if (!mounted || generation != _routeGeneration) return;
      if (route == null || route.points.length < 2) {
        _showDirectionsError(
          'Chưa tìm được tuyến giữa hai điểm này. Vui lòng thử lại.',
        );
        return;
      }
      await _drawRoute(route);
      if (!mounted || generation != _routeGeneration) return;
      setState(() => _activeRouteInfo = route);
      unawaited(_renderBuildingMarkers());
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && generation == _routeGeneration) {
          unawaited(_fitOutdoorRoute(route));
        }
      });
    } catch (_) {
      if (mounted && generation == _routeGeneration) {
        _showDirectionsError(
          'Chưa thể cập nhật tuyến đường. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted && generation == _routeGeneration) {
        setState(() => _isCalculatingRoute = false);
      }
    }
  }

  bool get _canStartFromCurrentLocation {
    final origin = _routeOriginEndpoint;
    final current = _locationTarget;
    return origin == null ||
        origin.isCurrentLocation ||
        (current != null &&
            OutdoorGuidance.metersBetween(current, origin.position) <= 100);
  }

  Future<void> _showOutdoorRouteSteps(RouteInfo route) async {
    final origin = _routeOriginEndpoint?.label ?? 'Vị trí của bạn';
    final destination = _routeTargetLabel;
    await showWayFloGlassSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: WayFloTokens.bgPrimary,
      shape: const RoundedRectangleBorder(
        borderRadius: WayFloTokens.radiusSheet,
      ),
      builder: (context) => SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .75,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AppSheetHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Hướng dẫn đường đi',
                        style: WayFloTypography.title3,
                      ),
                    ),
                    CloseButton(onPressed: () => Navigator.pop(context)),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
                    Text(
                      '$origin → $destination',
                      style: WayFloTypography.button,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${route.durationText} · ${route.distanceText}',
                      style: WayFloTypography.body,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Hướng dẫn từ điểm đi đã chọn',
                      style: WayFloTypography.caption,
                    ),
                    const Divider(height: 24),
                    if (route.steps.isEmpty)
                      Text(
                        'Chưa có hướng dẫn từng chặng cho tuyến này. Bạn vẫn có thể xem tuyến trên bản đồ.',
                        style: WayFloTypography.body,
                      ),
                    for (final step in route.steps)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(
                          OutdoorGuidanceBanner.maneuverIcon(step.maneuver),
                          color: WayFloTokens.brandBlue,
                        ),
                        title: Text(
                          step.instruction,
                          style: WayFloTypography.body,
                        ),
                        subtitle: Text(
                          outdoorDistance(step.distanceMeters.toDouble()),
                        ),
                      ),
                    const Divider(height: 24),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.location_on_rounded,
                        color: WayFloTokens.destructive,
                      ),
                      title: Text(destination, style: WayFloTypography.button),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _beginOutdoorNavigation() {
    final route = _activeRouteInfo;
    if (route == null || _navigationStarted || _isCalculatingRoute) return;
    if (!_canStartFromCurrentLocation) {
      unawaited(_showOutdoorRouteSteps(route));
      return;
    }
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

  void _selectNearbyBuilding(BuildingModel building) {
    setState(() => _nearbySelectedId = building.id);
    unawaited(_renderBuildingMarkers());
  }

  double get _nearbySheetHeight =>
      (MediaQuery.sizeOf(context).height -
          visitorTabBarHeight(context) -
          MediaQuery.paddingOf(context).bottom) *
      _nearbyRestingExtent;

  Future<void> _revealNearbyCard(String buildingId) async {
    if (_nearbySheetController.isAttached &&
        _nearbySheetController.size < _nearbyExpandedExtent) {
      await _nearbySheetController.animateTo(
        _nearbyExpandedExtent,
        duration: WayFloTokens.motionFast,
        curve: Curves.easeOut,
      );
    }
    if (!mounted ||
        !_showNearbyBuildingsOnly ||
        _nearbySelectedId != buildingId) {
      return;
    }
    final scroll = _nearbyListScrollController;
    if (scroll == null) return;
    final buildings = _visibleBuildings;
    await revealLazyListItem(
      controller: scroll,
      keys: [
        for (final building in buildings)
          _nearbyCardKeys.putIfAbsent(building.id, GlobalKey.new),
      ],
      index: buildings.indexWhere((building) => building.id == buildingId),
      isCurrent: () =>
          mounted &&
          _showNearbyBuildingsOnly &&
          _nearbySelectedId == buildingId,
      duration: WayFloTokens.motionFast,
    );
  }

  Widget _buildNearbySheet() {
    final buildings = _visibleBuildings;
    final selectedId = _nearbySelectedId ?? buildings.firstOrNull?.id;
    return DraggableScrollableSheet(
      controller: _nearbySheetController,
      expand: false,
      initialChildSize: _nearbyRestingExtent,
      minChildSize: _nearbyRestingExtent,
      maxChildSize: _nearbyExpandedExtent,
      snap: true,
      builder: (context, scrollController) {
        _nearbyListScrollController = scrollController;
        return Material(
          color: WayFloTokens.bgPrimary,
          borderRadius: WayFloTokens.radiusSheet,
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onVerticalDragStart: (_) => _nearbyHeaderDrag = 0,
                onVerticalDragUpdate: (details) {
                  _nearbyHeaderDrag += details.delta.dy;
                },
                onVerticalDragEnd: (details) {
                  final velocity = details.primaryVelocity ?? 0;
                  if (_nearbyHeaderDrag > 24 || velocity > 350) {
                    _closeNearby();
                  } else if ((_nearbyHeaderDrag < -24 || velocity < -350) &&
                      _nearbySheetController.isAttached) {
                    unawaited(
                      _nearbySheetController.animateTo(
                        _nearbyExpandedExtent,
                        duration: WayFloTokens.motionFast,
                        curve: Curves.easeOut,
                      ),
                    );
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const AppSheetHandle(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Semantics(
                        header: true,
                        onDismiss: _closeNearby,
                        child: const Text(
                          'Gần tôi',
                          style: WayFloTypography.title1,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: CustomScrollView(
                  controller: scrollController,
                  cacheExtent: 300,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (buildings.isEmpty &&
                        !_isLoadingBuildings &&
                        !_isLoadingNearbyBuildings)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.all(WayFloTokens.space16),
                          child: Text(
                            'Không có tòa nhà WayFlo nào ở gần bạn.',
                            style: WayFloTypography.body,
                          ),
                        ),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        WayFloTokens.space16,
                        0,
                        WayFloTokens.space16,
                        16,
                      ),
                      sliver: SliverList.builder(
                        itemCount: buildings.length,
                        itemBuilder: (context, index) {
                          final building = buildings[index];
                          return _buildNearbyCard(
                            building,
                            building.id == selectedId,
                          );
                        },
                      ),
                    ),
                    if (_isLoadingBuildings || _isLoadingNearbyBuildings)
                      const SliverToBoxAdapter(
                        child: WayFloLoading(
                          label: 'Đang tải địa điểm gần bạn…',
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildNearbyCard(BuildingModel building, bool selected) {
    final meters = _calculateDistanceTo(building);
    final distance = meters == null
        ? null
        : meters < 1000
        ? '${meters.round()} m'
        : '${(meters / 1000).toStringAsFixed(1)} km';
    return Padding(
      key: _nearbyCardKeys.putIfAbsent(building.id, GlobalKey.new),
      padding: const EdgeInsets.only(bottom: WayFloTokens.space12),
      child: NearbyBuildingCard(
        building: building,
        selected: selected,
        distance: distance,
        saved: _nearbySavedIds?.contains(building.id),
        onSaved: _nearbySavedIds == null || _nearbySaving.contains(building.id)
            ? null
            : () => _toggleNearbyFavorite(building),
        onTap: () => unawaited(
          _openBuildingDetails(building, backLabel: 'Quay lại Gần tôi'),
        ),
      ),
    );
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
        Icons.widgets_outlined,
        'Dành cho bạn',
        activeIcon: Icons.widgets_rounded,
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
      child: LiquidGlassPerformanceScope(
        allowBackdropBlur: _selectedNavigationIndex != 0,
        child: AppBottomNavigation(
          visitorStyle: true,
          highlightBackground: true,
          mapStyle: true,
          items: items,
          selectedIndex: _selectedNavigationIndex,
          onSelected: _selectTab,
        ),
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
        child: Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: 80),
            child: Text(
              'Chưa cấu hình GOONG_MAPTILES_KEY',
              style: WayFloTypography.caption.copyWith(
                color: WfDashColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<Uint8List> _createDestinationMarkerImage(double pixelRatio) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)..scale(pixelRatio * .75);
  final pin = ui.Path()
    ..moveTo(24, 54)
    ..cubicTo(19, 46, 5, 32, 5, 23)
    ..cubicTo(5, -2, 43, -2, 43, 23)
    ..cubicTo(43, 32, 29, 46, 24, 54)
    ..close();
  canvas.drawShadow(pin, WayFloTokens.shadowFloating, 3, true);
  canvas.drawPath(pin, ui.Paint()..color = WayFloTokens.destructive);
  canvas.drawPath(
    pin,
    ui.Paint()
      ..color = WayFloTokens.bgPrimary
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = 3,
  );
  canvas.drawCircle(
    const ui.Offset(24, 22),
    7,
    ui.Paint()..color = WayFloTokens.bgPrimary,
  );
  return _markerPng(
    recorder,
    (36 * pixelRatio).ceil(),
    (42 * pixelRatio).ceil(),
  );
}

Future<Uint8List> _createRouteOriginMarkerImage(double pixelRatio) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)..scale(pixelRatio);
  const center = ui.Offset(16, 16);
  canvas.drawCircle(center, 16, ui.Paint()..color = WayFloTokens.accentOverlay);
  canvas.drawCircle(center, 11, ui.Paint()..color = WayFloTokens.bgPrimary);
  canvas.drawCircle(center, 8, ui.Paint()..color = WayFloTokens.brandBlue);
  return _markerPng(
    recorder,
    (32 * pixelRatio).ceil(),
    (32 * pixelRatio).ceil(),
  );
}

Future<Uint8List> _markerPng(
  ui.PictureRecorder recorder,
  int width,
  int height,
) async {
  final picture = recorder.endRecording();
  final image = await picture.toImage(width, height);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  picture.dispose();
  if (png == null) throw StateError('Could not render route marker.');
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
