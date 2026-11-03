import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/place_detail_primitives.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';

import '../data/visitor_event.dart';
import 'visitor_event_building_page.dart';
import 'visitor_events_page.dart' show VisitorEventPoiPage;

class VisitorEventDetailsPage extends StatefulWidget {
  const VisitorEventDetailsPage({super.key, required this.event});

  final VisitorEvent event;

  @override
  State<VisitorEventDetailsPage> createState() =>
      _VisitorEventDetailsPageState();
}

class _VisitorEventDetailsPageState extends State<VisitorEventDetailsPage> {
  bool _descriptionExpanded = false;

  VisitorEvent get event => widget.event;
  bool get _hasPoi => event.poiId?.trim().isNotEmpty == true;
  bool get _hasBuilding => event.buildingId?.trim().isNotEmpty == true;

  String _date(DateTime value) {
    final local = value.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)} · ${two(local.hour)}:${two(local.minute)}';
  }

  String get _schedule {
    if (event.startTime == null && event.endTime == null) return event.schedule;
    return [
      if (event.startTime != null) _date(event.startTime!),
      if (event.endTime != null) _date(event.endTime!),
    ].join(' — ');
  }

  String get _placeName {
    if (_hasPoi && event.location.trim().isNotEmpty) return event.location;
    return event.building.trim().isEmpty
        ? 'Địa điểm đang cập nhật'
        : event.building;
  }

  void _openPlace() {
    if (!_hasBuilding) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _hasPoi
            ? VisitorEventPoiPage(event: event)
            : VisitorEventBuildingPage(buildingId: event.buildingId!),
      ),
    );
  }

  Future<void> _saveCalendar() async {
    final start = event.startTime;
    final end = event.endTime;
    if (start == null || end == null) {
      AppTopNotification.showError(
        context,
        'Sự kiện chưa có đủ thời gian để lưu vào lịch.',
      );
      return;
    }
    String calendarDate(DateTime value) {
      final utc = value.toUtc();
      String two(int n) => n.toString().padLeft(2, '0');
      return '${utc.year}${two(utc.month)}${two(utc.day)}T${two(utc.hour)}${two(utc.minute)}${two(utc.second)}Z';
    }

    final uri = Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': event.title,
      'dates': '${calendarDate(start)}/${calendarDate(end)}',
      'details': event.description,
      'location': [
        event.location,
        event.building,
      ].where((value) => value.trim().isNotEmpty).toSet().join(' · '),
    });
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        if (mounted) {
          AppTopNotification.showSuccess(
            context,
            'Đã mở sự kiện trong ứng dụng lịch.',
          );
        }
        return;
      }
    } catch (_) {
      // The device may not have a browser or calendar handler.
    }
    if (mounted) {
      AppTopNotification.showError(context, 'Chưa mở được ứng dụng lịch.');
    }
  }

  Future<void> _share() async {
    final text = [
      event.title,
      _schedule,
      _placeName,
      if (event.description.trim().isNotEmpty) event.description.trim(),
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      AppTopNotification.showSuccess(context, 'Đã sao chép thông tin sự kiện.');
    }
  }

  @override
  Widget build(BuildContext context) => DashVisitorScaffold(
    modern: true,
    background: null,
    backgroundColor: Colors.white,
    appBar: AppBar(
      title: const Text('Chi tiết sự kiện'),
      centerTitle: true,
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      actions: [
        WayFloIconButton(
          icon: Icons.calendar_month_outlined,
          label: 'Lưu vào lịch',
          onPressed: _saveCalendar,
        ),
        const SizedBox(width: 4),
      ],
    ),
    body: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        28 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _EventHero(event: event, onShare: _share),
          const SizedBox(height: 18),
          Text(
            event.title,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              height: 1.12,
              fontWeight: FontWeight.w700,
              letterSpacing: -.45,
            ),
          ),
          const SizedBox(height: 20),
          _EventInformationCard(
            schedule: _schedule,
            placeName: _placeName,
            placeDetail: _hasPoi ? event.building : 'Khu vực chung của tòa nhà',
            locationEnabled: _hasBuilding,
            hasPoi: _hasPoi,
            onOpenLocation: _openPlace,
          ),
          const SizedBox(height: 24),
          PlaceDetailExpandableIntro(
            description: event.description.trim().isEmpty
                ? 'Chưa có mô tả sự kiện.'
                : event.description.trim(),
            expanded: _descriptionExpanded,
            onToggle: () =>
                setState(() => _descriptionExpanded = !_descriptionExpanded),
          ),
          const SizedBox(height: 24),
          _EventActions(
            onDirections: _hasBuilding ? _openPlace : null,
            onShare: _share,
          ),
        ],
      ),
    ),
  );
}

