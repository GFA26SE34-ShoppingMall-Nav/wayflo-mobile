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
      final feed = await loadVisitorOfferFeed(
        widget.source ?? ApiVisitorOfferSource(AppDependencies.dioClient.dio),
        unique,
      );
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
    return VisitorPage(
      background: 'bag-ice-portrait.png',
      title: 'Ưu đãi',
      subtitle: 'Các chương trình được cửa hàng công bố',
      child: Material(
        type: MaterialType.transparency,
        child: RefreshIndicator(
          onRefresh: _live ? _load : () async {},
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            children: [
              TextField(
                onChanged: (value) => setState(() => _query = value),
                decoration: const InputDecoration(
                  hintText: 'Tìm ưu đãi, cửa hàng, tòa nhà…',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final (index, label) in [
                    'Tất cả',
                    'Đang diễn ra',
                    'Sắp diễn ra',
                  ].indexed)
                    ChoiceChip(
                      label: Text(label),
                      selected: _filter == index,
                      onSelected: (_) => setState(() => _filter = index),
                    ),
                ],
              ),
              if (_live)
                TextButton.icon(
                  onPressed: _loading ? null : _load,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tải lại ưu đãi'),
                ),
              if (_warning != null) DiscoveryNotice(_warning!),
              const SizedBox(height: 16),
              if (_loading)
                const FlowListSkeleton()
              else if (_error != null)
                VisitorStateCard(
                  icon: Icons.cloud_off_outlined,
                  title: 'Không thể tải ưu đãi',
                  message: _error!,
                  action: 'Thử lại',
                  onAction: _load,
                )
              else if (offers.isEmpty)
                VisitorStateCard(
                  icon: Icons.confirmation_number_outlined,
                  title: 'Chưa có ưu đãi',
                  message:
                      'Thử bộ lọc khác hoặc quay lại khi cửa hàng công bố chương trình mới.',
                  action: 'Khám phá tòa nhà',
                  onAction: widget.onExplore,
                )
              else
                for (final offer in offers)
                  FlowFeedCard(
                    title: offer.title,
                    subtitle: '${offer.merchantName} · ${offer.buildingName}',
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
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
