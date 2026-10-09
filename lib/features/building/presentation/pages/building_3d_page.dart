import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';

/// Mock model representing a Point of Interest (POI) / Shop inside a building floor.
class MockPoiItem {
  const MockPoiItem({
    required this.id,
    required this.name,
    required this.floorName,
    required this.category,
    required this.icon,
    required this.rating,
    required this.openingHours,
    required this.roomNumber,
    this.distanceText = '15m',
    this.isOpen = true,
  });

  final String id;
  final String name;
  final String floorName;
  final String category;
  final IconData icon;
  final double rating;
  final String openingHours;
  final String roomNumber;
  final String distanceText;
  final bool isOpen;
}

/// Native mobile shell for 3D Building Viewer with Interactive Floor Bar & POI Search.
class Building3DPage extends StatefulWidget {
  const Building3DPage({super.key, required this.building});

  final BuildingModel building;

  @override
  State<Building3DPage> createState() => _Building3DPageState();
}

class _Building3DPageState extends State<Building3DPage> {
  static const _blue = Color(0xFF2B6ED8);
  static const _ink = Color(0xFF142540);
  static const _muted = Color(0xFF61718A);
  static const _bgLight = Color(0xFFF3F6FB);

  final TextEditingController _searchController = TextEditingController();

  bool _exploreVisible = true;
  String _selectedFloor = 'Tầng 1';
  String _selectedCategory = 'Tất cả';
  String _searchQuery = '';
  MockPoiItem? _selectedPoi;
  bool _isStaffMode = false;
  bool _searchEnabled = false;

  final List<String> _floors = const [
    'Toàn tòa nhà',
    'Tầng 4',
    'Tầng 3',
    'Tầng 2',
    'Tầng 1',
    'Trệt',
    'Hầm B1',
  ];

  final List<String> _categories = const [
    'Tất cả',
    'Ẩm thực',
    'Thời trang',
    'Công nghệ',
    'Thang máy',
    'WC',
  ];

