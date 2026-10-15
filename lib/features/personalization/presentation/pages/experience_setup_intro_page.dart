import 'package:wayflo_mobile/core/widgets/sky_glass.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/user_type_page.dart';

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

  @override
  Widget build(BuildContext context) {
    return SkyPage(
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [SkyButton('Bắt đầu', onPressed: () => _start(context))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SkyArt('mall', height: 260),
          const SizedBox(height: 12),
          SkyHeading(
            'Chào $_displayName,\ncùng thiết lập nhé',
            'WayFlo sẽ gợi ý những địa điểm và trải nghiệm phù hợp với sở thích của bạn hơn.',
          ),
          const SizedBox(height: 24),
          const SkyCard(
            child: SkyInfoRow(
              icon: Icons.auto_awesome_outlined,
              title: 'Gợi ý theo nhu cầu',
              description:
                  'Khám phá địa điểm ăn uống, mua sắm và giải trí bạn quan tâm.',
            ),
          ),
          const SizedBox(height: 12),
          const SkyCard(
            child: SkyInfoRow(
              icon: Icons.near_me_outlined,
              title: 'Lộ trình phù hợp',
              description: 'Chọn địa điểm và xem đường đi trong tòa nhà.',
            ),
          ),
          const SizedBox(height: 12),
          const SkyCard(
            child: SkyInfoRow(
              icon: Icons.person_outline,
              title: 'Trải nghiệm riêng của bạn',
              description:
                  'Bạn có thể điều chỉnh lại lựa chọn sở thích sau này.',
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Chỉ vài bước ngắn để thiết lập hồ sơ sở thích.',
            style: WfType.bodySmall,
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
