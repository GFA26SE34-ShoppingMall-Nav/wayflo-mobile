import 'package:flutter/material.dart';

/// Trims the visible field only after editing ends, preserving typing, selection,
/// IME composition and meaningful spaces/newlines inside free-form text.
/// Works with both explicit and TextField-owned controllers.
class TrimmedInput extends StatefulWidget {
  const TrimmedInput({super.key, required this.child});
  final Widget child;
  @override
  State<TrimmedInput> createState() => _TrimmedInputState();
}

class _TrimmedInputState extends State<TrimmedInput> {
  void _normalize(bool focused) {
    if (focused) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void visit(Element element) {
        final field = element.widget;
        if (field is EditableText && !field.readOnly) {
          if (field.focusNode.hasFocus) return;
          final controller = field.controller;
          final text = controller.text.trim();
          if (text != controller.text) {
            controller.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
          }
          return;
        }
        element.visitChildren(visit);
      }

      (context as Element).visitChildren(visit);
    });
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: _normalize,
    child: widget.child,
  );
}
