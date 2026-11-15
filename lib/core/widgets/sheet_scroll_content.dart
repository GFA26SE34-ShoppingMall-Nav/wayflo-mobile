import 'package:flutter/material.dart';

/// Keeps a sheet's controls visible while allowing its content to scroll.
class SheetScrollContent extends StatelessWidget {
  const SheetScrollContent({
    super.key,
    required this.header,
    required this.children,
    this.padding = EdgeInsets.zero,
    this.keyboardDismissBehavior = ScrollViewKeyboardDismissBehavior.manual,
  });

  final List<Widget> header;
  final List<Widget> children;
  final EdgeInsets padding;
  final ScrollViewKeyboardDismissBehavior keyboardDismissBehavior;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        // The keyboard or landscape can leave too little room to pin controls.
        if (constraints.maxHeight < 132 * scale) {
          return ListView(
            shrinkWrap: true,
            keyboardDismissBehavior: keyboardDismissBehavior,
            children: [...header, ...children],
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...header,
            Flexible(
              child: ListView(
                shrinkWrap: true,
                keyboardDismissBehavior: keyboardDismissBehavior,
                children: children,
              ),
            ),
          ],
        );
      },
    ),
  );
}
