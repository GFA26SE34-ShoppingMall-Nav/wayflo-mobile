import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:wayflo_mobile/features/onboarding/presentation/pages/onboarding_page.dart';

void main() {
  String artwork(WidgetTester tester) {
    final image = tester.widget<Image>(
      find.byKey(const ValueKey('entry-background-image')),
    );
    final provider = image.image;
    final asset = provider is ResizeImage ? provider.imageProvider : provider;
    return (asset as AssetImage).assetName;
  }

  testWidgets('each onboarding slide uses its own bundled artwork', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: OnboardingPage()));
    await tester.pumpAndSettle();
    expect(
      artwork(tester),
      'assets/backgrounds/entry/approved-mall-discover.png',
    );
    for (final name in ['approved-mall-route.png', 'approved-mall-saved.png']) {
      await tester.drag(find.byType(PageView), const Offset(-700, 0));
      await tester.pumpAndSettle();
      expect(artwork(tester), 'assets/backgrounds/entry/$name');
    }
    expect(tester.takeException(), isNull);
    // Dispose the periodic slide timer rather than leaving it pending.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('entry forms retain the shared soft-blue background by default', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: DashEntryPage(child: Text('Form'))),
    );
    await tester.pumpAndSettle();
    expect(
      artwork(tester),
      'assets/backgrounds/entry/app-soft-blue-portrait.png',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('onboarding automatically cycles artwork without a skip action', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: OnboardingPage()));
    await tester.pumpAndSettle();
    expect(find.text('Bỏ qua'), findsNothing);
    expect(find.text('Đăng ký'), findsOneWidget);
    expect(find.text('Đăng nhập'), findsOneWidget);

    for (final name in [
      'approved-mall-route.png',
      'approved-mall-saved.png',
      'approved-mall-discover.png',
    ]) {
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(artwork(tester), 'assets/backgrounds/entry/$name');
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
  });
}
