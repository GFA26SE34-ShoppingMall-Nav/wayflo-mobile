import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'package:wayflo_mobile/features/promotions/presentation/poi_promotions_section.dart';

class SearchPromotionResults extends StatefulWidget {
  const SearchPromotionResults({super.key, this.buildingId, this.loader});
  final String? buildingId;
  final Future<PromotionFeedPage> Function(int page)? loader;
  @override
  State<SearchPromotionResults> createState() => _SearchPromotionResultsState();
}

class _SearchPromotionResultsState extends State<SearchPromotionResults> {
  final _items = <StorePromotion>[];
  bool _loading = false, _failed = false, _more = true, _all = false;
  int _page = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final result =
          await (widget.loader?.call(_page) ??
              ApiPromotionSource(
                AppDependencies.dioClient.dio,
              ).discover(page: _page, buildingId: widget.buildingId));
      if (!mounted) return;
      setState(() {
        final known = _items.map((p) => p.id).toSet();
        _items.addAll(result.items.where((p) => known.add(p.id)));
        _more = result.hasMore;
        _page++;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unique = <String, StorePromotion>{};
    for (final p in _items) {
      unique.putIfAbsent('${p.buildingId}/${p.poiId}', () => p);
    }
    final preview = unique.values.take(5).toList();
    final scale = MediaQuery.textScalerOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Ưu đãi nổi bật',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
            ),
            if (!_all && (_items.isNotEmpty || _more))
              TextButton(
                onPressed: () => setState(() => _all = true),
                child: const Text('Xem tất cả'),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (!_all && preview.isNotEmpty)
          SizedBox(
            height: 110 + 48 + scale.scale(15) * 3 + scale.scale(13) * 2,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: preview.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) =>
                  SizedBox(width: 200, child: _card(preview[index])),
            ),
          ),
        if (_all)
          for (final p in _items)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _card(p),
            ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Đang tải ưu đãi…'),
          ),
        if (_failed)
          TextButton(
            onPressed: _load,
            child: const Text('Chưa tải được ưu đãi. Thử lại'),
          ),
        if (!_loading && !_failed && _items.isEmpty && !_more)
          const Text('Chưa có ưu đãi đang diễn ra.'),
        if (!_loading && !_failed && _more)
          TextButton(
            onPressed: () {
              setState(() => _all = true);
              _load();
            },
            child: const Text('Xem thêm ưu đãi'),
          ),
      ],
    );
  }

  Widget _card(StorePromotion p) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: WfDashColors.cardBorder),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () {
        FocusScope.of(context).unfocus();
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                PromotionDetailsPage(promotion: p, poiName: p.poiName),
          ),
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppImageThumbnail(
            url: p.bannerUrl,
            width: double.infinity,
            height: 110,
            radius: 0,
            icon: Icons.local_offer_outlined,
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.poiName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  p.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.3,
                    color: WfDashColors.primary,
                  ),
                ),
                if (p.buildingName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    p.buildingName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      color: WfDashColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
