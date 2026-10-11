import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/app_logout_button.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'staff_ui_test.dart' as fixtures;

void main() {
  testWidgets(
    'Staff logout matches Visitor wording and cancellation retains page',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: StaffHomePage(
            source: fixtures.FakeStaff(),
            clock: () => fixtures.today,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tôi'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(AppLogoutButton));
      await tester.tap(find.text('Đăng xuất'));
      await tester.pumpAndSettle();
      expect(
        find.text('Phiên đăng nhập trên thiết bị này sẽ được đóng.'),
        findsOneWidget,
      );
      expect(find.text('Đăng xuất?'), findsOneWidget);
      expect(find.text('Xác nhận'), findsOneWidget);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(StaffHomePage), findsOneWidget);
    },
  );
  testWidgets('Loading disables duplicate taps and fits larger text', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
            child: SizedBox(
              width: 280,
              child: AppLogoutButton(loading: true, onPressed: () => taps++),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Đang đăng xuất…'));
    await tester.pump();
    expect(taps, 0);
    expect(tester.takeException(), isNull);
  });
}
