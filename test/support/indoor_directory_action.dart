import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The map-first UI now requires the visitor to open its collapsed directory.
Future<void> openIndoorDirectory(WidgetTester tester) async {
  final open = find.byKey(const ValueKey('indoor-directory-open'));
  if (open.evaluate().isEmpty) return;
  await tester.timedDrag(
    open,
    const Offset(0, -180),
    const Duration(milliseconds: 300),
  );
  await pumpIndoorTransition(tester);
}

/// Advance finite UI transitions while the map continues scheduling frames.
Future<void> pumpIndoorTransition(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  await tester.pump();
}
