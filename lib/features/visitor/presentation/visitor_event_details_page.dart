import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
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
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
    ),
    child: Scaffold(
      backgroundColor: const Color(0xFFF8FAFF),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          _EventHero(
            event: event,
            onBack: () => Navigator.of(context).maybePop(),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              16,
              18,
              24 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  style: const TextStyle(
                    color: Color(0xFF17245C),
                    fontSize: 30,
                    height: 1.13,
                    letterSpacing: -.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 26),
                PlaceDetailExpandableIntro(
                  description: event.description.trim().isEmpty
                      ? 'Chưa có mô tả sự kiện.'
                      : event.description.trim(),
                  expanded: _descriptionExpanded,
                  onToggle: () => setState(
                    () => _descriptionExpanded = !_descriptionExpanded,
                  ),
                ),
                const SizedBox(height: 20),
                const Divider(height: 1, color: Color(0xFFD6E1F6)),
                const SizedBox(height: 18),
                _EventInformationCard(
                  schedule: _schedule,
                  placeName: _placeName,
                  placeDetail: _hasPoi
                      ? event.building
                      : 'Khu vực chung của tòa nhà',
                  locationEnabled: _hasBuilding,
                  onOpenLocation: _openPlace,
                ),
                const SizedBox(height: 24),
                _EventActions(
                  onDirections: _hasBuilding ? _openPlace : null,
                  onShare: _share,
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _saveCalendar,
                    icon: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: const Text('Lưu vào lịch'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _EventHero extends StatelessWidget {
  const _EventHero({required this.event, required this.onBack});

  final VisitorEvent event;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(10)),
      child: SizedBox(
        height: top + 248,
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
              top: top + 12,
              left: 18,
              child: Material(
                color: const Color(0x990B1A24),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Quay lại',
                  onPressed: onBack,
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                ),
              ),
            ),
            Positioned(
              left: 18,
              bottom: 16,
              child: Container(
                constraints: const BoxConstraints(minHeight: 34),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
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
}

class _EventInformationCard extends StatelessWidget {
  const _EventInformationCard({
    required this.schedule,
    required this.placeName,
    required this.placeDetail,
    required this.locationEnabled,
    required this.onOpenLocation,
  });

  final String schedule, placeName, placeDetail;
  final bool locationEnabled;
  final VoidCallback onOpenLocation;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _EventInfoRow(
        icon: Icons.schedule_outlined,
        label: 'Thời gian',
        value: schedule,
      ),
      const SizedBox(height: 16),
      _EventInfoRow(
        icon: Icons.location_on_outlined,
        label: 'Địa điểm',
        value: placeName,
        detail: placeDetail,
        enabled: locationEnabled,
        onTap: onOpenLocation,
      ),
    ],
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
          Icon(icon, color: const Color(0xFF075FFF), size: 23),
          const SizedBox(width: WayFloTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF17245C),
                  ),
                ),
                if (detail?.trim().isNotEmpty == true) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Color(0xFF53628D),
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
        label: 'Chỉ đường',
      );
      final share = IconButton.outlined(
        tooltip: 'Chia sẻ sự kiện',
        onPressed: onShare,
        icon: const Icon(Icons.ios_share_outlined),
        style: IconButton.styleFrom(
          minimumSize: const Size(48, 48),
          foregroundColor: const Color(0xFF075FFF),
          side: const BorderSide(color: Color(0xFFD3DFFF)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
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
