import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';

/// Native mobile shell. The web canvas and its bridge will be connected here
/// once the mobile viewer URL and floor/POI contract are available.
class Building3DPage extends StatefulWidget {
  const Building3DPage({super.key, required this.building});

  final BuildingModel building;

  @override
  State<Building3DPage> createState() => _Building3DPageState();
}

class _Building3DPageState extends State<Building3DPage> {
  bool _exploreVisible = true;
  BuildingModel get building => widget.building;
  static const _blue = Color(0xFF2B6ED8);
  static const _ink = Color(0xFF142540);
  static const _muted = Color(0xFF61718A);

  void _showHelp(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Khám phá không gian 3D',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Text(
                'Các thao tác sẽ khả dụng sau khi kết nối trình xem 3D.',
                style: TextStyle(color: _muted, height: 1.5),
              ),
              const SizedBox(height: 16),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.swipe_outlined, color: _blue),
                title: Text('Xoay và di chuyển'),
                subtitle: Text('Kéo một ngón để xoay, hai ngón để di chuyển.'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.pinch_outlined, color: _blue),
                title: Text('Phóng to và thu nhỏ'),
                subtitle: Text('Chụm hoặc tách hai ngón để đổi góc nhìn.'),
              ),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.touch_app_outlined, color: _blue),
                title: Text('Chọn địa điểm'),
                subtitle: Text('Chạm phòng hoặc tiện ích để xem thông tin.'),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(backgroundColor: _blue),
                  child: const Text('Đã hiểu'),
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
      backgroundColor: const Color(0xFFF3F6FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        foregroundColor: _ink,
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
              building.name.isEmpty ? 'Tòa nhà' : building.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const Text(
              'Bản đồ trong nhà',
              style: TextStyle(fontSize: 12, color: _muted),
            ),
          ],
        ),
        actions: [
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
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: Column(
              children: [
                // Reserved for the edge-to-edge WebView, not a fake model.
                ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight:
                        (constraints.maxHeight - (_exploreVisible ? 230 : 80))
                            .clamp(300.0, 900.0),
                  ),
                  child: Stack(
                    children: [
                      const Positioned(
                        top: 20,
                        left: 20,
                        child: Chip(
                          avatar: Icon(
                            Icons.layers_outlined,
                            size: 18,
                            color: _blue,
                          ),
                          label: Text('Toàn tòa nhà'),
                          backgroundColor: Colors.white,
                          side: BorderSide(color: Color(0xFFE0E7F0)),
                        ),
                      ),
                      Center(
                        heightFactor: 1,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(32, 72, 32, 72),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE4EDFC),
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.view_in_ar_rounded,
                                  size: 48,
                                  color: _blue,
                                ),
                              ),
                              const SizedBox(height: 20),
                              const Text(
                                'Không gian 3D chưa được kết nối',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: _ink,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                'Mô hình, tầng và địa điểm sẽ hiển thị tại đây '
                                'khi trình xem 3D được kết nối.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: _muted, height: 1.5),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Positioned(
                        bottom: 12,
                        right: 16,
                        child: Row(
                          children: [
                            _CanvasControl(
                              Icons.center_focus_strong_outlined,
                              'Đặt lại góc nhìn — chưa kết nối 3D',
                            ),
                            SizedBox(width: 8),
                            _CanvasControl(
                              Icons.apartment_rounded,
                              'Xem toàn tòa nhà — chưa kết nối 3D',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_exploreVisible)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: FilledButton.icon(
                      onPressed: () => setState(() => _exploreVisible = true),
                      style: FilledButton.styleFrom(backgroundColor: _blue),
                      icon: const Icon(Icons.layers_outlined),
                      label: const Text('Khám phá tòa nhà'),
                    ),
                  ),
                if (_exploreVisible)
                  Dismissible(
                    key: const ValueKey('building-3d-explore-sheet'),
                    direction: DismissDirection.down,
                    dismissThresholds: const {DismissDirection.down: 0.2},
                    onDismissed: (_) => setState(() => _exploreVisible = false),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Color(0x090E2850),
                            blurRadius: 24,
                            offset: Offset(0, -4),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(
                            child: Container(
                              width: 36,
                              height: 4,
                              decoration: BoxDecoration(
                                color: const Color(0xFFDCE3EC),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          const Text(
                            'Khám phá tòa nhà',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                            ),
                          ),
                          if (building.address.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              building.address,
                              style: const TextStyle(
                                color: _muted,
                                height: 1.5,
                                fontSize: 13,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          const Text(
                            'CHỌN TẦNG',
                            style: TextStyle(
                              fontSize: 11,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w700,
                              color: _muted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Chưa có dữ liệu tầng từ trình xem 3D.',
                            style: TextStyle(color: _muted, fontSize: 13),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            enabled: false,
                            decoration: InputDecoration(
                              hintText: 'Tìm phòng, cửa hàng, tiện ích',
                              hintStyle: const TextStyle(fontSize: 13),
                              prefixIcon: const Icon(Icons.search_rounded),
                              filled: true,
                              fillColor: const Color(0xFFF3F6FA),
                              disabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ],
                      ),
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

class _CanvasControl extends StatelessWidget {
  const _CanvasControl(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    borderRadius: BorderRadius.circular(14),
    child: IconButton(
      tooltip: label,
      onPressed: null,
      icon: Icon(icon),
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
    ),
  );
}
