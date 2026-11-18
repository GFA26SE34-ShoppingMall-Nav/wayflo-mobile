import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';
import 'support/fake_notification_source.dart';

void main() {
  testWidgets(
    'compact preferences support large text and preserve all preference keys',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final source = FakeNotificationSource(
        preferences: {
          for (final key in [
            'EVENT',
            'PROMOTION',
            'ACCOUNT',
            'INCIDENT',
            'REVIEW',
          ])
            key: true,
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: VisitorPreviewSettingsPage(
            notifications: true,
            preferencesOnly: true,
            notificationSource: source,
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final type in [
        'EVENT',
        'PROMOTION',
        'ACCOUNT',
        'INCIDENT',
        'REVIEW',
      ]) {
        final toggle = find.byKey(ValueKey('notification-preference-$type'));
        await tester.scrollUntilVisible(toggle, 150);
        await tester.pumpAndSettle();
        await tester.ensureVisible(toggle);
        await tester.pumpAndSettle();
        await tester.tap(toggle);
        await tester.pumpAndSettle();
        expect((await source.preferences())[type], isFalse);
        expect(tester.takeException(), isNull);
      }
      await tester.scrollUntilVisible(
        find.text('Cài đặt trên điện thoại'),
        150,
      );
      expect(find.text('Cài đặt trên điện thoại'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
