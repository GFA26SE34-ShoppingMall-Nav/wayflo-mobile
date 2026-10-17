import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_source.dart';
import '../data/visitor_poi_source.dart';
import 'visitor_poi_detail_page.dart';
import 'visitor_widgets.dart';

class SavedPlacesPage extends StatefulWidget {
  const SavedPlacesPage({
    super.key,
    required this.onBuilding,
    required this.onExplore,
    this.favorites,
  });
  final ValueChanged<BuildingModel> onBuilding;
  final VoidCallback onExplore;

  /// Where the saved places are kept; the visitor's account unless a test gives another.
  final FavoritesSource? favorites;
  @override
  State<SavedPlacesPage> createState() => _SavedPlacesPageState();
}

class _SavedPlacesPageState extends State<SavedPlacesPage> {
  bool _loading = true;
  String? _error;
  int _tab = 0;
  List<BuildingModel> _buildings = [];
  List<VisitorPoi> _pois = [];
  int _unavailable = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final saved = await (widget.favorites ?? AppDependencies.favorites)
          .list();
      if (mounted) {
        setState(() {
          _pois = [for (final item in saved.pois) item.toVisitorPoi()];
          _unavailable = saved.unavailable;
        });
      }
      // The map needs the whole building (position, photos), which the list
      // does not carry: take it from the buildings the server shows.
      final all = saved.buildings.isEmpty
          ? <BuildingModel>[]
          : await AppDependencies.buildingRemoteDataSource.getBuildings();
      if (!mounted) return;
      final byId = {for (final b in all) b.id: b};
      setState(() {
        // in the order they were saved, the latest first
        _buildings = [
          for (final item in saved.buildings)
            if (byId[item.id] != null) byId[item.id]!,
        ];
        _unavailable += saved.buildings.length - _buildings.length;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Không thể tải đầy đủ danh sách đã lưu. Kiểm tra kết nối rồi thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => VisitorPage(
    background: 'mall-heart-portrait.png',
    title: 'Đã lưu',
    subtitle: 'Những nơi bạn muốn quay lại',
    action: IconButton(
      tooltip: 'Tải lại danh sách',
      onPressed: _loading ? null : _load,
      icon: const Icon(Icons.refresh_rounded, color: WfDashColors.primary),
    ),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              for (var index = 0; index < 2; index++) ...[
                if (index > 0) const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    selected: _tab == index,
                    button: true,
                    child: Material(
                      color: _tab == index
                          ? WfDashColors.primary
                          : Colors.white,
                      borderRadius: WfDashRadius.all,
                      child: InkWell(
                        borderRadius: WfDashRadius.all,
                        onTap: () => setState(() => _tab = index),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          child: Text(
                            index == 0 ? 'Tòa nhà' : 'Địa điểm',
                            textAlign: TextAlign.center,
                            style: WfDashTextStyle.button(
                              color: _tab == index
                                  ? Colors.white
                                  : WfDashColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                const DiscoveryNotice(
                  'Những nơi đã lưu được giữ trong tài khoản của bạn và có thể xem lại trên các thiết bị.',
                ),
                const SizedBox(height: 16),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                if (_error != null)
                  VisitorStateCard(
                    icon: Icons.wifi_off_rounded,
                    title: 'Chưa tải được danh sách',
                    message: _error!,
                    action: 'Thử lại',
                    onAction: _load,
                  ),
                if (!_loading && _tab == 0) ...[
                  for (final building in _buildings)
                    VisitorPlaceTile(
                      title: building.name,
                      subtitle: building.address,
                      icon: Icons.apartment_rounded,
                      imageUrl: building.images.firstOrNull ?? building.logoUrl,
                      badge: '♥ Đã lưu',
                      onTap: () => widget.onBuilding(building),
                    ),
                ],
                if (!_loading && _unavailable > 0)
                  const Padding(
                    padding: EdgeInsets.all(WfDashSpace.cardPadding),
                    child: Text(
                      'Một số nơi đã lưu hiện không còn khả dụng.',
                      style: WfDashTextStyle.body(
                        color: WfDashColors.textSecondary,
                      ),
                    ),
                  ),
                if (!_loading && _tab == 1)
                  for (final poi in _pois)
                    VisitorPlaceTile(
                      title: poi.name,
                      subtitle: poi.locationLabel,
                      badge: '♥ Đã lưu',
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => VisitorPoiDetailPage(
                              poi: poi,
                              favorites: widget.favorites,
                            ),
                          ),
                        );
                        if (mounted) await _load();
                      },
                    ),
                if (!_loading &&
                    _error == null &&
                    (_tab == 0 ? _buildings.isEmpty : _pois.isEmpty))
                  VisitorStateCard(
                    icon: Icons.favorite_border_rounded,
                    title: _tab == 0
                        ? 'Chưa lưu tòa nhà nào'
                        : 'Chưa lưu địa điểm nào',
                    message:
                        'Chạm biểu tượng trái tim trong thông tin địa điểm để giữ lại nơi bạn yêu thích.',
                    action: 'Khám phá bản đồ',
                    onAction: widget.onExplore,
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
