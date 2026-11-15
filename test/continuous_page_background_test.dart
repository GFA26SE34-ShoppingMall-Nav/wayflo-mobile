import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/store_catalog_backdrop.dart';

void main() {
  for (final modern in [false, true]) {
    testWidgets(
      'default non-map scaffold includes header and avoids duplicate body artwork modern=$modern',
      (t) async {
        await t.pumpWidget(
          MaterialApp(
            home: DashVisitorScaffold(
              modern: modern,
              backgroundColor: Colors.white,
              appBar: AppBar(title: const Text('Chi tiết địa điểm')),
              body: const StoreCatalogBackdrop(
                child: Center(child: Text('POI')),
              ),
            ),
          ),
        );
        final image = find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName.contains('app-soft-blue'),
        );
        expect(image, findsOneWidget);
        expect(t.getTopLeft(image), t.getTopLeft(find.byType(Scaffold)));
        expect(t.getSize(image), t.getSize(find.byType(Scaffold)));
        expect(
          t.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
          Colors.transparent,
        );
        final theme = Theme.of(t.element(find.byType(AppBar))).appBarTheme;
        expect(theme.backgroundColor, Colors.transparent);
        expect(theme.scrolledUnderElevation, 0);
        expect(theme.systemOverlayStyle?.statusBarColor, Colors.transparent);
        expect(
          t.getTopLeft(find.text('POI')).dy,
          greaterThan(t.getBottomLeft(find.byType(AppBar)).dy),
        );
        expect(t.takeException(), isNull);
      },
    );
  }
  testWidgets(
    'artwork covers header, body and footer once without changing layout',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: DashVisitorScaffold(
            background: 'app-soft-blue-portrait.png',
            appBar: MapFlowAppBar(title: 'Title', onBack: () {}),
            body: const Center(child: Text('Body')),
            bottomNavigationBar: const FlowActionBar(child: Text('Footer')),
          ),
        ),
      );
      final appBar = t.widget<AppBar>(find.byType(AppBar));
      expect(appBar.backgroundColor, Colors.transparent);
      expect(
        t.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        Colors.transparent,
      );
      final image = find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName.contains('app-soft-blue'),
      );
      expect(image, findsOneWidget);
      expect(t.getSize(image), t.getSize(find.byType(Scaffold)));
      expect(
        t.getBottomLeft(find.text('Body')).dy,
        greaterThan(t.getBottomLeft(find.byType(AppBar)).dy),
      );
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('map scaffold without artwork remains opaque', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: DashVisitorScaffold(
          background: null,
          appBar: MapFlowAppBar(title: 'Map', onBack: () {}),
          body: const Text('Map'),
        ),
      ),
    );
    expect(find.byType(ContinuousPageBackground), findsNothing);
    expect(t.widget<AppBar>(find.byType(AppBar)).backgroundColor, Colors.white);
  });
}
