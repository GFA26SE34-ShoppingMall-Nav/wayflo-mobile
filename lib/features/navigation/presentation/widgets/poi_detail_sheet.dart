import 'package:flutter/material.dart';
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Color(0x26142540),
            blurRadius: 16,
            offset: Offset(0, -3),
          ),
        ],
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
          SizedBox(
            height: 28,
            child: Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: NavColors.line,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const NavBadge(Icons.storefront_rounded, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: NavColors.ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      [
                        if ((category ?? '').isNotEmpty) category!,
                        if (floorTitle.isNotEmpty) floorTitle,
                      ].join(' · '),
                      style: const TextStyle(
                        color: NavColors.muted,
                        fontSize: 12,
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
                    style: const TextStyle(
                      color: NavColors.muted,
                      fontSize: 12,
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
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.directions_rounded, size: 20),
                  label: const Text(
                    'Chỉ đường',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              if ((mapsUrl ?? '').isNotEmpty && onOpenMaps != null) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => onOpenMaps!(mapsUrl!),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    foregroundColor: NavColors.blue,
                    side: const BorderSide(color: NavColors.line),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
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
              style: TextStyle(
                color: NavColors.muted,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: const TextStyle(
                color: NavColors.ink,
                fontSize: 14,
                height: 1.5,
              ),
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
            style: TextStyle(
              color: NavColors.red,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            '· ${RouteNotice.reasonText(notice.reasonCode)}$clock',
            style: const TextStyle(color: NavColors.ink, fontSize: 13),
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
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          if (open != null && text.isNotEmpty)
            const Text('·', style: TextStyle(color: NavColors.muted)),
          if (text.isNotEmpty)
            Text(
              text,
              style: const TextStyle(color: NavColors.ink, fontSize: 13),
            ),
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
            style: const TextStyle(
              color: NavColors.ink,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (count != null)
            Text(
              '($count đánh giá trên Google)',
              style: const TextStyle(color: NavColors.muted, fontSize: 12),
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
      final style = TextStyle(
        color: NavColors.ink,
        fontSize: 13,
        fontWeight: day == today ? FontWeight.w800 : FontWeight.w400,
      );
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
            style: TextStyle(
              color: NavColors.muted,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          ...rows,
        ],
      ),
    );
  }
}
