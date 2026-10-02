import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/user_type_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_widgets.dart';

class ExperienceSetupIntroPage extends StatelessWidget {
  const ExperienceSetupIntroPage({
    super.key,
    required this.fullName,
    required this.email,
  });

  final String fullName;
  final String email;

  String get _displayName {
    final value = fullName.trim();
    return value.isEmpty ? 'bạn' : value;
  }

  void _start(BuildContext context) {
    final draft = VisitorProfileDraft(fullName: fullName, email: email);
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => UserTypePage(draft: draft)));
  }

  void _skip(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Đã bỏ qua thiết lập trải nghiệm')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'KHỞI ĐẦU TRẢI NGHIỆM',
            style: TextStyle(
              color: setupBlue,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Chào $_displayName,\ncùng thiết lập nhanh nhé',
            style: const TextStyle(
              color: setupText,
              fontSize: 30,
              height: 1.14,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Ba câu hỏi ngắn giúp WayFlo gợi ý chính xác địa điểm phù hợp theo phong cách của bạn ngay từ lần đầu tiên.',
            style: TextStyle(color: setupMuted, fontSize: 14.5, height: 1.5),
          ),
          const SizedBox(height: 26),
          const _BenefitCard(
            icon: Icons.explore_outlined,
            title: 'Gợi ý theo nhu cầu',
            description:
                'Tìm đúng nơi phù hợp với nhu cầu và sở thích của bạn.',
          ),
          const SizedBox(height: 12),
          const _BenefitCard(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Lộ trình vừa ngân sách',
            description: 'Ưu tiên địa điểm phù hợp với mức chi tiêu mong muốn.',
          ),
          const SizedBox(height: 12),
          const _BenefitCard(
            icon: Icons.auto_awesome_outlined,
            title: 'Càng dùng càng đúng ý',
            description:
                'Hồ sơ sở thích tự hoàn thiện theo trải nghiệm thực tế.',
          ),
          const Spacer(),
          const Center(
            child: Text(
              'Thông tin được bảo mật tối đa, chỉ dùng cá nhân hóa gợi ý cho bạn.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Color(0xFF9AA3B5), fontSize: 11.5),
            ),
          ),
          const SizedBox(height: 14),
          SetupBottomActions(
            primaryText: 'Bắt đầu',
            onPrimary: () => _start(context),
            onSkip: () => _skip(context),
          ),
        ],
      ),
    );
  }
}

class _BenefitCard extends StatelessWidget {
  const _BenefitCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFE8ECF3)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: setupBlue, size: 21),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: setupText,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: setupMuted,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
