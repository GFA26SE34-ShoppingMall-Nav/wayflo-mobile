import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';

import '../data/visitor_event.dart';
import 'visitor_event_building_page.dart';
import 'visitor_events_page.dart' show VisitorEventPoiPage;

class VisitorEventDetailsPage extends StatelessWidget {
  const VisitorEventDetailsPage({super.key, required this.event});
  final VisitorEvent event;

  bool get _hasPoi => event.poiId?.trim().isNotEmpty == true;
  bool get _hasBuilding => event.buildingId?.trim().isNotEmpty == true;

  String _date(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year} · ${two(local.hour)}:${two(local.minute)}';
  }

  void _openPlace(BuildContext context) {
    if (!_hasBuilding) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _hasPoi
            ? VisitorEventPoiPage(event: event)
            : VisitorEventBuildingPage(buildingId: event.buildingId!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BuildingSkyBackground(
    child: DashVisitorScaffold(
      modern: true,
      background: null,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Chi tiết sự kiện'),
        centerTitle: false,
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          8,
          16,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _EventHero(event: event),
            const SizedBox(height: 22),
            Text(
              event.title,
              style: const TextStyle(
                fontSize: 28,
                height: 1.18,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.45,
                color: WfDashColors.text,
              ),
            ),
            const SizedBox(height: 22),
            _EventFactsCard(
              event: event,
              hasPoi: _hasPoi,
              canOpenPlace: _hasBuilding,
              formatDate: _date,
              onOpenPlace: () => _openPlace(context),
            ),
            const SizedBox(height: 28),
            const Text(
              'Giới thiệu',
              style: TextStyle(
                fontSize: 22,
                height: 1.25,
                fontWeight: FontWeight.w700,
                color: WfDashColors.text,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              event.description.trim().isEmpty
                  ? 'Chưa có mô tả sự kiện.'
                  : event.description,
              style: const TextStyle(
                fontSize: 16,
                height: 1.55,
                color: WfDashColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _EventHero extends StatelessWidget {
  const _EventHero({required this.event});
  final VisitorEvent event;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: WayFloTokens.radiusCard,
    child: AspectRatio(
      aspectRatio: 16 / 8.5,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppImageThumbnail(
            url: event.bannerUrl,
            width: double.infinity,
            height: double.infinity,
            radius: 0,
            icon: event.icon,
          ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0x85000000)],
                stops: [.52, 1],
              ),
            ),
          ),
          Positioned(
            left: 16,
            bottom: 14,
            child: Container(
              constraints: const BoxConstraints(minHeight: 36),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: event.isOngoing
                    ? const Color(0xD908642F)
                    : const Color(0xDE0759C7),
                borderRadius: const BorderRadius.all(Radius.circular(18)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: event.isOngoing
                          ? const Color(0xFF19E565)
                          : const Color(0xFF8FC5FF),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Text(
                    event.isOngoing ? 'Đang diễn ra' : 'Sắp diễn ra',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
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

class _EventFactsCard extends StatelessWidget {
  const _EventFactsCard({
    required this.event,
    required this.hasPoi,
    required this.canOpenPlace,
    required this.formatDate,
    required this.onOpenPlace,
  });
  final VisitorEvent event;
  final bool hasPoi, canOpenPlace;
  final String Function(DateTime) formatDate;
  final VoidCallback onOpenPlace;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: WayFloTokens.bgPrimary.withValues(alpha: .94),
      borderRadius: WayFloTokens.radiusCard,
      border: Border.all(color: WayFloTokens.borderSubtle),
      boxShadow: WayFloTokens.shadowSoft,
    ),
    padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
    child: Column(
      children: [
        _FactRow(
          icon: Icons.calendar_today_outlined,
          title: 'Thời gian',
          child: _EventTimeline(
            start: event.startTime,
            end: event.endTime,
            fallback: event.schedule,
            formatDate: formatDate,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 18),
          child: Divider(height: 1, color: WayFloTokens.borderSubtle),
        ),
        Semantics(
          button: canOpenPlace,
          label: canOpenPlace ? 'Xem địa điểm tổ chức' : null,
          child: InkWell(
            onTap: canOpenPlace ? onOpenPlace : null,
            borderRadius: WayFloTokens.radiusButton,
            child: _FactRow(
              icon: Icons.location_on_outlined,
              title: 'Địa điểm',
              trailing: canOpenPlace
                  ? const Icon(
                      Icons.chevron_right_rounded,
                      color: WfDashColors.textSecondary,
                    )
                  : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hasPoi && event.location.trim().isNotEmpty
                        ? event.location
                        : event.building,
                    style: const TextStyle(
                      fontSize: 17,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                      color: WfDashColors.text,
                    ),
                  ),
                  if (hasPoi && event.building.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      event.building,
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: WfDashColors.textSecondary,
                      ),
                    ),
                  ],
                  if (canOpenPlace) ...[
                    const SizedBox(height: 2),
                    Text(
                      hasPoi ? 'Xem chi tiết địa điểm' : 'Xem chi tiết tòa nhà',
                      style: const TextStyle(
                        fontSize: 14,
                        height: 1.4,
                        color: WfDashColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (!hasPoi) ...[
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: WfDashColors.tint100,
              borderRadius: WayFloTokens.radiusButton,
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: WayFloTokens.brandBlue,
                  size: 22,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Sự kiện được tổ chức tại tòa nhà, chưa gắn vị trí POI cụ thể.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: WfDashColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.icon,
    required this.title,
    required this.child,
    this.trailing,
  });
  final IconData icon;
  final String title;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 48,
        height: 48,
        decoration: const BoxDecoration(
          color: WfDashColors.tint100,
          borderRadius: WayFloTokens.radiusButton,
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: WayFloTokens.brandBlue, size: 25),
      ),
      const SizedBox(width: 16),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                height: 1.4,
                fontWeight: FontWeight.w700,
                color: WfDashColors.text,
              ),
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
      if (trailing != null) ...[const SizedBox(width: 8), trailing!],
    ],
  );
}

class _EventTimeline extends StatelessWidget {
  const _EventTimeline({
    required this.start,
    required this.end,
    required this.fallback,
    required this.formatDate,
  });
  final DateTime? start, end;
  final String fallback;
  final String Function(DateTime) formatDate;

  @override
  Widget build(BuildContext context) {
    if (start == null && end == null) {
      return Text(
        fallback,
        style: const TextStyle(
          fontSize: 15,
          height: 1.45,
          color: WfDashColors.textSecondary,
        ),
      );
    }
    return Column(
      children: [
        if (start != null)
          _TimelinePoint(
            label: 'Bắt đầu',
            value: formatDate(start!),
            filled: true,
            showLine: end != null,
          ),
        if (end != null)
          _TimelinePoint(
            label: 'Kết thúc',
            value: formatDate(end!),
            filled: false,
            showLine: false,
          ),
      ],
    );
  }
}

class _TimelinePoint extends StatelessWidget {
  const _TimelinePoint({
    required this.label,
    required this.value,
    required this.filled,
    required this.showLine,
  });
  final String label, value;
  final bool filled, showLine;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 18,
          child: Column(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: filled ? WayFloTokens.brandBlue : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: WayFloTokens.brandBlue,
                    width: 1.5,
                  ),
                ),
              ),
              if (showLine)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    color: const Color(0xFF9CC8FF),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: showLine ? 14 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.35,
                    color: WfDashColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: WfDashColors.text,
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
