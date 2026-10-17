import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/dash_setup_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/user_type_page.dart';

class ExperienceSetupIntroPage extends StatefulWidget {
  const ExperienceSetupIntroPage({
    super.key,
    required this.fullName,
    required this.email,
  });

  final String fullName;
  final String email;

  @override
  State<ExperienceSetupIntroPage> createState() =>
      _ExperienceSetupIntroPageState();
}

class _ExperienceSetupIntroPageState extends State<ExperienceSetupIntroPage> {
  bool _skipping = false;

  String get _displayName {
    final value = widget.fullName.trim();
    return value.isEmpty ? 'bạn' : value;
  }

  void _start(BuildContext context) {
    final draft = VisitorProfileDraft(
      fullName: widget.fullName,
      email: widget.email,
    );
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => UserTypePage(draft: draft)));
  }

  Future<void> _skip() async {
    if (_skipping) return;
    setState(() => _skipping = true);
    try {
      // Skipping is local onboarding state, not consent to personalized data.
      await AppDependencies.onboardingStorage.setOnboardingCompleted(
        widget.email,
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute<void>(builder: (_) => const HomePage()),
        (_) => false,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _skipping = false);
      AppTopNotification.showError(
        context,
        'Chưa thể bỏ qua thiết lập. Vui lòng thử lại.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DashSetupPage(
      background: 'mall-crystal-portrait.png',
      footer: Row(
        children: [
          Expanded(
            flex: 2,
            child: DashSetupButton(
              'Bỏ qua',
              outlined: true,
              loading: _skipping,
              onPressed: _skipping ? null : _skip,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: DashSetupButton(
              'Bắt đầu',
              onPressed: _skipping ? null : () => _start(context),
            ),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DashSetupEmblem(Icons.explore_outlined),
          const SizedBox(height: 12),
          DashSetupHeading(
            'Chào $_displayName,\ncùng thiết lập nhé',
            'WayFlo sẽ gợi ý những địa điểm và trải nghiệm phù hợp với sở thích của bạn hơn.',
          ),
          const SizedBox(height: 24),
          const DashVisitorCard(
            child: DashSetupInfoRow(
              icon: Icons.auto_awesome_outlined,
              title: 'Gợi ý theo nhu cầu',
              description:
                  'Khám phá địa điểm ăn uống, mua sắm và giải trí bạn quan tâm.',
            ),
          ),
          const SizedBox(height: 12),
          const DashVisitorCard(
            child: DashSetupInfoRow(
              icon: Icons.near_me_outlined,
              title: 'Lộ trình phù hợp',
              description: 'Chọn địa điểm và xem đường đi trong tòa nhà.',
            ),
          ),
          const SizedBox(height: 12),
          const DashVisitorCard(
            child: DashSetupInfoRow(
              icon: Icons.person_outline,
              title: 'Trải nghiệm riêng của bạn',
              description:
                  'Bạn có thể điều chỉnh lại lựa chọn sở thích sau này.',
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Chỉ vài bước ngắn để thiết lập hồ sơ sở thích.',
            style: WfDashType.caption,
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
