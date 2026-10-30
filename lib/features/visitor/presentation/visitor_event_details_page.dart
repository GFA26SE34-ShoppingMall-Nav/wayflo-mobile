import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';
import 'visitor_event_building_page.dart';
import 'visitor_events_page.dart' show VisitorEventPoiPage;
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import '../data/visitor_event.dart';
import 'event_journey_page.dart';

/// Full-page event detail shared by search, building previews and event feeds.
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

  Widget _section(IconData icon, String title, Widget child) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: WfDashColors.primary, size: 22),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: WfDashColors.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              child,
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => BuildingSkyBackground(
    child: DashVisitorScaffold(
      modern: true,
      background: null,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Chi tiết sự kiện'),
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: AppImageThumbnail(
                        url: event.bannerUrl,
                        width: double.infinity,
                        height: double.infinity,
                        radius: 20,
                        icon: event.icon,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Icon(
                        Icons.circle,
                        size: 8,
                        color: WfDashColors.primary,
                      ),
                      const SizedBox(width: 7),
                      Text(
                        event.isOngoing ? 'Đang diễn ra' : 'Sắp diễn ra',
                        style: const TextStyle(
                          fontSize: 14,
                          color: WfDashColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    event.title,
                    style: const TextStyle(
                      fontSize: 24,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0D193A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _section(
                    Icons.calendar_today_outlined,
                    'Thời gian',
                    event.startTime == null && event.endTime == null
                        ? Text(event.schedule)
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (event.startTime != null) ...[
                                const Text(
                                  'Bắt đầu',
                                  style: TextStyle(
                                    color: WfDashColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  _date(event.startTime!),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                              if (event.endTime != null) ...[
                                const SizedBox(height: 8),
                                const Text(
                                  'Kết thúc',
                                  style: TextStyle(
                                    color: WfDashColors.textSecondary,
                                  ),
                                ),
                                Text(
                                  _date(event.endTime!),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                  ),
                  const Divider(height: 1),
                  _section(
                    Icons.location_on_outlined,
                    'Địa điểm',
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _hasPoi && event.location.trim().isNotEmpty
                              ? event.location
                              : event.building,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (!_hasPoi &&
                            event.location.trim().isNotEmpty &&
                            event.location != 'Tại tòa nhà') ...[
                          const SizedBox(height: 4),
                          Text(
                            event.location,
                            style: const TextStyle(
                              color: WfDashColors.textSecondary,
                            ),
                          ),
                        ],
                        if (_hasPoi && event.building.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            event.building,
                            style: const TextStyle(
                              color: WfDashColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  _section(
                    Icons.notes_outlined,
                    'Giới thiệu',
                    Text(
                      event.description.trim().isEmpty
                          ? 'Chưa có mô tả sự kiện.'
                          : event.description,
                      style: const TextStyle(fontSize: 15, height: 1.6),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!_hasPoi)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: Text(
                      'Sự kiện được tổ chức tại tòa nhà, chưa gắn vị trí POI cụ thể.',
                      style: TextStyle(
                        fontSize: 12,
                        color: WfDashColors.textSecondary,
                      ),
                    ),
                  ),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                  onPressed: !_hasBuilding
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => EventJourneyPage(event: event),
                          ),
                        ),
                  icon: Icon(
                    _hasPoi ? Icons.place_outlined : Icons.apartment_outlined,
                  ),
                  label: const Text('Đến sự kiện'),
                ),
                if (_hasBuilding)
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => _hasPoi
                            ? VisitorEventPoiPage(event: event)
                            : VisitorEventBuildingPage(
                                buildingId: event.buildingId!,
                              ),
                      ),
                    ),
                    icon: const Icon(Icons.location_on_outlined, size: 20),
                    label: const Text('Xem địa điểm'),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
