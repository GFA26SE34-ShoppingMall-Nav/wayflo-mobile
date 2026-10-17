import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:wayflo_mobile/features/onboarding/presentation/pages/onboarding_page.dart';

void main() {
  testWidgets(
    'Each onboarding slide has its own useful copy and one brand wordmark',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: OnboardingPage()));
      expect(find.byType(DashEntryBrand), findsOneWidget);
      expect(find.text('WayFlo xin chào!'), findsNothing);
      expect(find.text('Khám phá từng tầng'), findsOneWidget);
      final pageView = tester.widget<PageView>(find.byType(PageView));
      pageView.controller!.jumpToPage(1);
      await tester.pump();
      expect(find.text('Tìm đường dễ dàng'), findsOneWidget);
      expect(
        tester.widget<DashEntryPage>(find.byType(DashEntryPage)).background,
        'mall-navigation-portrait.png',
      );
      pageView.controller!.jumpToPage(2);
      await tester.pump();
      expect(find.text('Thêm điểm đến, thêm niềm vui'), findsOneWidget);
      expect(find.text('Đăng ký ngay'), findsOneWidget);
      expect(find.text('Đăng nhập'), findsOneWidget);
      expect(find.text('Bỏ qua'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
