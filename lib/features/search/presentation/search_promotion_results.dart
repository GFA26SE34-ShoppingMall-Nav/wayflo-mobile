import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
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
    required this.onViewAll,
  });
  final String? buildingId;
  final VoidCallback onViewAll;
  final Future<PromotionFeedPage> Function(int page)? loader;
  @override
  State<SearchPromotionResults> createState() => _SearchPromotionResultsState();
}

class _SearchPromotionResultsState extends State<SearchPromotionResults> {
  final _items = <StorePromotion>[];
  bool _loading = false, _failed = false, _more = true;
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
          await (widget.loader?.call(0) ??
              ApiPromotionSource(
                AppDependencies.dioClient.dio,
              ).discover(page: 0, buildingId: widget.buildingId));
      if (!mounted) return;
      setState(() {
        final known = _items.map((p) => p.id).toSet();
        _items.addAll(result.items.where((p) => known.add(p.id)));
        _more = result.hasMore;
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
    final preview = unique.values.take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final heading = const Text(
              'Ưu đãi nổi bật',
              style: WayFloTypography.headline,
            );
            final more = (_items.isNotEmpty || _more)
                ? TextButton(
                    onPressed: widget.onViewAll,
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
        if (preview.isNotEmpty)
          for (final p in preview)
            Column(
              children: [
                _compactCard(p),
                const Divider(height: 1, color: WayFloTokens.separatorOpaque),
              ],
            ),
        if (_loading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: WayFloLoading(label: 'Đang tải ưu đãi…'),
          ),
        if (_failed)
          TextButton(
            onPressed: _load,
            child: const Text('Chưa tải được ưu đãi. Thử lại'),
          ),
        if (!_loading && !_failed && _items.isEmpty && !_more)
          const Text('Chưa có ưu đãi đang diễn ra.'),
      ],
    );
  }

  Widget _compactCard(StorePromotion p) => Material(
    color: WayFloTokens.transparent,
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
        padding: const EdgeInsets.symmetric(vertical: WayFloTokens.space12),
        child: Row(
          children: [
            AppImageThumbnail(
              url: p.bannerUrl,
              width: 72,
              height: 72,
              radius: 16,
              decodeWidth: 192,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(p.poiName, style: WayFloTypography.headline),
                  Text(
                    p.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: WayFloTypography.body.copyWith(
                      color: WayFloTokens.brandBlue,
                    ),
                  ),
                  if (p.buildingName.isNotEmpty)
                    Text(
                      p.buildingName,
                      style: WayFloTypography.caption.copyWith(
                        color: WfDashColors.textSecondary,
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
}
