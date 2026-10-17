import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/dash_setup_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/personalization_options.dart';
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
  PersonalizationOptions? _options;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final result = await AppDependencies.getPersonalizationOptions();
    if (!mounted) return;

    switch (result) {
      case Success(:final data):
        setState(() {
          _options = data;
          _isLoading = false;
          if (data.visitorTypes.isEmpty || data.visitPurposes.isEmpty) {
            _errorMessage = 'Hệ thống chưa cấu hình đầy đủ dữ liệu khảo sát.';
          }
        });
      case ResultFailure(:final failure):
        setState(() {
          _isLoading = false;
          _errorMessage = failure.message;
        });
    }
  }

  void _next() {
    final options = _options;
    if (options == null || _errorMessage != null) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VisitPurposePage(draft: widget.draft, options: options),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DashSetupPage(
      background: 'ice-minimal-portrait.png',
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SetupBottomActions(
            horizontal: true,
            primaryText: 'Tiếp tục',
            primaryEnabled: widget.draft.occupationCode != null,
            onPrimary: _next,
            onSkip: _next,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const DashSetupBack(),
          const SizedBox(height: 16),
          const SetupStepHeader(step: 1, total: 3, trailing: ''),
          const SizedBox(height: 20),
          const DashSetupHeading(
            'Bạn là ai?',
            'Chọn nhóm phù hợp nhất để WayFlo gợi ý trải nghiệm dành cho bạn.',
          ),
          const SizedBox(height: 16),
          _buildOptions(),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _buildOptions() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2.5));
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const WfDashTextStyle.body(color: setupMuted),
            ),
            const SizedBox(height: 10),
            TextButton(onPressed: _loadOptions, child: const Text('Thử lại')),
          ],
        ),
      );
    }

    final items = _options!.visitorTypes;
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, index) {
        final item = items[index];
        return SetupOptionTile(
          compact: true,
          icon: personalizationOptionIcon(
            item.iconKey,
            fallback: Icons.person_outline_rounded,
          ),
          title: item.title,
          selected: widget.draft.occupationCode == item.code,
          onTap: () {
            setState(() {
              widget.draft.occupationCode = item.code;
              widget.draft.occupationTitle = item.title;
            });
          },
        );
      },
    );
  }
}
