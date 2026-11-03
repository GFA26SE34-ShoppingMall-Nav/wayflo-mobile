import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';

void main() {
  const items = [
    AppNavItem(Icons.map_outlined, 'Bản đồ', activeIcon: Icons.map_rounded),
    AppNavItem(Icons.auto_awesome_outlined, 'Trợ lý'),
    AppNavItem(Icons.sell_outlined, 'Ưu đãi'),
    AppNavItem(Icons.bookmark_border_rounded, 'Đã lưu'),
    AppNavItem(Icons.person_outline_rounded, 'Tôi'),
  ];

  for (final width in [320.0, 390.0]) {
    testWidgets('Visitor tab bar stays usable at $width', (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var selected = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              bottomNavigationBar: AppBottomNavigation(
                items: items,
                selectedIndex: selected,
                visitorStyle: true,
                mapStyle: true,
                onSelected: (index) => setState(() => selected = index),
              ),
            ),
          ),
        ),
      );

      expect(tester.getSize(find.byType(AppBottomNavigation)).height, 78);
      await tester.tap(find.text('Tôi'));
      await tester.pumpAndSettle();
      expect(selected, 4);
      final selectedIcon = tester.widget<Icon>(
        find.byIcon(Icons.person_outline_rounded),
      );
      expect(selectedIcon.color, WayFloTokens.brandBlue);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Visitor tab labels expose selected semantics', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          bottomNavigationBar: AppBottomNavigation(
            items: items,
            selectedIndex: 2,
            visitorStyle: true,
            onSelected: (_) {},
          ),
        ),
      ),
    );

    final semantics = tester.getSemantics(find.text('Ưu đãi'));
    expect(semantics.flagsCollection.isSelected, Tristate.isTrue);
  });
}
