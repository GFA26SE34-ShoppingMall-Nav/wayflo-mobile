import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The map-first UI now requires the visitor to open its collapsed directory.
Future<void> openIndoorDirectory(WidgetTester tester) async {
  final open = find.byKey(const ValueKey('indoor-directory-open'));
  if (open.evaluate().isEmpty) return;
  await tester.drag(open, const Offset(0, -180));
  await tester.pumpAndSettle();
}
