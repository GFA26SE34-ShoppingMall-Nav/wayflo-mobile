import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_source.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/app_sheet_handle.dart';
import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/nav_theme.dart';
import 'package:wayflo_mobile/core/widgets/indoor_place_labels.dart';

/// A POI's details with the way there. Rests low over the map and is dragged up for more;
/// put it in a [Stack] that fills the map.
class PoiDetailSheet extends StatefulWidget {
  const PoiDetailSheet({
    super.key,
    required this.name,
    required this.floorTitle,
    required this.onClose,
    required this.onDirections,
    required this.now,
    this.detail,
    this.loading = false,
    this.error,
    this.onRetry,
    this.onOpenMaps,
    this.onReport,
    this.onDetails,
    this.poiId,
    this.favorites,
  });

  final String name;
  final String floorTitle;
  final PoiDetail? detail;
  final bool loading;
  final String? error;
  final DateTime now;
  final VoidCallback onClose;
  final VoidCallback onDirections;
  final VoidCallback? onRetry;
  final ValueChanged<String>? onOpenMaps;
  final VoidCallback? onReport;
  final VoidCallback? onDetails;
  final String? poiId;
  final FavoritesSource? favorites;

  @override
  State<PoiDetailSheet> createState() => _PoiDetailSheetState();
}

class _PoiDetailSheetState extends State<PoiDetailSheet> {
  static const _restingHeight = 390.0;
  bool _closing = false;

