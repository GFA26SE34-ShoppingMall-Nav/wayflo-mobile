import 'package:flutter/material.dart';

/// Reveals a variable-height lazy row without retaining every offscreen row.
Future<void> revealLazyListItem({
  required ScrollController controller,
  required List<GlobalKey> keys,
  required int index,
  required bool Function() isCurrent,
  required Duration duration,
}) async {
  if (index < 0 || index >= keys.length) return;
  for (var attempt = 0; attempt <= keys.length; attempt++) {
    if (!isCurrent() || !controller.hasClients) return;
    final context = keys[index].currentContext;
    if (context != null && context.mounted) {
      await Scrollable.ensureVisible(context, duration: duration);
      return;
    }
    final position = controller.position;
    if (!position.hasContentDimensions) return;
    final mountedIndices = [
      for (var i = 0; i < keys.length; i++)
        if (keys[i].currentContext != null) i,
    ];
    final direction = mountedIndices.isNotEmpty && index < mountedIndices.first
        ? -1
        : 1;
    final next =
        (position.pixels + direction * position.viewportDimension * .85).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        );
    if (next == position.pixels) return;
    controller.jumpTo(next);
    await WidgetsBinding.instance.endOfFrame;
  }
}
