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
              itemCount: widget.options.visitPurposes.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, index) {
                final item = widget.options.visitPurposes[index];
                return SetupOptionTile(
                  icon: personalizationOptionIcon(
                    item.iconKey,
                    fallback: Icons.flag_outlined,
                  ),
                  title: item.title,
                  selected: widget.draft.visitPurposeCodes.contains(item.code),
                  onTap: () => _toggle(item),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          SetupBottomActions(
            primaryText: 'Tiếp tục',
            primaryEnabled: widget.draft.visitPurposeCodes.isNotEmpty,
            onPrimary: _next,
            onSkip: _next,
          ),
        ],
      ),
    );
  }
}
