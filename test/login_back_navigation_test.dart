import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/onboarding/presentation/pages/onboarding_page.dart';

void main() {
  for (final systemBack in [false, true]) {
    testWidgets('root login back reaches onboarding system=$systemBack', (
      t,
    ) async {
      await t.pumpWidget(const MaterialApp(home: LoginPage()));
      await t.pumpAndSettle();
      if (systemBack) {
        await t.binding.handlePopRoute();
      } else {
        await t.tap(find.byTooltip('Quay lại'));
      }
      await t.pumpAndSettle();
      expect(find.byType(OnboardingPage), findsOneWidget);
      expect(find.byType(LoginPage), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());
    });
  }
  testWidgets('pushed login back returns to the existing route', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LoginPage()),
              ),
              child: const Text('Open login'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Open login'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Quay lại'));
    await t.pumpAndSettle();
    expect(find.text('Open login'), findsOneWidget);
    expect(find.byType(OnboardingPage), findsNothing);
  });
}
