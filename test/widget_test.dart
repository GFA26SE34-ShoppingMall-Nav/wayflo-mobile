import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/splash/presentation/pages/splash_page.dart';

void main() {
  testWidgets('App smoke test — SplashPage renders without crash', (
    WidgetTester tester,
  ) async {
    // Dispose before the five-second startup delay to cancel its timer.
    await tester.runAsync(() async {
      await tester.pumpWidget(const MaterialApp(home: SplashPage()));
      // Verify the splash screen rendered.
      expect(find.byType(SplashPage), findsOneWidget);
    });
    // Pump and settle to drain any remaining timers so the test framework is
    // satisfied that no pending timers remain.
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
