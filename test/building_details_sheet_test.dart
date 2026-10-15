import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'support/fake_favorites_source.dart';

const building = BuildingModel(
  id: 'building-1',
  name: 'Vincom Center Đồng Khởi',
  address: '72 Lê Thánh Tôn, Bến Nghé, Quận 1, TP. Hồ Chí Minh',
  latitude: 10.778046,
  longitude: 106.701833,
  openingTime: '09:30:00',
  closingTime: '22:00:00',
  description: 'Trung tâm thương mại tại trung tâm Quận 1.',
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('search entry opens building details expanded', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuildingDetailsSheet(
            building: building,
            onClose: () {},
            initiallyExpanded: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final sheet = tester.widget<DraggableScrollableSheet>(
      find.byType(DraggableScrollableSheet),
    );
    expect(sheet.initialChildSize, .78);
    expect(tester.takeException(), isNull);
  });

  test('Reads contact details and images from the backend DTO', () {
    final model = BuildingModel.fromJson({
      'buildingId': 'id',
      'buildingName': 'Name',
      'latitude': 10,
      'longitude': 106,
      'logo': 'https://example.com/logo.png',
      'images': ['https://example.com/photo.png', null, ''],
      'hotline': '02812345678',
      'website': 'https://example.com',
    });
    expect(model.logoUrl, 'https://example.com/logo.png');
    expect(model.images, ['https://example.com/photo.png']);
    expect(model.hotline, '02812345678');
    expect(model.website, 'https://example.com');
  });

  for (final width in [320.0, 390.0]) {
    testWidgets(
      'Sheet expands, scrolls and collapses without a close icon at width $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 740);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Padding(
                padding: const EdgeInsets.only(top: 32, bottom: 72),
                child: BuildingDetailsSheet(building: building, onClose: () {}),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final sheet = tester.widget<DraggableScrollableSheet>(
          find.byType(DraggableScrollableSheet),
        );
        final initialSize = sheet.controller!.size;
        expect(initialSize, lessThan(0.5));
        await tester.drag(
          find.byKey(const ValueKey('building-details-scroll')),
          const Offset(0, -520),
        );
        await tester.pumpAndSettle();
        expect(sheet.controller!.size, greaterThan(0.9));
        await tester.drag(
          find.byKey(const ValueKey('building-details-scroll')),
          const Offset(0, -380),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Thông tin liên hệ'),
          160,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('building-details-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.text('Thông tin liên hệ'), findsOneWidget);
        expect(tester.takeException(), isNull);
        // Pinned handle remains available after scrolling through the details.
        await tester.tap(
          find.bySemanticsLabel('Mở rộng hoặc thu gọn chi tiết tòa nhà'),
        );
        await tester.pumpAndSettle();
        expect(sheet.controller!.size, closeTo(initialSize, 0.01));
        expect(find.text(building.name).hitTestable(), findsOneWidget);
        expect(find.byIcon(Icons.close_rounded), findsNothing);
      },
    );
  }

  testWidgets('Favorite is kept on the account and can be removed', (
    tester,
  ) async {
    final favorites = FakeFavoritesSource();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuildingDetailsSheet(
            building: building,
            onClose: () {},
            favorites: favorites,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Lưu tòa nhà'));
    await tester.pumpAndSettle();
    expect((await favorites.ids()).buildingIds, {'building-1'});
    await tester.tap(find.byTooltip('Bỏ lưu tòa nhà'));
    await tester.pumpAndSettle();
    expect((await favorites.ids()).buildingIds, isEmpty);
  });

  testWidgets('a saved building shows its heart on', (tester) async {
    final favorites = FakeFavoritesSource();
    await favorites.setBuilding('building-1', true);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuildingDetailsSheet(
            building: building,
            onClose: () {},
            favorites: favorites,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Bỏ lưu tòa nhà'), findsOneWidget);
  });

  testWidgets('a failed save keeps the heart off and tells the visitor', (
    tester,
  ) async {
    final favorites = FakeFavoritesSource();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuildingDetailsSheet(
            building: building,
            onClose: () {},
            favorites: favorites,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    favorites.failure = StateError('offline');
    await tester.tap(find.byTooltip('Lưu tòa nhà'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Lưu tòa nhà'), findsOneWidget);
    expect(
      find.text('Không thể lưu tòa nhà. Vui lòng thử lại.'),
      findsOneWidget,
    );
  });
}
