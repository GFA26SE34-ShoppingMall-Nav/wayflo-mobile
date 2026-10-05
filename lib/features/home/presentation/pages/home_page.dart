import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/constants/goong_config.dart';
import 'package:wayflo_mobile/core/location/device_location.dart';
import 'package:wayflo_mobile/core/location/location_request_result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/assistant/presentation/pages/ai_assistant_page.dart';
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
  int _selectedNavigationIndex = 0;
  Key _mapKey = UniqueKey();
  Timer? _mapLoadTimer;
  bool _mapLoadFailed = false;
  bool _locationPermissionGranted = false;
  bool _isLocating = false;
  LatLng? _locationTarget;

  @override
  void initState() {
    super.initState();
    _startMapLoadTimeout();
    unawaited(_restoreAndRefreshLocation());
  }

  @override
  void dispose() {
    _mapLoadTimer?.cancel();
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
    if (_mapLoadFailed && mounted) {
      setState(() => _mapLoadFailed = false);
    }
  }

  void _retryMap() {
    _mapController = null;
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
      await _useLocation(savedLocation, updatePermission: false);
    }

    final result = await AppDependencies.locationService.getCurrentLocation(
      requestPermission: false,
    );
    if (!mounted || result.status != LocationRequestStatus.success) return;

    await _useLocation(result.location!, updatePermission: true);
  }

  Future<void> _moveToCurrentArea() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);

    final result = await AppDependencies.locationService.getCurrentLocation(
      requestPermission: true,
    );
    if (!mounted) return;

    setState(() => _isLocating = false);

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
  }

  Future<void> _useLocation(
    DeviceLocation location, {
    required bool updatePermission,
  }) async {
    final target = LatLng(location.latitude, location.longitude);
    if (mounted) {
      setState(() {
        _locationTarget = target;
        if (updatePermission) _locationPermissionGranted = true;
      });
    }
    await _centerMapOn(target);
  }

  Future<void> _centerMapOn(LatLng target) async {
    await _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(CameraPosition(target: target, zoom: 16)),
    );
  }

  void _onMapCreated(MapLibreMapController controller) {
    _mapController = controller;
    final target = _locationTarget;
    if (target != null) unawaited(_centerMapOn(target));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FD),
      body: Stack(
        children: [
          if (_selectedNavigationIndex == 4)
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
            _buildAiButton(),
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
      attributionButtonMargins: Point(8, 90),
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
                    child: GestureDetector(
                      onTap: () => _showComingSoon('Tìm kiếm địa điểm'),
                      child: const Text(
                        'Tìm tòa nhà, gian hàng, dịch vụ...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Color(0xFF8792A8),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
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

  Widget _buildAiButton() {
    return Positioned(
      left: 16,
      bottom: 99 + MediaQuery.paddingOf(context).bottom,
      child: InkWell(
        onTap: () => setState(() => _selectedNavigationIndex = 2),
        borderRadius: BorderRadius.circular(24),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: const [
              BoxShadow(
                color: Color(0x24102A56),
                blurRadius: 14,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: const Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: Color(0xFFE7EEFF),
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: _primary,
                  size: 17,
                ),
              ),
              SizedBox(width: 8),
              Text(
                'Hỏi trợ lý AI',
                style: TextStyle(
                  color: _primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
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
      (Icons.local_offer_outlined, 'Ưu đãi'),
      (Icons.smart_toy_outlined, 'Tìm kiếm thông minh'),
      (Icons.bookmark_border_rounded, 'Đã lưu'),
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
                  if (index != 0 && index != 2 && index != 4) {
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
