import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/app_feedback.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import 'package:wayflo_mobile/core/widgets/sky_mobile_page.dart';
import 'package:wayflo_mobile/features/staff/data/staff_source.dart';
import 'package:wayflo_mobile/features/staff/presentation/reference_staff_widgets.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';
import 'support/fake_notification_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';

void main() {
  test(
    'Reference UI uses the approved dashboard palette; root theme uses the same tokens',
    () {
      expect(AppColors.primary, WfDashColors.primary);
      expect(ReferenceStyle.blue, WfDashColors.primary);
      expect(ReferenceStyle.ink, WfDashColors.text);
      expect(ReferenceStyle.line, WfDashColors.cardBorder);
    },
  );

  testWidgets('State panel keeps real retry callback and status icon', (
    t,
  ) async {
    var retries = 0;
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: VisitorStateCard(
            icon: Icons.wifi_off,
            title: 'Chưa tải được',
            message: 'Vui lòng thử lại.',
            action: 'Thử lại',
            onAction: () => retries++,
          ),
        ),
      ),
    );
    expect(find.byType(AppStatePanel), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off), findsOneWidget);
    await t.tap(find.text('Thử lại'));
    expect(retries, 1);
  });

  testWidgets('Primary actions are text-only by default and keep 48px target', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppPrimaryButton(text: 'Tiếp tục', onPressed: () {}),
        ),
      ),
    );
    expect(find.byType(Icon), findsNothing);
    expect(
      t.getSize(find.byType(ElevatedButton)).height,
      greaterThanOrEqualTo(48),
    );
  });

  testWidgets('Account rows use plain text and retain navigation', (t) async {
    var opened = false;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SkyMenuRow(
            icon: Icons.person,
            title: 'Thông tin cá nhân',
            subtitle: 'Cập nhật thông tin',
            onTap: () => opened = true,
          ),
        ),
      ),
    );
    expect(find.byIcon(Icons.person), findsNothing);
    await t.tap(find.text('Thông tin cá nhân'));
    expect(opened, isTrue);
  });

  for (final status in [
    'IN_PROGRESS',
    'COMPLETED',
    'SCHEDULED',
    'NO_SHOW',
    'CANCELLED',
  ]) {
    testWidgets('Shift $status has the correct semantic colour', (t) async {
      final shift = StaffShift(
        id: 's',
        buildingId: 'b',
        staffId: 'me',
        type: 'MORNING',
        start: DateTime(2026, 10, 16, 8),
        end: DateTime(2026, 10, 16, 16),
        status: status,
      );
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReferenceShiftCard(shift: shift, onTap: () {}),
          ),
        ),
      );
      final badge = t.widget<AppStatusBadge>(find.byType(AppStatusBadge));
      expect(badge.color, switch (status) {
        'IN_PROGRESS' => WfDashColors.success,
        'SCHEDULED' => WfDashSemantic.warningText,
        'NO_SHOW' => WfDashColors.danger,
        _ => WfDashColors.textSecondary,
      });
      expect(find.text(shift.statusLabel), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  for (final notifications in [true, false]) {
    for (final scale in [1.0, 1.5, 2.0]) {
      testWidgets('Settings notifications=$notifications fit 320px at $scale', (
        t,
      ) async {
        t.view.physicalSize = const Size(320, 640);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: VisitorPreviewSettingsPage(
              notifications: notifications,
              notificationSource: FakeNotificationSource(),
            ),
          ),
        );
        await t.pumpAndSettle();
        if (notifications) {
          expect(find.byType(Switch), findsNothing);
          await t.tap(find.byTooltip('Tùy chọn nhận thông báo'));
          await t.pumpAndSettle();
        }
        expect(
          find.byType(Switch),
          notifications ? findsNWidgets(5) : findsNothing,
        );
        if (!notifications) {
          await t.scrollUntilVisible(
            find.byKey(const ValueKey('capability-state-0')),
            160,
          );
          expect(find.text('Chưa hỗ trợ'), findsWidgets);
        }
        expect(t.takeException(), isNull);
      });
    }
  }
}
