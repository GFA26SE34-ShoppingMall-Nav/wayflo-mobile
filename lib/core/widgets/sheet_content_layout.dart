import 'package:flutter/material.dart';

/// Retains sheet content while its viewport changes within one layout mode.
/// The child still receives every layout constraint; data and dependency updates
/// invalidate the cache so this never freezes interactive or loaded content.
class SheetContentLayout extends StatefulWidget {
  const SheetContentLayout({
    super.key,
    required this.mode,
    required this.builder,
  });

  final Object Function(BoxConstraints constraints) mode;
  final LayoutWidgetBuilder builder;

  @override
  State<SheetContentLayout> createState() => _SheetContentLayoutState();
}

class _SheetContentLayoutState extends State<SheetContentLayout> {
  Widget? _content;
  Object? _mode;
  double? _width;

  @override
  void didUpdateWidget(covariant SheetContentLayout oldWidget) {
    super.didUpdateWidget(oldWidget);
    _content = null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _content = null;
  }

  @override
  Widget build(BuildContext context) {
    // Track changes that affect typography, safe areas and visual styling.
    MediaQuery.of(context);
    Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final mode = widget.mode(constraints);
        if (_content == null ||
            _mode != mode ||
            _width != constraints.maxWidth) {
          _mode = mode;
          _width = constraints.maxWidth;
          _content = widget.builder(context, constraints);
        }
        return _content!;
      },
    );
  }
}