  final List<MockPoiItem> _mockPois = const [
    MockPoiItem(
      id: 'poi-1',
      name: 'Highlands Coffee',
      floorName: 'Tầng 1',
      category: 'Ẩm thực',
      icon: Icons.coffee_rounded,
      rating: 4.8,
      openingHours: '07:00 – 22:30',
      roomNumber: 'F1-02',
      distanceText: '15 m',
    ),
    MockPoiItem(
      id: 'poi-2',
      name: 'Zara Fashion',
      floorName: 'Tầng 1',
      category: 'Thời trang',
      icon: Icons.checkroom_rounded,
      rating: 4.7,
      openingHours: '09:00 – 22:00',
      roomNumber: 'F1-15',
      distanceText: '25 m',
    ),
    MockPoiItem(
      id: 'poi-3',
      name: 'Samsung Store',
      floorName: 'Tầng 1',
      category: 'Công nghệ',
      icon: Icons.smartphone_rounded,
      rating: 4.9,
      openingHours: '09:00 – 21:30',
      roomNumber: 'F1-08',
      distanceText: '30 m',
    ),
    MockPoiItem(
      id: 'poi-4',
      name: 'Nike Store',
      floorName: 'Tầng 2',
      category: 'Thời trang',
      icon: Icons.sports_kabaddi_rounded,
      rating: 4.8,
      openingHours: '09:00 – 22:00',
      roomNumber: 'F2-04',
      distanceText: '45 m',
    ),
    MockPoiItem(
      id: 'poi-5',
      name: 'Haidilao Hotpot',
      floorName: 'Tầng 3',
      category: 'Ẩm thực',
      icon: Icons.soup_kitchen_rounded,
      rating: 4.9,
      openingHours: '10:00 – 23:00',
      roomNumber: 'F3-01',
      distanceText: '60 m',
    ),
    MockPoiItem(
      id: 'poi-6',
      name: 'Cụm Thang máy & Thang cuốn',
      floorName: 'Tầng 1',
      category: 'Thang máy',
      icon: Icons.elevator_rounded,
      rating: 5.0,
      openingHours: '24/7',
      roomNumber: 'Khu A',
      distanceText: '10 m',
    ),
    MockPoiItem(
      id: 'poi-7',
      name: 'Khu Vệ sinh Nam & Nữ',
      floorName: 'Tầng 1',
      category: 'WC',
      icon: Icons.wc_rounded,
      rating: 4.9,
      openingHours: '24/7',
      roomNumber: 'Khu C',
      distanceText: '20 m',
    ),
    MockPoiItem(
      id: 'poi-8',
      name: 'Bãi đỗ xe Máy & Ô tô',
      floorName: 'Hầm B1',
      category: 'Thang máy',
      icon: Icons.local_parking_rounded,
      rating: 4.6,
      openingHours: '24/7',
      roomNumber: 'Zone B1',
      distanceText: '80 m',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  BuildingModel get building => widget.building;

  List<MockPoiItem> get _filteredPois {
    return _mockPois.where((poi) {
      final matchesFloor = _selectedFloor == 'Toàn tòa nhà' ||
          _selectedFloor == 'Tất cả' ||
          poi.floorName == _selectedFloor;
      final matchesCategory = _selectedCategory == 'Tất cả' || poi.category == _selectedCategory;
      final matchesSearch = _searchQuery.isEmpty ||
          poi.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          poi.roomNumber.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesFloor && matchesCategory && matchesSearch;
    }).toList();
  }

  void _selectPoi(MockPoiItem poi) {
    setState(() {
      _selectedPoi = poi;
      _selectedFloor = poi.floorName;
    });
    AppTopNotification.showInfo(
      context,
      'Đã định vị 3D: ${poi.name} (${poi.floorName})',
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
                title: Text('Xoay và di chuyển', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Kéo một ngón để xoay, hai ngón để di chuyển.'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ContainerBadge(icon: Icons.pinch_outlined),
                title: Text('Phóng to và thu nhỏ', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Chụm hoặc tách hai ngón để đổi góc nhìn.'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: ContainerBadge(icon: Icons.touch_app_outlined),
                title: Text('Chọn địa điểm & POI', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('Chạm phòng hoặc gian hàng để xem thông tin chỉ đường 3D.'),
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
                  child: const Text('Đã hiểu', style: TextStyle(fontWeight: FontWeight.w700)),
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
    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        foregroundColor: _ink,
        elevation: 0.5,
        leading: IconButton(
          tooltip: 'Quay lại bản đồ',
          onPressed: () => Navigator.pop(context),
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
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: _ink),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.pin_drop_rounded, size: 12, color: _blue),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '$_selectedFloor · ${building.address.isEmpty ? "Bản đồ trong nhà" : building.address}',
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
            tooltip: _isStaffMode ? 'Chế độ Nhân viên (Active)' : 'Chế độ Khách tham quan',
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
              _isStaffMode ? Icons.admin_panel_settings_rounded : Icons.person_outline_rounded,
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
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            // 3D Canvas Area (Expands to fill available space)
            Expanded(
              child: Stack(
                children: [
                  // 3D Canvas Background
                  Positioned.fill(
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0xFFEBF2FE), Color(0xFFF4F7FC)],
                        ),
                      ),
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x1F2B6ED8),
                                      blurRadius: 16,
                                      offset: Offset(0, 4),
                                    ),
                                  ],
                                  border: Border.all(color: const Color(0xFFD6E4FB), width: 2.5),
                                ),
                                child: Icon(
                                  _selectedPoi != null
                                      ? _selectedPoi!.icon
                                      : Icons.view_in_ar_rounded,
                                  size: 36,
                                  color: _blue,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _selectedPoi != null
                                    ? 'Đang xem: ${_selectedPoi!.name}'
                                    : (_selectedFloor == 'Toàn tòa nhà'
                                        ? 'Góc nhìn toàn tòa nhà 3D'
                                        : 'Không gian 3D chưa được kết nối'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: _ink,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _selectedPoi != null
                                    ? 'Phòng ${_selectedPoi!.roomNumber} · ${_selectedPoi!.floorName}'
                                    : 'Mô hình, tầng và địa điểm sẽ hiển thị tại đây khi trình xem 3D được kết nối.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: _muted, fontSize: 11, height: 1.3),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Top Left Floor Chip Indicator
                  Positioned(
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
                            _selectedFloor,
                            style: const TextStyle(
                              color: _ink,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Right Floating Floor Bar
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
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
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: _floors.map((floor) {
                          final selected = floor == _selectedFloor;
                          final shortLabel = floor == 'Toàn tòa nhà'
                              ? 'ALL'
                              : floor
                                  .replaceAll('Tầng ', 'F')
                                  .replaceAll('Trệt', 'G')
                                  .replaceAll('Hầm ', '');
                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedFloor = floor;
                                if (floor == 'Toàn tòa nhà') _selectedPoi = null;
                              });
                              AppTopNotification.showInfo(
                                context,
                                'Đã chuyển sang $floor',
                              );
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              margin: const EdgeInsets.symmetric(vertical: 1),
                              width: 36,
                              height: 28,
                              decoration: BoxDecoration(
                                color: selected ? _blue : Colors.transparent,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Center(
                                child: Text(
                                  shortLabel,
                                  style: TextStyle(
                                    color: selected ? Colors.white : _ink,
                                    fontSize: 10,
                                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                  // Bottom Right View Controls (Xem tổng thể tòa nhà & Đặt lại góc nhìn 3D)
                  Positioned(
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
                              setState(() {
                                _selectedPoi = null;
                                _selectedFloor = 'Toàn tòa nhà';
                              });
                              AppTopNotification.showInfo(
                                context,
                                'Đã chuyển sang góc nhìn tổng thể toàn tòa nhà',
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              child: const Row(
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
                            constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                            padding: EdgeInsets.zero,
                            onPressed: () {
                              setState(() => _selectedPoi = null);
                              AppTopNotification.showInfo(
                                context,
                                'Đã đặt lại góc nhìn tòa nhà',
                              );
                            },
                            icon: const Icon(Icons.center_focus_strong_rounded, color: _blue, size: 18),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Bottom Explore & POI Search Section
            if (!_exploreVisible)
              Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: () => setState(() => _exploreVisible = true),
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    minimumSize: const Size(double.infinity, 44),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  icon: const Icon(Icons.layers_outlined, size: 18),
                  label: const Text('Khám phá tòa nhà', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                ),
              ),

            if (_exploreVisible)
              Flexible(
                flex: 0,
                child: Dismissible(
                  key: const ValueKey('building-3d-explore-sheet'),
                  direction: DismissDirection.down,
                  dismissThresholds: const {DismissDirection.down: 0.2},
                  onDismissed: (_) => setState(() => _exploreVisible = false),
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 280),
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x1F142540),
                          blurRadius: 14,
                          offset: Offset(0, -3),
                        ),
                      ],
                    ),
                    child: SingleChildScrollView(
                      physics: const ClampingScrollPhysics(),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 32,
                              height: 4,
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCE3EC),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'Khám phá tòa nhà',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: _ink,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEBF2FE),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${_filteredPois.length} địa điểm',
                                  style: const TextStyle(color: _blue, fontSize: 10, fontWeight: FontWeight.w800),
                                ),
                              ),
                              if (_isStaffMode) ...[
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFF3E0),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0xFFFFB74D)),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.security_rounded, size: 11, color: Color(0xFFE65100)),
                                      SizedBox(width: 3),
                                      Text(
                                        'Staff',
                                        style: TextStyle(
                                          color: Color(0xFFE65100),
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                          if (building.address.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              building.address,
                              style: const TextStyle(color: _muted, fontSize: 11, height: 1.3),
                            ),
                          ],
                          const SizedBox(height: 8),

                          // Search Bar TextField
                          TextField(
                            controller: _searchController,
                            enabled: _searchEnabled,
                            onChanged: (val) => setState(() => _searchQuery = val),
                            decoration: InputDecoration(
                              hintText: 'Tìm phòng, cửa hàng, tiện ích',
                              hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF9AA6B8)),
                              prefixIcon: GestureDetector(
                                onTap: () => setState(() => _searchEnabled = !_searchEnabled),
                                child: const Icon(Icons.search_rounded, color: _blue, size: 19),
                              ),
                              suffixIcon: _searchQuery.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(Icons.clear_rounded, size: 16),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _searchQuery = '');
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: const Color(0xFFF3F6FA),
                              contentPadding: const EdgeInsets.symmetric(vertical: 8),
                              disabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: Color(0xFFD6E4FB)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: _blue, width: 1.5),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Category Chips
                          SizedBox(
                            height: 28,
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: _categories.length,
                              itemBuilder: (context, index) {
                                final cat = _categories[index];
                                final selected = cat == _selectedCategory;
                                return Padding(
                                  padding: const EdgeInsets.only(right: 5),
                                  child: ChoiceChip(
                                    label: Text(cat),
                                    selected: selected,
                                    onSelected: (_) => setState(() => _selectedCategory = cat),
                                    selectedColor: const Color(0xFFEBF2FE),
                                    backgroundColor: const Color(0xFFF3F6FA),
                                    side: BorderSide(color: selected ? _blue : Colors.transparent),
                                    labelStyle: TextStyle(
                                      color: selected ? _blue : _ink,
                                      fontSize: 10,
                                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 4),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 8),

                          // POI List
                          SizedBox(
                            height: 110,
                            child: _filteredPois.isEmpty
                                ? const Center(
                                    child: Text(
                                      'Chưa có dữ liệu tầng từ trình xem 3D.',
                                      style: TextStyle(color: _muted, fontSize: 12),
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: _filteredPois.length,
                                    separatorBuilder: (context, index) => const SizedBox(height: 6),
                                    itemBuilder: (context, index) {
                                      final poi = _filteredPois[index];
                                      final isSelected = _selectedPoi?.id == poi.id;
                                      return InkWell(
                                        onTap: () => _selectPoi(poi),
                                        borderRadius: BorderRadius.circular(12),
                                        child: AnimatedContainer(
                                          duration: const Duration(milliseconds: 180),
                                          padding: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: isSelected ? const Color(0xFFF0F5FD) : const Color(0xFFF8FAFC),
                                            borderRadius: BorderRadius.circular(12),
                                            border: Border.all(
                                              color: isSelected ? _blue : const Color(0xFFE5EBF4),
                                              width: isSelected ? 1.5 : 1.0,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Container(
                                                width: 32,
                                                height: 32,
                                                decoration: BoxDecoration(
                                                  color: isSelected ? _blue : const Color(0xFFEBF2FE),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: Icon(
                                                  poi.icon,
                                                  color: isSelected ? Colors.white : _blue,
                                                  size: 18,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      poi.name,
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        color: _ink,
                                                        fontSize: 12,
                                                        fontWeight: FontWeight.w800,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 1),
                                                    Text(
                                                      '${poi.roomNumber} · ${poi.floorName} · ${poi.distanceText}',
                                                      maxLines: 1,
                                                      overflow: TextOverflow.ellipsis,
                                                      style: const TextStyle(fontSize: 10, color: _muted),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              FilledButton(
                                                onPressed: () => _selectPoi(poi),
                                                style: FilledButton.styleFrom(
                                                  backgroundColor: isSelected ? _blue : const Color(0xFFEBF2FE),
                                                  foregroundColor: isSelected ? Colors.white : _blue,
                                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                                  minimumSize: Size.zero,
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                  shape: RoundedRectangleBorder(
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                ),
                                                child: Text(
                                                  isSelected ? 'Đang xem' : 'Định vị 3D',
                                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                        ],
                      ),
                    ),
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
        color: const Color(0xFFEBF2FE),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: const Color(0xFF2B6ED8), size: 20),
    );
  }
}
