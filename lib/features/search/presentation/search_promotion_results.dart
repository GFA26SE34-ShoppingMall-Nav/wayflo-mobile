import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'package:wayflo_mobile/features/promotions/presentation/poi_promotions_section.dart';

class SearchPromotionResults extends StatefulWidget {
  const SearchPromotionResults({
    super.key,
    this.buildingId,
    this.loader,
    this.compactPreview = false,
  });
  final String? buildingId;
  final bool compactPreview;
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
    final preview = unique.values.take(widget.compactPreview ? 2 : 5).toList();
    final scale = MediaQuery.textScalerOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final heading = const Text(
              'Ưu đãi nổi bật',
              style: TextStyle(
                fontSize: WayFloTypography.cardTitleSize,
                fontWeight: WayFloTypography.bold,
              ),
            );
            final more = !_all && (_items.isNotEmpty || _more)
                ? TextButton(
                    onPressed: () => setState(() => _all = true),
                    child: const Text('Xem tất cả'),
                  )
                : null;
            if (MediaQuery.textScalerOf(context).scale(14) > 20) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [heading, ?more],
              );
            }
            return Row(
              children: [
                Expanded(child: heading),
                ?more,
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        if (!_all && preview.isNotEmpty && widget.compactPreview)
          for (final p in preview)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _compactCard(p),
            ),
        if (!_all && preview.isNotEmpty && !widget.compactPreview)
          SizedBox(
            height: 96 + 42 + scale.scale(14) * 3 + scale.scale(12),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: preview.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (context, index) =>
                  SizedBox(width: 176, child: _card(preview[index])),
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

  Widget _compactCard(StorePromotion p) => Material(
    color: WayFloTokens.bgPrimary,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () {
        FocusScope.of(context).unfocus();
        Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) =>
                PromotionDetailsPage(promotion: p, poiName: p.poiName),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            AppImageThumbnail(
              url: p.bannerUrl,
              width: 64,
              height: 64,
              radius: 10,
              decodeWidth: 192,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.poiName,
                    style: const TextStyle(
                      fontWeight: WayFloTypography.bold,
                      fontSize: WayFloTypography.calloutSize,
                    ),
                  ),
                  Text(
                    p.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: WfDashColors.primary),
                  ),
                  if (p.buildingName.isNotEmpty)
                    Text(
                      p.buildingName,
                      style: const TextStyle(
                        color: WfDashColors.textSecondary,
                        fontSize: WayFloTypography.footnoteSize,
                      ),
                    ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 20,
              color: WfDashColors.textSecondary,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _card(StorePromotion p) => Material(
    color: WayFloTokens.bgPrimary,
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
            height: 84,
            radius: 0,
            icon: Icons.local_offer_outlined,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.poiName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: WayFloTypography.compactBodySize,
                    height: 1.3,
                    fontWeight: WayFloTypography.bold,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  p.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: WayFloTypography.footnoteSize,
                    height: 1.3,
                    color: WfDashColors.primary,
                  ),
                ),
                if (p.buildingName.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    p.buildingName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: WayFloTypography.captionSize,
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