  bool _onExtentChanged(DraggableScrollableNotification notification) {
    if (notification.depth == 0 && notification.extent <= 0.02 && !_closing) {
      _closing = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onClose();
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final rest = (_restingHeight / constraints.maxHeight).clamp(0.2, 0.72);
        return NotificationListener<DraggableScrollableNotification>(
          onNotification: _onExtentChanged,
          child: DraggableScrollableSheet(
            initialChildSize: rest,
            minChildSize: 0,
            maxChildSize: 0.92,
            snap: true,
            snapSizes: [rest, if (rest < 0.6) 0.6],
            shouldCloseOnMinExtent: false,
            builder: (context, scroll) => Semantics(
              onDismiss: widget.onClose,
              child: _Sheet(
                scroll: scroll,
                name: widget.name,
                floorTitle: widget.floorTitle,
                detail: widget.detail,
                loading: widget.loading,
                error: widget.error,
                now: widget.now,
                onDirections: widget.onDirections,
                onRetry: widget.onRetry,
                onOpenMaps: widget.onOpenMaps,
                onReport: widget.onReport,
                onDetails: widget.onDetails,
                savedAction: widget.poiId != null && widget.favorites != null
                    ? _PoiSavedButton(
                        key: ValueKey(widget.poiId),
                        poiId: widget.poiId!,
                        source: widget.favorites!,
                      )
                    : null,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({
    required this.scroll,
    required this.name,
    required this.floorTitle,
    required this.detail,
    required this.loading,
    required this.error,
    required this.now,
    required this.onDirections,
    required this.onRetry,
    required this.onOpenMaps,
    required this.onReport,
    required this.onDetails,
    this.savedAction,
  });

  final ScrollController scroll;
  final String name;
  final String floorTitle;
  final PoiDetail? detail;
  final bool loading;
  final String? error;
  final DateTime now;
  final VoidCallback onDirections;
  final VoidCallback? onRetry;
  final ValueChanged<String>? onOpenMaps;
  final VoidCallback? onReport;
  final VoidCallback? onDetails;
  final Widget? savedAction;

  IconData _categoryIcon(String? category) {
    final value = (category ?? '').toLowerCase();
    if (value.contains('trẻ') || value.contains('vui chơi')) {
      return Icons.toys_outlined;
    }
    if (value.contains('cà phê') || value.contains('coffee')) {
      return Icons.local_cafe_outlined;
    }
    if (value.contains('ăn') || value.contains('ẩm thực')) {
      return Icons.restaurant_outlined;
    }
    if (value.contains('thời trang')) return Icons.shopping_bag_outlined;
    return Icons.storefront_outlined;
  }

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    final category = detail?.categoryName;
    final mapsUrl = detail?.googleMapsUrl;
    final description = detail?.description?.trim() ?? '';
    return LayoutBuilder(
      builder: (context, constraints) => Container(
        decoration: const BoxDecoration(
          color: WayFloTokens.bgPrimary,
          borderRadius: MapGeometry.sheet,
          boxShadow: WfDashShadows.card,
        ),
        child: Column(
          children: [
            Expanded(
              child: ListView(
                key: const ValueKey('poi-details-scroll'),
                controller: scroll,
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  12 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  const AppSheetHandle(),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: WayFloTokens.successFill,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          _categoryIcon(category),
                          color: NavColors.blue,
                          size: 30,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if ((category ?? '').isNotEmpty)
                              Text(
                                category!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: NavColors.blue,
                                  fontSize: WayFloTypography.footnoteSize,
                                ),
                              ),
                            Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: WayFloTypography.title2Size,
                                fontWeight: WayFloTypography.extraBold,
                                color: NavColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ?savedAction,
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (floorTitle.isNotEmpty) ...[
                        const Icon(
                          Icons.layers_outlined,
                          size: 17,
                          color: NavColors.muted,
                        ),
                        Text(
                          indoorFloorLabel(floorTitle),
                          style: const MapText.caption(color: NavColors.muted),
                        ),
                      ],
                      if (detail != null) _Hours(detail: detail, now: now),
                    ],
                  ),
                  if (detail != null && detail.googleRating != null)
                    _Rating(detail: detail),
                  if (description.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      description,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const MapText.body(color: NavColors.ink),
                    ),
                  ],
                  if (loading)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: LinearProgressIndicator(minHeight: 2),
                    ),
                  if (error != null)
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            error!,
                            style: const MapText.caption(
                              color: NavColors.muted,
                            ),
                          ),
                        ),
                        if (onRetry != null)
                          TextButton(
                            onPressed: onRetry,
                            child: const Text('Thử lại'),
                          ),
                      ],
                    ),
                  if (detail?.closure != null)
                    _Closure(notice: detail!.closure!),

                  if (detail != null && detail.images.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: ClipRRect(
                        borderRadius: MapGeometry.control,
                        child: Image.network(
                          detail.images.first,
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  if (onReport != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        key: const ValueKey('poi-report-action'),
                        onPressed: onReport,
                        icon: const Icon(
                          Icons.report_problem_outlined,
                          size: 18,
                        ),
                        label: const Text('Báo cáo sự cố'),
                      ),
                    ),
                  if (detail != null && detail.openingHours.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 20),
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: NavColors.tint,
                          borderRadius: MapGeometry.control,
                        ),
                        child: ExpansionTile(
                          key: const ValueKey('poi-opening-hours'),
                          shape: const Border(),
                          collapsedShape: const Border(),
                          leading: const Icon(
                            Icons.schedule_outlined,
                            color: NavColors.blue,
                          ),
                          title: const Text(
                            'Giờ mở cửa',
                            style: MapText.button(color: NavColors.ink),
                          ),
                          subtitle: Text(
                            detail.hoursTextOn(now).isEmpty
                                ? 'Xem lịch trong tuần'
                                : 'Hôm nay · ${detail.hoursTextOn(now)}',
                            style: const MapText.caption(
                              color: NavColors.muted,
                            ),
                          ),
                          childrenPadding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            12,
                          ),
                          children: [
                            _WeekHours(detail: detail, today: now.weekday),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (constraints.maxHeight >= 160)
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, box) {
                          final primary = FilledButton.icon(
                            onPressed: onDirections,
                            style: FilledButton.styleFrom(
                              backgroundColor: NavColors.blue,
                              minimumSize: const Size.fromHeight(48),
                              shape: const RoundedRectangleBorder(
                                borderRadius: MapGeometry.control,
                              ),
                            ),
                            icon: const Icon(
                              Icons.directions_rounded,
                              size: 20,
                            ),
                            label: const Text(
                              'Chỉ đường',
                              style: MapText.button(),
                            ),
                          );
                          if (onDetails == null) return primary;
                          final secondary = TextButton(
                            onPressed: onDetails,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              backgroundColor: WayFloTokens.bgSecondary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Xem chi tiết'),
                          );
                          if (box.maxWidth < 280 ||
                              MediaQuery.textScalerOf(context).scale(14) > 22) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                secondary,
                                const SizedBox(height: 8),
                                primary,
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(flex: 2, child: secondary),
                              const SizedBox(width: 10),
                              Expanded(flex: 3, child: primary),
                            ],
                          );
                        },
                      ),
                      if ((mapsUrl ?? '').isNotEmpty && onOpenMaps != null)
                        TextButton.icon(
                          onPressed: () => onOpenMaps!(mapsUrl!),
                          icon: const Icon(Icons.open_in_new_rounded, size: 18),
                          label: const Text('Mở trên Google Maps'),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// No optimistic save: the bookmark changes only after the API succeeds.
class _PoiSavedButton extends StatefulWidget {
  const _PoiSavedButton({super.key, required this.poiId, required this.source});
  final String poiId;
  final FavoritesSource source;
  @override
  State<_PoiSavedButton> createState() => _PoiSavedButtonState();
}

class _PoiSavedButtonState extends State<_PoiSavedButton> {
  bool? _saved;
  bool _busy = false, _failed = false;
  @override
  void initState() {
    super.initState();
    _read();
  }

  Future<void> _read() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final ids = await widget.source.ids();
      if (mounted) setState(() => _saved = ids.poiIds.contains(widget.poiId));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _toggle() async {
    if (_busy) return;
    if (_saved == null) {
      await _read();
      return;
    }
    setState(() => _busy = true);
    try {
      final next = !_saved!;
      await widget.source.setPoi(widget.poiId, next);
      if (mounted) {
        setState(() => _saved = next);
        AppTopNotification.showSuccess(
          context,
          next ? 'Đã lưu địa điểm.' : 'Đã bỏ lưu địa điểm.',
        );
      }
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Không thể cập nhật địa điểm đã lưu. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: _failed
        ? 'Thử lại trạng thái đã lưu'
        : _saved == true
        ? 'Bỏ lưu địa điểm'
        : 'Lưu địa điểm',
    onPressed: _busy ? null : _toggle,
    icon: _busy
        ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Icon(
            _failed
                ? Icons.refresh
                : _saved == true
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
          ),
  );
}

/// "Tạm đóng · đang bảo trì, dự kiến mở lại lúc 15:30".
class _Closure extends StatelessWidget {
  const _Closure({required this.notice});

  final RouteNotice notice;

  @override
  Widget build(BuildContext context) {
    final until = notice.endTime;
    final clock = until == null
        ? ''
        : ', dự kiến mở lại lúc ${RouteNotice.clockOf(until)}';
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          const Icon(Icons.block_rounded, size: 16, color: NavColors.red),
          const Text('Tạm đóng', style: MapText.button(color: NavColors.red)),
          Text(
            '· ${RouteNotice.reasonText(notice.reasonCode)}$clock',
            style: const MapText.body(color: NavColors.ink),
          ),
        ],
      ),
    );
  }
}

class _Hours extends StatelessWidget {
  const _Hours({required this.detail, required this.now});

