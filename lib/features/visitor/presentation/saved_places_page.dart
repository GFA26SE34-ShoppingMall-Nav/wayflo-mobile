import 'visitor_flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'visitor_editorial_ui.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_source.dart';
import '../data/visitor_poi_source.dart';
import 'visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/visitor_tab_ui.dart';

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
  final _removing = <String>{};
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

  Future<void> _remove(String id, {required bool building}) async {
    final key = '${building ? 'building' : 'poi'}:$id';
    if (!_removing.add(key)) return;
    setState(() {});
    try {
      final source = widget.favorites ?? AppDependencies.favorites;
      if (building) {
        await source.setBuilding(id, false);
      } else {
        await source.setPoi(id, false);
      }
      if (mounted) {
        setState(() {
          if (building) {
            _buildings.removeWhere((b) => b.id == id);
          } else {
            _pois.removeWhere((p) => p.id == id);
          }
        });
      }
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Chưa bỏ lưu được. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _removing.remove(key));
    }
  }

  @override
  Widget build(BuildContext context) => VisitorEditorialPage(
    title: 'Đã lưu',
    action: WayFloIconButton(
      label: 'Tải lại danh sách',
      onPressed: _loading ? null : _load,
      icon: Icons.refresh_rounded,
    ),
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: VisitorTextTabs(
            labels: const ['Tất cả', 'Tòa nhà', 'Địa điểm'],
            selected: _tab,
            onSelected: (index) => setState(() => _tab = index),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  sliver: SliverList.list(
                    children: [
                      if (_loading) const FlowListSkeleton(),
                      if (_error != null)
                        VisitorConnectionNotice(
                          title: 'Chưa tải được danh sách',
                          message: _error!,
                          onRetry: _loading ? null : _load,
                        ),
                      if (!_loading && (_tab == 0 || _tab == 1)) ...[
                        for (final building in _buildings)
                          _SavedPlaceCard(
                            title: building.name,
                            subtitle: building.address,
                            icon: Icons.apartment_rounded,
                            imageUrl:
                                building.images.firstOrNull ?? building.logoUrl,
                            onRemove:
                                _removing.contains('building:${building.id}')
                                ? null
                                : () => _remove(building.id, building: true),
                            onTap: () => widget.onBuilding(building),
                          ),
                      ],
                      if (!_loading && _unavailable > 0)
                        const Padding(
                          padding: EdgeInsets.all(WayFloTokens.space16),
                          child: Text(
                            'Một số nơi đã lưu hiện không còn khả dụng.',
                            style: WayFloTypography.subheadline,
                          ),
                        ),
                      if (!_loading && (_tab == 0 || _tab == 2))
                        for (final poi in _pois)
                          _SavedPlaceCard(
                            title: poi.name,
                            subtitle: poi.locationLabel,
                            imageUrl: poi.metadata.images.firstOrNull,
                            onRemove: _removing.contains('poi:${poi.id}')
                                ? null
                                : () => _remove(poi.id, building: false),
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
                    ],
                  ),
                ),
                if (!_loading &&
                    _error == null &&
                    (_tab == 0
                        ? _buildings.isEmpty && _pois.isEmpty
                        : _tab == 1
                        ? _buildings.isEmpty
                        : _pois.isEmpty))
                  VisitorFillSpace(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Center(
                          child: VisitorEmptyState(
                            kind: VisitorArtworkKind.saved,
                            title: _tab == 1
                                ? 'Chưa lưu tòa nhà nào'
                                : 'Chưa lưu địa điểm nào',
                            message:
                                'Chạm biểu tượng trái tim để giữ lại nơi bạn yêu thích.',
                            action: 'Khám phá bản đồ',
                            onAction: widget.onExplore,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.fromLTRB(20, 24, 20, 28),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.cloud_done_outlined,
                                size: 20,
                                color: WayFloTokens.textSecondary,
                              ),
                              SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Đồng bộ với tài khoản của bạn',
                                  textAlign: TextAlign.center,
                                  style: WayFloTypography.caption,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _SavedPlaceCard extends StatelessWidget {
  const _SavedPlaceCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.onRemove,
    this.imageUrl,
    this.icon = Icons.storefront_outlined,
  });
  final String title, subtitle;
  final String? imageUrl;
  final IconData icon;
  final VoidCallback onTap;
  final VoidCallback? onRemove;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: WayFloTokens.radiusCard,
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (imageUrl?.isNotEmpty == true)
              AspectRatio(
                aspectRatio: 16 / 9,
                child: AppImageThumbnail(
                  url: imageUrl,
                  width: double.infinity,
                  height: double.infinity,
                  icon: icon,
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (imageUrl?.isNotEmpty != true) ...[
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: WayFloTokens.bgTint,
                        borderRadius: WayFloTokens.radiusControl,
                      ),
                      child: Icon(
                        icon,
                        size: 22,
                        color: WayFloTokens.brandBlue,
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: WayFloTypography.headline),
                        const SizedBox(height: 6),
                        Text(subtitle, style: WayFloTypography.footnote),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Bỏ lưu $title',
                    onPressed: onRemove,
                    icon: const Icon(
                      Icons.favorite_rounded,
                      size: 22,
                      color: WayFloTokens.brandBlue,
                    ),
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
