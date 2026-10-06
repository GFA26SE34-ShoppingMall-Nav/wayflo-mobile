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
          Expanded(child: _buildOptions()),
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
              style: const TextStyle(color: setupMuted, fontSize: 13.5),
            ),
            const SizedBox(height: 10),
            TextButton(onPressed: _loadOptions, child: const Text('Thử lại')),
          ],
        ),
      );
    }

    final items = _options!.visitorTypes;
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (_, index) {
        final item = items[index];
        return SetupOptionTile(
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
