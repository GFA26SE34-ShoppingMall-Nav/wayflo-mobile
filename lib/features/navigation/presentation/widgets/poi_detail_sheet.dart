import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_sheet_handle.dart';
import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/nav_theme.dart';
import 'package:wayflo_mobile/features/visitor/presentation/poi_incident_report_page.dart';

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

  @override
  State<PoiDetailSheet> createState() => _PoiDetailSheetState();
}

class _PoiDetailSheetState extends State<PoiDetailSheet> {
  static const _restingHeight = 250.0;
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
        final rest = (_restingHeight / constraints.maxHeight).clamp(0.2, 0.6);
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

  @override
  Widget build(BuildContext context) {
    final detail = this.detail;
    final category = detail?.categoryName;
    final mapsUrl = detail?.googleMapsUrl;
    final description = detail?.description?.trim() ?? '';
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
        boxShadow: WfDashShadows.card,
      ),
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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const WfDashTextStyle.pageTitle(
                        color: NavColors.ink,
                      ),
                    ),
                    Text(
                      [
                        if ((category ?? '').isNotEmpty) category!,
                        if (floorTitle.isNotEmpty) floorTitle,
                      ].join(' · '),
                      style: const WfDashTextStyle.caption(
                        color: NavColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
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
                    style: const WfDashTextStyle.caption(
                      color: NavColors.muted,
                    ),
                  ),
                ),
                if (onRetry != null)
                  TextButton(onPressed: onRetry, child: const Text('Thử lại')),
              ],
            ),
          if (detail?.closure != null) _Closure(notice: detail!.closure!),
          if (detail != null) _Hours(detail: detail, now: now),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: onDirections,
                  style: FilledButton.styleFrom(
                    backgroundColor: NavColors.blue,
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: WfDashRadius.all,
                    ),
                  ),
                  icon: const Icon(Icons.directions_rounded, size: 20),
                  label: const Text(
                    'Chỉ đường',
                    style: WfDashTextStyle.button(),
                  ),
                ),
              ),
              if ((mapsUrl ?? '').isNotEmpty && onOpenMaps != null) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => onOpenMaps!(mapsUrl!),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    foregroundColor: NavColors.blue,
                    side: const BorderSide(color: NavColors.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: WfDashRadius.all,
                    ),
                  ),
                  child: const Text('Google Maps'),
                ),
              ],
            ],
          ),
          if (detail != null && detail.googleRating != null)
            _Rating(detail: detail),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text(
              'Giới thiệu',
              style: WfDashTextStyle.cardTitle(color: NavColors.ink),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: const WfDashTextStyle.body(color: NavColors.ink),
            ),
          ],
          if (detail != null && detail.openingHours.isNotEmpty)
            _WeekHours(detail: detail, today: now.weekday),
          if (onReport != null) ...[
            const SizedBox(height: 16),
            PoiIncidentReportButton(onPressed: onReport!),
          ],
        ],
      ),
    );
  }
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
          const Text(
            'Tạm đóng',
            style: WfDashTextStyle.button(color: NavColors.red),
          ),
          Text(
            '· ${RouteNotice.reasonText(notice.reasonCode)}$clock',
            style: const WfDashTextStyle.body(color: NavColors.ink),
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
              style: WfDashTextStyle.button(color: color),
            ),
          if (open != null && text.isNotEmpty)
            const Text(
              '·',
              style: WfDashTextStyle.body(color: NavColors.muted),
            ),
          if (text.isNotEmpty)
            Text(text, style: const WfDashTextStyle.body(color: NavColors.ink)),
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
          const Icon(Icons.star_rounded, size: 18, color: Color(0xFFF59E0B)),
          Text(
            detail.googleRating!.toStringAsFixed(1),
            style: const WfDashTextStyle.button(color: NavColors.ink),
          ),
          if (count != null)
            Text(
              '($count đánh giá trên Google)',
              style: const WfDashTextStyle.caption(color: NavColors.muted),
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
      final style = WfDashTextStyle.button(color: NavColors.ink);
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
        children: [
          const Text(
            'Giờ mở cửa',
            style: WfDashTextStyle.caption(color: NavColors.muted),
          ),
          const SizedBox(height: 4),
          ...rows,
        ],
      ),
    );
  }
}
