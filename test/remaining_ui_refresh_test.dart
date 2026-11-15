import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_poi_list_page.dart';
import 'building_poi_ui_test.dart' as pois;

void main() {
  testWidgets('visitor layouts use the same Step 0 colors', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: DashVisitorScaffold(
          body: Builder(
            builder: (context) {
              expect(
                Theme.of(context).colorScheme.primary,
                WayFloTokens.brandBlue,
              );
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    await t.pumpWidget(
      MaterialApp(
        home: DashVisitorScaffold(
          modern: true,
          background: 'app-soft-blue-portrait.png',
          body: Builder(
            builder: (context) {
              expect(
                Theme.of(context).colorScheme.primary,
                WayFloTokens.brandBlue,
              );
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    // Modern screens intentionally reuse the same full-screen Splash artwork.
    expect(find.byType(Image), findsOneWidget);
  });

  for (final large in [false, true]) {
    testWidgets('catalog compact rows large=$large', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = large ? const Size(320, 640) : const Size(393, 820);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final source = pois.FakePois();
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
            child: child!,
          ),
          home: BuildingPoiListPage(
            building: pois.testBuilding,
            source: source,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Cửa hàng & tiện ích'), findsOneWidget);
      await t.scrollUntilVisible(
        find.byType(FlowPoiRow),
        160,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.byType(FlowPoiRow), findsOneWidget);
      expect(find.byTooltip('Lọc theo trạng thái'), findsNothing);
      expect(find.text('Chưa có ảnh'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
}
