// Opt-in desktop visual review: flutter test --update-goldens
// --dart-define=UI_PREVIEWS=true test/ui_visual_preview_test.dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_discovery_pages.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'staff_ui_test.dart' as fixtures;

void main() {
  const enabled = bool.fromEnvironment('UI_PREVIEWS');
  for (final staff in [false, true]) {
    testWidgets('${staff ? 'Staff' : 'Visitor'} visual preview', (
      tester,
    ) async {
      final font = FontLoader('WayFloPreview')
        ..addFont(
          Future.value(
            ByteData.sublistView(
              File('C:/Windows/Fonts/arial.ttf').readAsBytesSync(),
            ),
          ),
        );
      await tester.runAsync(font.load);
      final icons = FontLoader('MaterialIcons')
        ..addFont(
          Future.value(
            ByteData.sublistView(
              File(
                'C:/SDK_Flutter_ ADR/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
              ).readAsBytesSync(),
            ),
          ),
        );
      await tester.runAsync(icons.load);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final theme = AppTheme.light;
      await tester.pumpWidget(
        MaterialApp(
          theme: theme.copyWith(
            textTheme: theme.textTheme.apply(fontFamily: 'WayFloPreview'),
            primaryTextTheme: theme.primaryTextTheme.apply(
              fontFamily: 'WayFloPreview',
            ),
          ),
          home: RepaintBoundary(
            key: const ValueKey('preview'),
            child: staff
                ? StaffHomePage(
                    source: fixtures.FakeStaff(),
                    clock: () => fixtures.today,
                    mapBuilder: (_) => const Center(child: Text('Bản đồ')),
                  )
                : Scaffold(
                    body: VisitorOffersPage(onExplore: () {}),
                    bottomNavigationBar: AppBottomNavigation(
                      items: const [
                        AppNavItem(Icons.map_outlined, 'Bản đồ'),
                        AppNavItem(Icons.auto_awesome, 'Trợ lý'),
                        AppNavItem(
                          Icons.confirmation_number_outlined,
                          'Ưu đãi',
                        ),
                        AppNavItem(Icons.favorite_outline, 'Đã lưu'),
                        AppNavItem(Icons.person_outline, 'Tôi'),
                      ],
                      selectedIndex: 2,
                      onSelected: (_) {},
                    ),
                  ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await expectLater(
        find.byKey(const ValueKey('preview')),
        matchesGoldenFile(
          '../build/ui-previews/${staff ? 'staff' : 'visitor'}.png',
        ),
      );
    }, skip: !enabled);
  }
}
