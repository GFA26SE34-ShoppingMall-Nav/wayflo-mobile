import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/constants/goong_config.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/location/device_location.dart';
import 'package:wayflo_mobile/core/location/goong_directions_service.dart';
import 'package:wayflo_mobile/core/location/location_request_result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/assistant/presentation/pages/ai_assistant_page.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_search_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/profile_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _primary = Color(0xFF155BDF);
  static const _initialPosition = CameraPosition(
    target: LatLng(10.7769, 106.7009),
    zoom: 15.2,
  );

  MapLibreMapController? _mapController;
  final Map<String, BuildingModel> _buildingsBySymbolId = {};
  List<BuildingModel> _buildings = const [];
  BuildingModel? _selectedBuilding;
  Line? _activeRouteLine;
  RouteInfo? _activeRouteInfo;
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
  bool _isLoadingBuildings = true;
  bool _buildingsLoadFailed = false;

  Future<void> _selectBuildingFromSearch(BuildingModel building) async {
    if (_activeRouteInfo != null || _activeRouteLine != null) {
      await _clearDirections();
    }
    if (!mounted) return;

    setState(() => _selectedBuilding = building);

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
    _startMapLoadTimeout();
    unawaited(_loadBuildings());
    unawaited(_restoreAndRefreshLocation());
  }

  @override
  void dispose() {
    _mapLoadTimer?.cancel();
    _mapController?.onSymbolTapped.remove(_onBuildingSymbolTapped);
    _mapController?.dispose();
    super.dispose();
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
    unawaited(_renderBuildingMarkers());
  }

  void _retryMap() {
    _mapController?.onSymbolTapped.remove(_onBuildingSymbolTapped);
    _mapController = null;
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
    final savedLocation = await AppDependencies.locationService
        .readLastLocation();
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
    if (_isLocating) return;
    _isLocating = true;

    // Recenter immediately on the device's last known point while requesting
    // a fresh GPS fix in the background. The fresh fix below replaces it.
    final lastKnownTarget = _locationTarget;
    if (lastKnownTarget != null) {
      unawaited(_centerMapOn(lastKnownTarget));
    }

    try {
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
          AppTopNotification.showError(
            context,
            'Chưa thể lấy vị trí hiện tại. Vui lòng thử lại.',
          );
      }
    } finally {
      _isLocating = false;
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

      final coordinateCounts = <String, int>{};
      for (final building in _buildings) {
        final key = _coordinateKey(building);
        coordinateCounts.update(key, (count) => count + 1, ifAbsent: () => 1);
      }

      final coordinateIndexes = <String, int>{};
      final options = <SymbolOptions>[];
      final data = <Map<String, dynamic>>[];
      for (final building in _buildings) {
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
            iconSize: 2,
            iconOffset: Offset(horizontalOffset, 0),
          ),
        );
        data.add({'buildingId': building.id});
      }

      final symbols = await controller.addSymbols(options, data);
      for (var index = 0; index < symbols.length; index++) {
        _buildingsBySymbolId[symbols[index].id] = _buildings[index];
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
    setState(() => _selectedBuilding = building);
  }

  Future<void> _fitBuildingsInView() async {
    final controller = _mapController;
    if (controller == null || _buildings.isEmpty) return;

    if (_buildings.length == 1) {
      final building = _buildings.single;
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(building.latitude!, building.longitude!),
          15,
        ),
      );
      return;
    }

    final latitudes = _buildings.map((building) => building.latitude!).toList();
    final longitudes = _buildings
        .map((building) => building.longitude!)
        .toList();
    await controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(latitudes.reduce(min), longitudes.reduce(min)),
          northeast: LatLng(latitudes.reduce(max), longitudes.reduce(max)),
        ),
        left: 28,
        top: 142,
        right: 28,
        bottom: 118 + MediaQuery.paddingOf(context).bottom,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FD),
      body: Stack(
        children: [
          if (_selectedNavigationIndex == 5)
            const Positioned.fill(child: ProfilePage())
          else if (_selectedNavigationIndex == 2)
            Positioned.fill(
              child: AiAssistantPage(
                onBack: () => setState(() => _selectedNavigationIndex = 0),
              ),
            )
          else ...[
            Positioned.fill(child: _buildMap()),
            if (_mapLoadFailed) Positioned.fill(child: _buildMapError()),
            _buildTopContent(),
            _buildMapControls(),
            if (_activeRouteInfo != null)
              _buildActiveRouteCard()
            else if (_selectedBuilding != null)
              BuildingDetailsSheet(
                key: ValueKey(_selectedBuilding!.id),
                building: _selectedBuilding!,
                distanceMeters: _calculateDistanceTo(_selectedBuilding!),
                onClose: () => setState(() => _selectedBuilding = null),
                onStartDirections: () => _startDirectionsTo(_selectedBuilding!),
                isRouting: _isCalculatingRoute,
                bottomInset: 72 + MediaQuery.paddingOf(context).bottom,
              ),
          ],
          _buildBottomNavigation(),
        ],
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
      color: const Color(0xFFF3F7FC),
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
                      color: Color(0xFF1C2A40),
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    'Vui lòng kiểm tra Maptiles Key hoặc giới hạn sử dụng key.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF718096),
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
              height: 52,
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
                        color: Color(0xFF142540),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: const InputDecoration(
                        hintText: 'Tìm địa điểm, tòa nhà, gian hàng...',
                        hintStyle: TextStyle(
                          color: Color(0xFF8792A8),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                        border: InputBorder.none,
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
                      color: Color(0xFF66738A),
                      size: 21,
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 22,
                    color: const Color(0xFFE5EAF2),
                  ),
                  IconButton(
                    onPressed: () => _showComingSoon('Quét mã'),
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.qr_code_scanner_rounded,
                      color: Color(0xFF34445F),
                      size: 21,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 9),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _HomeChip(
                    icon: Icons.apartment_rounded,
                    label: 'Tòa nhà 3D',
                    selected: true,
                    onTap: () => _showComingSoon('Bản đồ tòa nhà 3D'),
                  ),
                  _HomeChip(
                    icon: Icons.explore_outlined,
                    label: 'Gần tôi',
                    onTap: _moveToCurrentArea,
                  ),
                  _HomeChip(
                    icon: Icons.bolt_rounded,
                    label: 'Sự kiện',
                    iconColor: Color(0xFFFFA000),
                    onTap: () => _showComingSoon('Sự kiện'),
                  ),
                  _HomeChip(
                    icon: Icons.restaurant_rounded,
                    label: 'Ăn uống',
                    iconColor: Color(0xFFE45050),
                    onTap: () => _showComingSoon('Ăn uống'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMapControls() {
    return Positioned(
      right: 16,
      bottom: 92 + MediaQuery.paddingOf(context).bottom,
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
          _RoundMapButton(
            icon: Icons.layers_rounded,
            onTap: () => _showComingSoon('Lớp bản đồ'),
          ),
          const SizedBox(height: 10),
          _RoundMapButton(
            icon: Icons.my_location_rounded,
            iconColor: _primary,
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
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    setState(() => _isCalculatingRoute = true);

    try {
      await _clearDirections();
      if (!mounted) return;
      final locationResult = await AppDependencies.locationService
          .getCurrentLocation(requestPermission: true, forRouting: true);
      if (!mounted) return;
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

      if (!mounted) return;

      if (route == null || route.points.isEmpty) {
        AppTopNotification.showError(
          context,
          'Không thể tìm thấy tuyến đường đến tòa nhà này.',
        );
        return;
      }

      if (_activeRouteLine != null && _mapController != null) {
        try {
          await _mapController!.removeLine(_activeRouteLine!);
        } catch (_) {}
        _activeRouteLine = null;
      }

      if (_mapController != null) {
        _activeRouteLine = await _mapController!.addLine(
          LineOptions(
            geometry: route.points,
            lineColor: '#155BDF',
            lineWidth: 6.0,
            lineOpacity: 0.9,
            lineJoin: 'round',
          ),
        );

        final lats = route.points.map((p) => p.latitude).toList();
        final lngs = route.points.map((p) => p.longitude).toList();
        await _mapController!.animateCamera(
          CameraUpdate.newLatLngBounds(
            LatLngBounds(
              southwest: LatLng(lats.reduce(min), lngs.reduce(min)),
              northeast: LatLng(lats.reduce(max), lngs.reduce(max)),
            ),
            left: 40,
            top: 160,
            right: 40,
            bottom: 200 + bottomPadding,
          ),
        );
      }

      if (!mounted) return;
      setState(() {
        _activeRouteInfo = route;
        _selectedBuilding = building;
      });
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
    if (_activeRouteLine != null && _mapController != null) {
      try {
        await _mapController!.removeLine(_activeRouteLine!);
      } catch (_) {}
      _activeRouteLine = null;
    }
    if (mounted) {
      setState(() {
        _activeRouteInfo = null;
      });
    }
  }

  Widget _buildActiveRouteCard() {
    final route = _activeRouteInfo!;
    final building = _selectedBuilding;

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
                  color: const Color(0xFF155BDF),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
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
                        color: Color(0xFF142540),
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
                              color: Color(0xFF155BDF),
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
                              color: Color(0xFF9AA5B8),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            route.durationText,
                            style: const TextStyle(
                              color: Color(0xFF61718A),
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
      (Icons.map_rounded, 'Bản đồ'),
      (Icons.search_rounded, 'Tìm'),
      (Icons.auto_awesome_rounded, 'Trợ lý'),
      (Icons.confirmation_number_outlined, 'Ưu đãi'),
      (Icons.favorite_border_rounded, 'Đã lưu'),
      (Icons.person_outline_rounded, 'Tôi'),
    ];

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Container(
        height: 72 + MediaQuery.paddingOf(context).bottom,
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFFE9EDF4))),
        ),
        child: Row(
          children: List.generate(items.length, (index) {
            final selected = index == _selectedNavigationIndex;
            return Expanded(
              child: InkWell(
                onTap: () {
                  setState(() => _selectedNavigationIndex = index);
                  if (index != 0 && index != 2 && index != 5) {
                    _showComingSoon(items[index].$2);
                  }
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      items[index].$1,
                      size: 23,
                      color: selected ? _primary : const Color(0xFF9AA5B8),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      items[index].$2,
                      style: TextStyle(
                        color: selected ? _primary : const Color(0xFF9AA5B8),
                        fontSize: 10.5,
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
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
      color: const Color(0xFFF3F7FC),
      child: CustomPaint(
        painter: _MapGridPainter(),
        child: const Center(
          child: Padding(
            padding: EdgeInsets.only(bottom: 80),
            child: Text(
              'Chưa cấu hình GOONG_MAPTILES_KEY',
              style: TextStyle(color: Color(0xFF7B879A), fontSize: 12),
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
  canvas.drawPath(pin, ui.Paint()..color = const ui.Color(0xFF155BDF));
  canvas.drawCircle(
    const ui.Offset(32, 30),
    19,
    ui.Paint()..color = const ui.Color(0xFFFFFFFF),
  );

  final buildingPaint = ui.Paint()..color = const ui.Color(0xFF155BDF);
  canvas.drawRRect(
    ui.RRect.fromRectAndRadius(
      const ui.Rect.fromLTWH(22, 18, 20, 25),
      const ui.Radius.circular(2),
    ),
    buildingPaint,
  );
  final windowPaint = ui.Paint()..color = const ui.Color(0xFFFFFFFF);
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
        color: selected ? const Color(0xFFE9F1FF) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: selected
                    ? const Color(0xFFBFD3FF)
                    : const Color(0xFFE2E7EF),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 17,
                  color:
                      iconColor ??
                      (selected
                          ? const Color(0xFF155BDF)
                          : const Color(0xFF68758A)),
                ),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    color: selected
                        ? const Color(0xFF155BDF)
                        : const Color(0xFF4F5D72),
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
  });
  final IconData icon;
  final VoidCallback onTap;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      elevation: 4,
      shadowColor: const Color(0x33102A56),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(
            icon,
            color: iconColor ?? const Color(0xFF415069),
            size: 21,
          ),
        ),
      ),
    );
  }
}