class _EventHero extends StatelessWidget {
  const _EventHero({required this.event, required this.onShare});

  final VisitorEvent event;
  final VoidCallback onShare;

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
                colors: [Colors.transparent, Color(0x78000000)],
                stops: [.55, 1],
              ),
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: Material(
              color: Colors.white.withValues(alpha: .94),
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Chia sẻ sự kiện',
                onPressed: onShare,
                icon: const Icon(Icons.ios_share_outlined),
              ),
            ),
          ),
          Positioned(
            left: 12,
            bottom: 12,
            child: Container(
              constraints: const BoxConstraints(minHeight: 34),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: event.isOngoing
                    ? const Color(0xDF087A38)
                    : const Color(0xE00759C7),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: event.isOngoing
                          ? const Color(0xFF32E779)
                          : const Color(0xFF9DCEFF),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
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

class _EventInformationCard extends StatelessWidget {
  const _EventInformationCard({
    required this.schedule,
    required this.placeName,
    required this.placeDetail,
    required this.locationEnabled,
    required this.hasPoi,
    required this.onOpenLocation,
  });

  final String schedule, placeName, placeDetail;
  final bool locationEnabled, hasPoi;
  final VoidCallback onOpenLocation;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: WayFloTokens.radiusCard,
      border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Padding(
      padding: const EdgeInsets.all(WayFloTokens.space16),
      child: Column(
        children: [
          _EventInfoRow(
            icon: Icons.calendar_month_outlined,
            label: 'Thời gian',
            value: schedule,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: WayFloTokens.space16),
            child: Divider(height: 1),
          ),
          _EventInfoRow(
            icon: Icons.location_on_outlined,
            label: 'Địa điểm',
            value: placeName,
            detail: placeDetail,
            enabled: locationEnabled,
            onTap: onOpenLocation,
          ),
          if (!hasPoi) ...[
            const SizedBox(height: WayFloTokens.space16),
            Container(
              padding: const EdgeInsets.all(WayFloTokens.space12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: WayFloTokens.radiusControl,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: WayFloTokens.space8),
                  Expanded(
                    child: Text(
                      'Sự kiện được tổ chức tại tòa nhà, chưa gắn vị trí POI cụ thể.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _EventInfoRow extends StatelessWidget {
  const _EventInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
    this.enabled = false,
    this.onTap,
  });

  final IconData icon;
  final String label, value;
  final String? detail;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: enabled,
    label: enabled ? '$label, $value. Mở địa điểm' : '$label, $value',
    child: InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: WayFloTokens.radiusControl,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: WayFloTokens.radiusControl,
            ),
            child: Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
              size: 23,
            ),
          ),
          const SizedBox(width: WayFloTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: WayFloTokens.space4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (detail?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 2),
                  Text(detail!, style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
          if (enabled) ...[
            const SizedBox(width: WayFloTokens.space8),
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: Icon(Icons.chevron_right_rounded),
            ),
          ],
        ],
      ),
    ),
  );
}

class _EventActions extends StatelessWidget {
  const _EventActions({required this.onDirections, required this.onShare});

  final VoidCallback? onDirections;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) {
      final largeText = MediaQuery.textScalerOf(context).scale(14) > 19;
      final directions = WayFloButton(
        key: const ValueKey('event-directions'),
        onPressed: onDirections,
        icon: Icons.near_me_outlined,
        label: 'Chỉ đường đến sự kiện',
      );
      final share = WayFloIconButton(
        label: 'Chia sẻ sự kiện',
        onPressed: onShare,
        icon: Icons.ios_share_outlined,
        filled: true,
      );
      if (bounds.maxWidth < 330 || largeText) {
        return Row(
          children: [
            Expanded(child: directions),
            const SizedBox(width: WayFloTokens.space8),
            share,
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: directions),
          const SizedBox(width: 8),
          share,
        ],
      );
    },
  );
}
