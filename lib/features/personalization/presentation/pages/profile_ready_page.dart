import '../widgets/dash_setup_ui.dart' show DashSetupButton;
import 'package:flutter/cupertino.dart';
import '../widgets/mall_setup_background.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'dart:ui' as ui;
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

  void _editPreferences() {
    final navigator = Navigator.of(context);
    // Skip the permission confirmation and return to the last editable step.
    navigator.pop();
    navigator.pop();
  }

  Future<void> _handleStartExploring() async {
    if (_isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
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
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      AppTopNotification.showError(
        context,
        'Chưa thể lưu thiết lập. Vui lòng thử lại.',
      );
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_isSubmitting,
    child: Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: _isSubmitting,
          child: AbsorbPointer(
            absorbing: _isSubmitting,
            child: _buildPage(context),
          ),
        ),
        if (_isSubmitting) ...[
          Positioned.fill(
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 5, sigmaY: 5),
              child: const ModalBarrier(
                dismissible: false,
                color: WayFloTokens.glassHighlight,
              ),
            ),
          ),
          Center(
            child: Semantics(
              key: const ValueKey('profile-saving-status'),
              liveRegion: true,
              label: 'Đang lưu lựa chọn của bạn',
              child: const ExcludeSemantics(
                child: CupertinoActivityIndicator(
                  radius: 15,
                  color: WfDashColors.primary,
                ),
              ),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _buildPage(BuildContext context) => DashEntryPage(
    backgroundLayer: const MallSetupBackground(),
    footer: Row(
      children: [
        Expanded(
          flex: 2,
          child: DashSetupButton(
            'Sửa lại',
            outlined: true,
            onPressed: _isSubmitting ? null : _editPreferences,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: DashSetupButton(
            'Hoàn thành',
            onPressed: _isSubmitting ? null : _handleStartExploring,
          ),
        ),
      ],
    ),
    child: Column(
      children: [
        const Align(
          alignment: Alignment.centerLeft,
          child: DashEntryBrand(size: 24),
        ),
        SizedBox(
          height: (MediaQuery.sizeOf(context).height * .09).clamp(28.0, 72.0),
        ),
        const _ReadySuccessMark(),
        const SizedBox(height: 28),
        Text(
          'Sẵn sàng khám phá!',
          textAlign: TextAlign.center,
          style: WayFloTypography.title1.copyWith(
            fontSize: WayFloTypography.displaySmallSize,
            height: 1.16,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Những gợi ý dành riêng cho bạn.',
          textAlign: TextAlign.center,
          style: WayFloTypography.body.copyWith(
            color: WfDashColors.textSecondary,
            fontSize: WayFloTypography.bodySize,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 30),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            color: WayFloTokens.glassSurface,
            borderRadius: WayFloTokens.radiusCard,
            border: Border.all(color: WayFloTokens.borderSubtle),
            boxShadow: WayFloTokens.shadowSoft,
          ),
          child: Column(
            children: [
              _summary(
                Icons.person_outline_rounded,
                'Bạn là',
                widget.draft.occupationTitle ?? 'Chưa chọn',
              ),
              const Divider(height: 1, indent: 68),
              _summary(
                Icons.restaurant_rounded,
                'Bạn muốn',
                widget.draft.visitPurposeTitles.isEmpty
                    ? 'Chưa chọn'
                    : widget.draft.visitPurposeTitles.join(', '),
              ),
              const Divider(height: 1, indent: 68),
              _summary(
                Icons.local_cafe_outlined,
                'Bạn thích',
                widget.draft.preferredCategoryNames.isEmpty
                    ? 'Chưa chọn'
                    : widget.draft.preferredCategoryNames.values.join(', '),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _summary(IconData icon, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: WayFloTokens.bgTint,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: WayFloTokens.brandBlue, size: 25),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: WayFloTypography.body.copyWith(
                  color: WfDashColors.textSecondary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: WayFloTypography.body.copyWith(
                  color: WfDashColors.text,
                  fontSize: WayFloTypography.bodySize,
                  height: 1.3,
                  fontWeight: WayFloTypography.semibold,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ReadySuccessMark extends StatelessWidget {
  const _ReadySuccessMark();

  @override
  Widget build(BuildContext context) => Semantics(
    key: const ValueKey('profile-ready-success-mark'),
    label: 'Hoàn tất thiết lập',
    child: Container(
      width: 88,
      height: 88,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [WayFloTokens.brandBlue, WayFloTokens.actionPressed],
        ),
        boxShadow: [
          BoxShadow(
            color: WayFloTokens.accentOverlay,
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: const Icon(
        Icons.check_rounded,
        color: WayFloTokens.bgPrimary,
        size: 50,
        weight: 700,
      ),
    ),
  );
}
