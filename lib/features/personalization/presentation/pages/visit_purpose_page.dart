import '../widgets/preference_icons.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/dash_setup_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/personalization_options.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/preferences_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_widgets.dart';

class VisitPurposePage extends StatefulWidget {
  const VisitPurposePage({
    super.key,
    required this.draft,
    required this.options,
  });

  final VisitorProfileDraft draft;
  final PersonalizationOptions options;

  @override
  State<VisitPurposePage> createState() => _VisitPurposePageState();
}

class _VisitPurposePageState extends State<VisitPurposePage> {
  IconData _purposeIcon(OptionItem item) => visitPurposeIcon(item);

  void _toggle(OptionItem item) {
    setState(() {
      if (widget.draft.visitPurposeCodes.contains(item.code)) {
        widget.draft.visitPurposeCodes.remove(item.code);
        widget.draft.visitPurposeTitles.remove(item.title);
      } else {
        widget.draft.visitPurposeCodes.add(item.code);
        widget.draft.visitPurposeTitles.add(item.title);
      }
    });
  }

  void _next() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            PreferencesPage(draft: widget.draft, options: widget.options),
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
            primaryEnabled: widget.draft.visitPurposeCodes.isNotEmpty,
            onPrimary: _next,
            onBack: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SetupStepHeader(step: 2, total: 3, trailing: ''),
          const SizedBox(height: 20),
          const DashSetupHeading('Bạn muốn làm gì?', 'Chọn một hoặc nhiều.'),
          const SizedBox(height: 16),
          Column(
            children: [
              for (final item in widget.options.visitPurposes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SetupOptionTile(
                    compact: true,
                    multiSelect: true,
                    title: item.title,
                    icon: _purposeIcon(item),
                    selected: widget.draft.visitPurposeCodes.contains(
                      item.code,
                    ),
                    onTap: () => _toggle(item),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}
