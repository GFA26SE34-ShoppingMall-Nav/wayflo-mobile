import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/dash_setup_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';

class ProfileReadyPage extends StatefulWidget {
  const ProfileReadyPage({super.key, required this.draft});

  final VisitorProfileDraft draft;

  @override
  State<ProfileReadyPage> createState() => _ProfileReadyPageState();
}

class _ProfileReadyPageState extends State<ProfileReadyPage> {
  bool _isSubmitting = false;

  Future<void> _handleStartExploring() async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);

    final result = await AppDependencies.updatePreferences(
      routeMode: widget.draft.routeMode,
      preferredCategories: widget.draft.preferredCategoryIds.toList(),
      personalizationEnabled: widget.draft.personalizationEnabled,
      occupation: widget.draft.occupationCode ?? 'OFFICE_WORKER',
      visitPurpose: widget.draft.visitPurposeCodes.toList(),
    );

    if (!mounted) return;

    switch (result) {
      case Success():
        await AppDependencies.onboardingStorage.setOnboardingCompleted(
          widget.draft.email,
        );
        if (!mounted) return;
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute<void>(builder: (_) => const HomePage()),
          (route) => false,
        );
      case ResultFailure(:final failure):
        setState(() => _isSubmitting = false);
        AppTopNotification.showError(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DashSetupPage(
      background: 'ice-minimal-portrait.png',
      centerContent: true,
      footer: Row(
        children: [
          Expanded(
            flex: 2,
            child: DashSetupButton(
              'Sửa lại',
              outlined: true,
              onPressed: _isSubmitting
                  ? null
                  : () => Navigator.of(context).pop(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: DashSetupButton(
              'Bắt đầu khám phá',
              loading: _isSubmitting,
              onPressed: _handleStartExploring,
            ),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            key: const ValueKey('profile-ready-success-mark'),
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: const Color(0xFFE9F8EF),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFB7E8C9)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x2416A060),
                  blurRadius: 18,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: const Icon(
              Icons.check_rounded,
              size: 42,
              color: Color(0xFF16A060),
              semanticLabel: 'Hoàn tất thiết lập',
            ),
          ),
          const SizedBox(height: 20),
          const DashSetupHeading(
            'Hồ sơ của bạn\nđã sẵn sàng',
            'Cảm ơn bạn đã hoàn tất thiết lập. WayFlo sẽ mang đến những gợi ý phù hợp với sở thích của bạn.',
            center: true,
          ),
          const SizedBox(height: 24),
          DashVisitorCard(
            child: Column(
              children: [
                DashSetupInfoRow(
                  icon: Icons.person_outline,
                  title: 'Nhóm người dùng',
                  description: widget.draft.occupationTitle ?? 'Chưa chọn',
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(color: WfDashColors.cardBorder),
                ),
                DashSetupInfoRow(
                  icon: Icons.flag_outlined,
                  title: 'Mục đích',
                  description: widget.draft.visitPurposeTitles.isEmpty
                      ? 'Chưa chọn'
                      : widget.draft.visitPurposeTitles.join(', '),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Divider(color: WfDashColors.cardBorder),
                ),
                DashSetupInfoRow(
                  icon: Icons.shopping_bag_outlined,
                  title: 'Danh mục',
                  description: widget.draft.preferredCategoryNames.isEmpty
                      ? 'Chưa chọn'
                      : widget.draft.preferredCategoryNames.values.join(', '),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
