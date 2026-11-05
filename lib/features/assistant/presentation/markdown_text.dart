import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';

/// Draws the small markdown subset the assistant is allowed to use: **bold**, "- " and "1. " lists and line breaks.
/// Anything else stays plain text, so a stray symbol can never open a link or load a picture.
class MarkdownText extends StatelessWidget {
  const MarkdownText(this.data, {super.key, required this.style});

  final String data;
  final TextStyle style;

  static final _bullet = RegExp(r'^\s*[-*•]\s+(.*)$');
  static final _numbered = RegExp(r'^\s*(\d{1,2})[.)]\s+(.*)$');

  /// The text without bold markers, for short labels such as suggestion chips.
  static String plain(String text) =>
      text.replaceAll('**', '').replaceAll('__', '').trim();

  /// "**a** b" as spans: the parts between pairs of ** are bold. An unpaired ** is shown as written.
  static List<InlineSpan> inline(String text, TextStyle style) {
    final parts = text.split('**');
    if (parts.length < 3 || parts.length.isEven) {
      return [TextSpan(text: text, style: style)];
    }
    final bold = style.copyWith(fontWeight: WayFloTypography.bold);
    return [
      for (var i = 0; i < parts.length; i++)
        if (parts[i].isNotEmpty)
          TextSpan(text: parts[i], style: i.isOdd ? bold : style),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final blocks = <Widget>[];
    for (final line in data.split('\n')) {
      final bullet = _bullet.firstMatch(line);
      final numbered = _numbered.firstMatch(line);
      if (bullet != null || numbered != null) {
        final marker = bullet != null ? '•' : '${numbered!.group(1)}.';
        final body = bullet != null ? bullet.group(1)! : numbered!.group(2)!;
        blocks.add(
          Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 18, child: Text(marker, style: style)),
                Expanded(
                  child: Text.rich(TextSpan(children: inline(body, style))),
                ),
              ],
            ),
          ),
        );
      } else if (line.trim().isEmpty) {
        blocks.add(const SizedBox(height: 6));
      } else {
        blocks.add(
          Padding(
            padding: EdgeInsets.only(top: blocks.isEmpty ? 0 : 3),
            child: Text.rich(TextSpan(children: inline(line, style))),
          ),
        );
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: blocks,
    );
  }
}