  final PoiDetail detail;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final open = detail.isOpenAt(now);
    final text = detail.hoursTextOn(now);
    if (open == null && text.isEmpty) return const SizedBox.shrink();
    final color = open == true ? NavColors.green : NavColors.red;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          const Icon(Icons.schedule_rounded, size: 16, color: NavColors.muted),
          if (open != null)
            Text(
              open ? 'Đang mở cửa' : 'Đã đóng cửa',
              style: MapText.button(color: color),
            ),
          if (open != null && text.isNotEmpty)
            const Text('·', style: MapText.body(color: NavColors.muted)),
          if (text.isNotEmpty)
            Text(text, style: const MapText.body(color: NavColors.ink)),
        ],
      ),
    );
  }
}

class _Rating extends StatelessWidget {
  const _Rating({required this.detail});

  final PoiDetail detail;

  @override
  Widget build(BuildContext context) {
    final count = detail.googleReviewCount;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 6,
        children: [
          const Icon(
            Icons.star_rounded,
            size: 18,
            color: WayFloTokens.chartAmber,
          ),
          Text(
            detail.googleRating!.toStringAsFixed(1),
            style: const MapText.button(color: NavColors.ink),
          ),
          if (count != null)
            Text(
              '($count đánh giá trên Google)',
              style: const MapText.caption(color: NavColors.muted),
            ),
        ],
      ),
    );
  }
}

class _WeekHours extends StatelessWidget {
  const _WeekHours({required this.detail, required this.today});

  final PoiDetail detail;
  final int today;

  static const _names = [
    'Thứ hai',
    'Thứ ba',
    'Thứ tư',
    'Thứ năm',
    'Thứ sáu',
    'Thứ bảy',
    'Chủ nhật',
  ];

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var day = 1; day <= 7; day++) {
      final periods = detail.hoursOn(day);
      if (periods == null) continue;
      final text = periods.isEmpty
          ? 'Đóng cửa'
          : periods.map((p) => '${p[0]} – ${p[1]}').join(', ');
      final style = MapText.button(color: NavColors.ink);
      rows.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              SizedBox(width: 84, child: Text(_names[day - 1], style: style)),
              Expanded(child: Text(text, style: style)),
            ],
          ),
        ),
      );
    }
    if (rows.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [...rows],
      ),
    );
  }
}
