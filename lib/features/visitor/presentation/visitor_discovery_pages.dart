import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
export 'visitor_assistant_page.dart';
import '../data/visitor_offer.dart';
import '../data/visitor_offer_source.dart';
import '../data/visitor_event.dart';
import 'offer_detail_page.dart';
import 'visitor_widgets.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/visitor_tab_ui.dart';

class VisitorOffersPage extends StatefulWidget {
  const VisitorOffersPage({
    super.key,
    required this.onExplore,
    this.offers = const [],
    this.live = false,
    this.source,
    this.buildings = const [],
    this.buildingLoader,
  });
  final VoidCallback onExplore;
  final List<VisitorOffer> offers;
  final bool live;
  final VisitorOfferSource? source;
  final List<BuildingModel> buildings;
  final Future<List<BuildingModel>> Function()? buildingLoader;
  @override
  State<VisitorOffersPage> createState() => _VisitorOffersPageState();
}

class _VisitorOffersPageState extends State<VisitorOffersPage> {
  bool _loading = false;
  String? _error, _warning;
  List<VisitorOffer> _offers = const [];
  int _filter = 0;
  String _query = '';
  bool get _live =>
      widget.live || widget.source != null || widget.buildings.isNotEmpty;
  @override
  void initState() {
    super.initState();
    if (_live) _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
      _warning = null;
    });
    try {
      final buildings = widget.buildings.isNotEmpty
          ? widget.buildings
          : await (widget.buildingLoader ??
                AppDependencies.buildingRemoteDataSource.getBuildings)();
      final unique = {
        for (final b in buildings)
          if (b.id.isNotEmpty) b.id: b,
      }.values.toList();
      final source =
          widget.source ?? ApiVisitorOfferSource(AppDependencies.dioClient.dio);
      final feed = source is ApiVisitorOfferSource
          ? await source.feed(unique)
          : await loadVisitorOfferFeed(source, unique);
      if (unique.isNotEmpty && feed.failedBuildings.length == unique.length) {
        throw StateError('All promotion feeds failed');
      }
      if (!mounted) return;
      setState(() {
        _offers = feed.offers;
        _warning = feed.failedBuildings.isEmpty
            ? null
            : 'Chưa tải được ưu đãi tại ${feed.failedBuildings.map((b) => b.name).join(', ')}.';
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Chưa tải được ưu đãi. Vui lòng thử lại.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final offers = (_live ? _offers : widget.offers)
        .where(
          (o) =>
              (_filter == 0 || (_filter == 1 ? o.isOngoing : !o.isOngoing)) &&
              normalizeEventQuery(
                '${o.title} ${o.merchantName} ${o.buildingName} ${o.floorName ?? ''}',
              ).contains(normalizeEventQuery(_query)),
        )
        .toList();
    return VisitorTabPage(
      title: 'Ưu đãi',
      subtitle: 'Khám phá ưu đãi từ cửa hàng',
      action: _live
          ? IconButton(
              tooltip: 'Tải lại ưu đãi',
              onPressed: _loading ? null : _load,
              icon: const Icon(Icons.refresh_rounded),
            )
          : null,
      child: Material(
        type: MaterialType.transparency,
        child: RefreshIndicator(
          onRefresh: _live ? _load : () async {},
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      TextField(
                        onChanged: (value) => setState(() => _query = value),
                        decoration: const InputDecoration(
                          hintText: 'Tìm ưu đãi, cửa hàng…',
                          prefixIcon: Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: Colors.white,
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.all(Radius.circular(12)),
                            borderSide: BorderSide(color: Color(0xFFE6ECF3)),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      VisitorTextTabs(
                        labels: const ['Tất cả', 'Đang diễn ra', 'Sắp diễn ra'],
                        selected: _filter,
                        onSelected: (index) => setState(() => _filter = index),
                      ),
                      if (_warning != null) DiscoveryNotice(_warning!),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
              if (_loading)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: FlowListSkeleton(),
                  ),
                )
              else if (_error != null)
                SliverToBoxAdapter(
                  child: VisitorStateCard(
                    icon: Icons.cloud_off_outlined,
                    title: 'Không thể tải ưu đãi',
                    message: _error!,
                    action: 'Thử lại',
                    onAction: _load,
                  ),
                )
              else if (offers.isEmpty)
                VisitorFillSpace(
                  child: Center(
                    child: VisitorEmptyState(
                      kind: VisitorArtworkKind.offers,
                      title: 'Chưa có ưu đãi',
                      message: _query.isNotEmpty || _filter != 0
                          ? 'Thử từ khóa hoặc bộ lọc khác để tìm ưu đãi phù hợp.'
                          : 'Ưu đãi từ cửa hàng sẽ xuất hiện tại đây.',
                      action: 'Khám phá tòa nhà',
                      onAction: widget.onExplore,
                    ),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  sliver: SliverList.builder(
                    itemCount: offers.length,
                    itemBuilder: (context, index) {
                      final offer = offers[index];
                      return FlowFeedCard(
                        title: offer.title,
                        subtitle:
                            '${offer.merchantName} · ${offer.buildingName}',
                        imageUrl: offer.bannerUrl,
                        icon: Icons.confirmation_number_outlined,
                        badge: offer.isDemo
                            ? 'DỮ LIỆU XEM TRƯỚC'
                            : offer.isOngoing
                            ? 'Đang diễn ra'
                            : 'Sắp diễn ra',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => OfferDetailPage(offer: offer),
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
    );
  }
}
