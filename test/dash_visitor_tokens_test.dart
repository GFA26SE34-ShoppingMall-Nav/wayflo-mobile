import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';
import 'support/fake_notification_source.dart';

void main() {
  testWidgets(
    'Visitor scoped controls use semantic HIG geometry and input 16',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: DashVisitorTheme(
            child: Scaffold(
              body: Column(
                children: [
                  ReferenceSearchField(hint: 'Tìm kiếm'),
                  ReferenceIconButton(
                    icon: Icons.search,
                    label: 'Tìm',
                    onPressed: () {},
                  ),
                  AppPrimaryButton(text: 'Tiếp tục', onPressed: () {}),
                ],
              ),
            ),
          ),
        ),
      );
      final button = t.widget<ElevatedButton>(find.byType(ElevatedButton));
      expect(
        button.style!.shape!.resolve({}),
        const RoundedRectangleBorder(borderRadius: WayFloTokens.radiusButton),
      );
      expect(t.widget<TextField>(find.byType(TextField)).style!.fontSize, 16);
      final surface = t.widget<Container>(
        find
            .descendant(
              of: find.byType(ReferenceSurface),
              matching: find.byType(Container),
            )
            .first,
      );
      expect(
        (surface.decoration! as BoxDecoration).borderRadius,
        WayFloTokens.radiusCard,
      );
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              expect(DashVisitorScope.active(context), isFalse);
              return const SizedBox();
            },
          ),
        ),
      );
    },
  );
  testWidgets('Visitor bottom bar uses 64px and selected tab stays tappable', (
    t,
  ) async {
    var selected = -1;
    await t.pumpWidget(
      MaterialApp(
        home: DashVisitorTheme(
          child: Scaffold(
            bottomNavigationBar: AppBottomNavigation(
              items: const [
                AppNavItem(Icons.map_outlined, 'Bản đồ'),
                AppNavItem(Icons.person_outline, 'Tôi'),
              ],
              selectedIndex: 0,
              onSelected: (value) => selected = value,
            ),
          ),
        ),
      ),
    );
    expect(t.getSize(find.byType(AppBottomNavigation)).height, 64);
    await t.tap(find.text('Tôi'));
    expect(selected, 1);
    expect(t.takeException(), isNull);
  });
  for (final notifications in [false, true]) {
    testWidgets(
      'Settings ${notifications ? 'notifications' : 'map'} preserve unsupported state',
      (t) async {
        await t.pumpWidget(
          MaterialApp(
            home: VisitorPreviewSettingsPage(
              notifications: notifications,
              notificationSource: FakeNotificationSource(),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(
          find.byType(Switch),
          notifications ? findsNWidgets(3) : findsNothing,
        );
        expect(
          find.text('Chưa hỗ trợ'),
          notifications ? findsNothing : findsNWidgets(3),
        );
        expect(find.byType(DashVisitorPage), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }
}
