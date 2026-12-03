import 'package:wayflo_mobile/core/widgets/trimmed_input.dart';
import 'package:wayflo_mobile/features/visitor/presentation/assistant_glass_ui.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';

/// Like / dislike under one of the assistant's answers: small and faint until the visitor picks one.
class AssistantFeedbackBar extends StatelessWidget {
  const AssistantFeedbackBar({
    super.key,
    required this.value,
    required this.onTap,
    this.busy = false,
  });

  final AssistantFeedback? value;
  final ValueChanged<AssistantRating> onTap;

  /// A rating is on its way: the buttons wait for it.
  final bool busy;

  @override
  Widget build(BuildContext context) {
    Widget button(AssistantRating rating) {
      final like = rating == AssistantRating.like;
      return IconButton(
        tooltip: like ? 'Câu trả lời hữu ích' : 'Câu trả lời chưa ổn',
        isSelected: value?.rating == rating,
        visualDensity: VisualDensity.compact,
        iconSize: 18,
        constraints: const BoxConstraints.tightFor(
          width: WayFloTokens.minimumTouchTarget,
          height: WayFloTokens.minimumTouchTarget,
        ),
        color: WayFloTokens.textSecondary.withValues(alpha: 0.7),
        selectedIcon: Icon(
          like ? Icons.thumb_up_alt : Icons.thumb_down_alt,
          color: WayFloTokens.brandBlue,
        ),
        icon: Icon(
          like ? Icons.thumb_up_alt_outlined : Icons.thumb_down_alt_outlined,
        ),
        onPressed: busy ? null : () => onTap(rating),
      );
    }

    return Semantics(
      container: true,
      label: 'Đánh giá câu trả lời',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          button(AssistantRating.like),
          button(AssistantRating.dislike),
        ],
      ),
    );
  }
}

/// Quick words for what went wrong. They only fill the comment in: the visitor can change it or write more,
/// since no short list covers every case.
const assistantFeedbackSuggestions = [
  'Thông tin sai',
  'Chỉ đường sai',
  'Không hiểu câu hỏi',
  'Không giúp được',
];

/// The comment with [suggestion] added: as it is when empty, after a comma otherwise, never twice, and never
/// past [AssistantFeedback.maxComment].
String withSuggestion(String comment, String suggestion) {
  final text = comment.trim();
  if (text.toLowerCase().contains(suggestion.toLowerCase())) return text;
  final next = text.isEmpty
      ? suggestion
      : '${text.replaceFirst(RegExp(r'[,.;]+$'), '')}, ${suggestion[0].toLowerCase()}${suggestion.substring(1)}';
  return next.length > AssistantFeedback.maxComment ? text : next;
}

/// Asks what was wrong with the answer. Dismissing the sheet still keeps the dislike, without a comment.
Future<AssistantFeedback> askWhatWentWrong(BuildContext context) async {
  final picked = await showAssistantGlassSheet<AssistantFeedback>(
    context: context,
    builder: (_) => const _CommentSheet(),
  );
  return picked ?? const AssistantFeedback(AssistantRating.dislike);
}

class _CommentSheet extends StatefulWidget {
  const _CommentSheet();

  @override
  State<_CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends State<_CommentSheet> {
  final _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  void _fill(String suggestion) {
    final next = withSuggestion(_comment.text, suggestion);
    _comment.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.zero,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Câu trả lời chưa ổn ở đâu?',
                style: WayFloTypography.title2,
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final suggestion in assistantFeedbackSuggestions)
                    WayFloFilterChip(
                      label: suggestion,
                      selected: _comment.text.contains(suggestion),
                      onSelected: (_) => setState(() => _fill(suggestion)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TrimmedInput(
                child: TextField(
                  controller: _comment,
                  maxLength: AssistantFeedback.maxComment,
                  minLines: 2,
                  maxLines: 4,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Góp ý của bạn (không bắt buộc)',
                    filled: true,
                    fillColor: WayFloTokens.glassTint,
                    border: OutlineInputBorder(
                      borderRadius: WayFloTokens.radiusControl,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Câu hỏi và câu trả lời này được gửi kèm để đội WayFlo cải thiện trợ lý.',
                style: WayFloTypography.footnote.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: WayFloButton(
                  label: 'Gửi',
                  onPressed: () {
                    final comment = _comment.text.trim();
                    Navigator.pop(
                      context,
                      AssistantFeedback(
                        AssistantRating.dislike,
                        comment: comment.isEmpty ? null : comment,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
