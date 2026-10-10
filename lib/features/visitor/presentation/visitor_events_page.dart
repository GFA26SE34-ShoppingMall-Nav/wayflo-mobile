import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'visitor_widgets.dart';

/// UI preview only. Replace this catalog with published events when an API exists.
class VisitorEvent {
  const VisitorEvent({
    required this.title,
    required this.building,
    required this.location,
    required this.schedule,
    required this.description,
    required this.isOngoing,
    required this.icon,
  });
  final String title, building, location, schedule, description;
  final bool isOngoing;
  final IconData icon;
}

const visitorDemoEvents = [
  VisitorEvent(
    title: 'Cuối tuần âm nhạc',
    building: 'Vincom Mega Mall Grand Park',
    location: 'Sân khấu tại sảnh trung tâm',
    schedule: '19:00 – 21:00 · Lịch minh họa',
    description:
        'Một buổi giao lưu âm nhạc và trải nghiệm không gian cuối tuần. Nội dung này chỉ dùng để minh họa giao diện, không phải thông báo từ tòa nhà.',
    isOngoing: true,
    icon: Icons.music_note_rounded,
  ),
  VisitorEvent(
    title: 'Workshop sáng tạo',
    building: 'Vincom Center Đồng Khởi',
    location: 'Khu vực trải nghiệm',
    schedule: '14:00 – 16:00 · Lịch minh họa',
    description:
        'Khám phá hoạt động thủ công dành cho gia đình. Thời gian, địa điểm và chương trình sẽ được cập nhật từ API sự kiện trong phiên bản tiếp theo.',
    isOngoing: false,
    icon: Icons.palette_outlined,
  ),
  VisitorEvent(
    title: 'Ngày hội khám phá',
    building: 'Crescent Mall',
    location: 'Sảnh sự kiện',
    schedule: '10:00 – 18:00 · Lịch minh họa',
    description:
        'Trải nghiệm những hoạt động khám phá tại tòa nhà. Đây là dữ liệu mẫu, chưa hỗ trợ đăng ký hoặc nhận thông báo sự kiện thật.',
    isOngoing: false,
    icon: Icons.celebration_outlined,
  ),
];

class VisitorEventsPage extends StatefulWidget {
  const VisitorEventsPage({super.key, this.events = visitorDemoEvents});
  final List<VisitorEvent> events;

  @override
  State<VisitorEventsPage> createState() => _VisitorEventsPageState();
}

void showVisitorEventDetails(BuildContext context, VisitorEvent event) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (context) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * .8,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _EventIcon(icon: event.icon),
              const SizedBox(height: 16),
              Text(
                event.title,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                event.building,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(event.location),
              const SizedBox(height: 8),
              Text(
                event.schedule,
                style: const TextStyle(color: AppColors.primary),
              ),
              const Divider(height: 32),
              Text(
                event.description,
                style: const TextStyle(
                  height: 1.6,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Đóng'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _VisitorEventsPageState extends State<VisitorEventsPage> {
  int _filter = 0;

  @override
  Widget build(BuildContext context) {
    final events = widget.events
        .where(
          (event) =>
              _filter == 0 ||
              (_filter == 1 ? event.isOngoing : !event.isOngoing),
        )
        .toList();
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Sự kiện'),
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
      ),
      body: VisitorPage(
        title: 'Có gì thú vị hôm nay?',
        subtitle: 'Khám phá các hoạt động tại tòa nhà',
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: .07),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'Bản xem trước · Dữ liệu sự kiện mẫu, chưa kết nối API.',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 12,
                  height: 1.4,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final (index, label) in [
                  'Tất cả',
                  'Đang diễn ra',
                  'Sắp diễn ra',
                ].indexed)
                  ChoiceChip(
                    label: Text(label),
                    selected: _filter == index,
                    onSelected: (_) => setState(() => _filter = index),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              '${events.length} sự kiện',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            if (events.isEmpty)
              const VisitorStateCard(
                icon: Icons.event_outlined,
                title: 'Chưa có sự kiện',
                message: 'Hãy chọn bộ lọc khác để khám phá thêm.',
              ),
            for (final event in events)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Material(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => showVisitorEventDetails(context, event),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _EventIcon(icon: event.icon),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  event.isOngoing
                                      ? 'Đang diễn ra'
                                      : 'Sắp diễn ra',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: AppColors.textSecondary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Text(
                            event.title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            event.building,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            event.schedule,
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EventIcon extends StatelessWidget {
  const _EventIcon({required this.icon});
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.primary.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(icon, color: AppColors.primary, size: 26),
  );
}
