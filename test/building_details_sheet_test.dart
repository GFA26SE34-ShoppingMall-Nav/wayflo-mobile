import 'building_events_section_test.dart' show Events;
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_photo_gallery.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/map_building_preview.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'support/fake_favorites_source.dart';
import 'support/fake_recommendation_source.dart';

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
            eventSource: Events(),
            reviews: const BuildingReviewCollection(items: [], isMock: false),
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
    expect(sheet.initialChildSize, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('both detail entries hydrate missing building photos', (
    tester,
  ) async {
    for (final fullPage in [false, true]) {
      var calls = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BuildingDetailsSheet(
              eventSource: Events(),
              reviews: const BuildingReviewCollection(items: [], isMock: false),
              building: building,
              fullPage: fullPage,
              initiallyExpanded: true,
              favorites: FakeFavoritesSource(),
              recommendationSource: FakeRecommendationSource(),
              onClose: () {},
              buildingLoader: (id) async {
                calls++;
                expect(id, building.id);
                return BuildingModel(
                  id: id,
                  name: building.name,
                  address: building.address,
                  latitude: 10,
                  longitude: 106,
                  images: const ['https://example.com/building-photo.png'],
                  logoUrl: 'https://example.com/building-logo.png',
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(calls, 1);
      final gallery = tester.widget<BuildingPhotoGallery>(
        find.byType(BuildingPhotoGallery),
      );
      expect(
        gallery.photos.single.source,
        'https://example.com/building-photo.png',
      );
      expect(find.byType(PinnedHeaderSliver), findsNothing);
      final preview = tester.widget<MapBuildingPreview>(
        find.byType(MapBuildingPreview),
      );
      expect(preview.imageUrl, 'https://example.com/building-logo.png');
      expect(preview.onPhotos, isNotNull);
      preview.onPhotos!();
      await tester.pumpAndSettle();
      expect(find.byType(PageView), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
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
      'Sheet expands, scrolls and collapses with compact identity at width $width',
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
                child: BuildingDetailsSheet(
                  eventSource: Events(),
                  reviews: const BuildingReviewCollection(
                    items: [],
                    isMock: false,
                  ),
                  building: building,
                  recommendationSource: FakeRecommendationSource(),
                  onClose: () {},
                ),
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
        expect(initialSize, lessThan(0.7));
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
      },
    );
  }

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'Details expands in place and contacts stay inside, text=$scale',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var directions = 0, closed = 0;
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: Stack(
                children: [
                  BuildingDetailsSheet(
                    eventSource: Events(),
                    reviews: const BuildingReviewCollection(
                      items: [],
                      isMock: false,
                    ),
                    building: building,
                    onClose: () => closed++,
                    bottomInset: 64,
                    favorites: FakeFavoritesSource(),
                    recommendationSource: FakeRecommendationSource(),
                    onStartDirections: () => directions++,
                  ),
                  const Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: SizedBox(
                      height: 64,
                      child: ColoredBox(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final sheet = tester.widget<DraggableScrollableSheet>(
          find.byType(DraggableScrollableSheet),
        );
        final initial = sheet.controller!.size;
        expect(find.text('Website'), findsNothing);
        expect(find.text('Giới thiệu'), findsNothing);
        await tester.ensureVisible(find.byTooltip('Xem chi tiết tòa nhà'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Xem chi tiết tòa nhà'));
        await tester.pumpAndSettle();
        expect(sheet.controller!.size, greaterThan(initial));
        await tester.scrollUntilVisible(
          find.text('Thông tin liên hệ'),
          140,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('building-details-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.text('Thông tin liên hệ'), findsOneWidget);
        expect(find.text('Hotline'), findsOneWidget);
        expect(find.text('Website'), findsOneWidget);
        expect(find.text('Chưa cập nhật'), findsNWidgets(2));
        expect(
          tester
              .widget<InkWell>(
                find
                    .ancestor(
                      of: find.text('Website'),
                      matching: find.byType(InkWell),
                    )
                    .first,
              )
              .onTap,
          isNull,
        );
        await tester.tap(
          find.bySemanticsLabel('Mở rộng hoặc thu gọn chi tiết tòa nhà'),
        );
        await tester.pumpAndSettle();
        expect(sheet.controller!.size, closeTo(initial, .01));
        await tester.ensureVisible(find.text('Chỉ đường'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Chỉ đường'));
        await tester.pumpAndSettle();
        expect(directions, 1);
        await tester.tap(
          find.bySemanticsLabel('Mở rộng hoặc thu gọn chi tiết tòa nhà'),
        );
        await tester.pumpAndSettle();
        expect(find.byTooltip('Quay lại'), findsNothing);
        expect(
          closed,
          1,
        ); // A downward sheet gesture keeps its existing dismissal behavior.
        expect(tester.takeException(), isNull);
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
            eventSource: Events(),
            reviews: const BuildingReviewCollection(items: [], isMock: false),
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
            eventSource: Events(),
            reviews: const BuildingReviewCollection(items: [], isMock: false),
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
            eventSource: Events(),
            reviews: const BuildingReviewCollection(items: [], isMock: false),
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
