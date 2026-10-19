import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/entry_mockup_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/poi_detail_sheet.dart';
import 'support/fake_favorites_source.dart';

void main() {
  test(
    'approved mobile geometry is opt-in, not a global Staff/web rewrite',
    () {
      final base = DashVisitorTheme.themeData(ThemeData());
      final mobile = EntryMockupTheme.apply(base);
      expect(base.extension<MobileMockupGeometry>(), isNull);
      expect(mobile.extension<MobileMockupGeometry>(), isNotNull);
      expect(WfDashRadius.base, 8);
      expect(
        (mobile.inputDecorationTheme.enabledBorder as OutlineInputBorder)
            .borderRadius,
        EntryMockupTheme.radius,
      );
      expect(EntryMockupTheme.action().minimumSize!.resolve({})!.height, 52);
    },
  );

  Future<void> mount(WidgetTester tester, FakeFavoritesSource source) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PoiDetailSheet(
            name: 'Nike',
            floorTitle: 'Tầng 1',
            now: DateTime(2026, 10, 18),
            poiId: 'p1',
            favorites: source,
            onClose: () {},
            onDirections: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('POI map bookmark uses existing account favorites API', (
    tester,
  ) async {
    final source = FakeFavoritesSource();
    await mount(tester, source);
    await tester.tap(find.byTooltip('Lưu địa điểm'));
    await tester.pumpAndSettle();
    expect((await source.ids()).poiIds, contains('p1'));
    expect(find.byTooltip('Bỏ lưu địa điểm'), findsOneWidget);
    await tester.tap(find.byTooltip('Bỏ lưu địa điểm'));
    await tester.pumpAndSettle();
    expect((await source.ids()).poiIds, isNot(contains('p1')));
  });
  testWidgets('failed bookmark read can retry without inventing saved state', (
    tester,
  ) async {
    final source = FakeFavoritesSource()..failure = StateError('offline');
    await mount(tester, source);
    expect(find.byTooltip('Thử lại trạng thái đã lưu'), findsOneWidget);
    expect(find.byTooltip('Bỏ lưu địa điểm'), findsNothing);
    source.failure = null;
    await tester.tap(find.byTooltip('Thử lại trạng thái đã lưu'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Lưu địa điểm'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
