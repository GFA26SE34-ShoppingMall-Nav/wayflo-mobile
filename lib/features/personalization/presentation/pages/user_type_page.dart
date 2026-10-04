import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/visit_purpose_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_widgets.dart';

class UserTypePage extends StatefulWidget {
  const UserTypePage({super.key, required this.draft});

  final VisitorProfileDraft draft;

  @override
  State<UserTypePage> createState() => _UserTypePageState();
}

class _UserTypePageState extends State<UserTypePage> {
  static const _items = <({String code, String title, String subtitle, IconData icon})>[
    (
      code: 'OFFICE_WORKER',
      title: 'Nhân viên văn phòng',
      subtitle: 'Nghỉ trưa, công việc, gặp đối tác',
      icon: Icons.business_center_outlined,
    ),
    (
      code: 'FAMILY',
      title: 'Gia đình, con nhỏ',
      subtitle: 'Không gian rộng, khu vui chơi, tiện ích',
      icon: Icons.family_restroom_rounded,
    ),
    (
      code: 'STUDENT',
      title: 'Học sinh, sinh viên',
      subtitle: 'Bạn học, đồ ăn sạc, giá cả hợp lý',
      icon: Icons.school_outlined,
    ),
    (
      code: 'TOURIST',
      title: 'Khách du lịch, khám phá',
      subtitle: 'Trải nghiệm đặc trưng, thuận tiện di chuyển',
      icon: Icons.travel_explore_rounded,
    ),
    (
      code: 'FREELANCER',
      title: 'Tự do / Khác',
      subtitle: 'Không gian làm việc cá nhân, thư giãn',
      icon: Icons.person_outline_rounded,
    ),
  ];

  void _next() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VisitPurposePage(draft: widget.draft),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      title: 'Thiết lập trải nghiệm',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SetupStepHeader(
            step: 1,
            total: 3,
            trailing: 'Tùy biến trải nghiệm',
          ),
          const SizedBox(height: 18),
          const Text(
            'Bạn là ai?',
            style: TextStyle(
              color: setupText,
              fontSize: 27,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Chọn một nhóm gần đúng với bạn để chúng tôi gợi ý không gian lý tưởng nhất.',
            style: TextStyle(color: setupMuted, fontSize: 14, height: 1.4),
          ),
          const SizedBox(height: 18),
          Expanded(
            child: ListView.separated(
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, index) {
                final item = _items[index];
                return SetupOptionTile(
                  icon: item.icon,
                  title: item.title,
                  subtitle: item.subtitle,
                  selected: widget.draft.occupationCode == item.code,
                  onTap: () {
                    setState(() {
                      widget.draft.occupationCode = item.code;
                      widget.draft.occupationTitle = item.title;
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          SetupBottomActions(
            primaryText: 'Tiếp tục',
            primaryEnabled: widget.draft.occupationCode != null,
            onPrimary: _next,
            onSkip: _next,
          ),
        ],
      ),
    );
  }
}
