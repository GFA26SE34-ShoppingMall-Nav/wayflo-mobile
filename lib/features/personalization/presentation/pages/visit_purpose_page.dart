import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/preferences_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_widgets.dart';

class VisitPurposePage extends StatefulWidget {
  const VisitPurposePage({super.key, required this.draft});

  final VisitorProfileDraft draft;

  @override
  State<VisitPurposePage> createState() => _VisitPurposePageState();
}

class _VisitPurposePageState extends State<VisitPurposePage> {
  static const _items = <({String title, String subtitle, IconData icon})>[
    (
      title: 'Ăn trưa nhanh giữa giờ',
      subtitle: 'Gần chỗ làm, tiện lợi, ít chờ đợi',
      icon: Icons.lunch_dining_rounded,
    ),
    (
      title: 'Đi chơi cuối tuần cùng gia đình',
      subtitle: 'Không gian rộng, khu vui chơi, tiện ích',
      icon: Icons.family_restroom_rounded,
    ),
    (
      title: 'Cà phê làm việc, học bài',
      subtitle: 'Yên tĩnh, bàn rộng, có ổ cắm điện',
      icon: Icons.local_cafe_outlined,
    ),
    (
      title: 'Mua sắm thời trang',
      subtitle: 'Trải nghiệm thương hiệu và khuyến mãi',
      icon: Icons.shopping_bag_outlined,
    ),
    (
      title: 'Xem phim giải trí',
      subtitle: 'Cụm rạp cao cấp, thư giãn cùng bạn bè',
      icon: Icons.movie_outlined,
    ),
    (
      title: 'Siêu thị mua sắm',
      subtitle: 'Thực phẩm tươi, đồ dùng sinh hoạt',
      icon: Icons.shopping_cart_outlined,
    ),
  ];

  void _toggle(String value) {
    setState(() {
      widget.draft.visitPurposes.contains(value)
          ? widget.draft.visitPurposes.remove(value)
          : widget.draft.visitPurposes.add(value);
    });
  }

  void _next() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PreferencesPage(draft: widget.draft),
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
          const SetupStepHeader(step: 2, total: 3, trailing: ''),
          const SizedBox(height: 17),
          const Text(
            'Bạn thường đến trung tâm thương mại để làm gì?',
            style: TextStyle(
              color: setupText,
              fontSize: 25,
              height: 1.15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Bạn có thể chọn nhiều mục đích để gợi ý phù hợp hơn.',
            style: TextStyle(color: setupMuted, fontSize: 13.5, height: 1.4),
          ),
          const SizedBox(height: 15),
          Expanded(
            child: ListView.separated(
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, index) {
                final item = _items[index];
                return SetupOptionTile(
                  icon: item.icon,
                  title: item.title,
                  subtitle: item.subtitle,
                  selected: widget.draft.visitPurposes.contains(item.title),
                  onTap: () => _toggle(item.title),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          SetupBottomActions(
            primaryText: 'Tiếp tục',
            primaryEnabled: widget.draft.visitPurposes.isNotEmpty,
            onPrimary: _next,
            onSkip: _next,
          ),
        ],
      ),
    );
  }
}
