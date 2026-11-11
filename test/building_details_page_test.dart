import 'building_events_section_test.dart' show Events;
import 'package:wayflo_mobile/core/widgets/approved_entry_background.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/core/widgets/dash_profile.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'support/fake_favorites_source.dart';
import 'support/fake_recommendation_source.dart';

void main() {
  testWidgets('review prompt uses the signed-in account avatar', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BuildingDetailsPage(
          building: const BuildingModel(
            id: 'avatar-building',
            name: 'Mall',
            address: 'Address',
            latitude: 10,
            longitude: 106,
          ),
          favorites: FakeFavoritesSource(),
          recommendationSource: FakeRecommendationSource(),
          eventSource: Events(),
          reviews: const BuildingReviewCollection(items: [], isMock: false),
          profileLoader: () async => const Success(
            UserAccount(
              id: 'visitor',
              email: 'visitor@example.com',
              fullName: 'Nguyễn Văn An',
              avatarUrl: 'https://example.com/current-avatar.png',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ApprovedEntryBackground), findsOneWidget);
    final avatar = tester.widget<DashProfileAvatar>(
      find.byType(DashProfileAvatar),
    );
    expect(avatar.url, 'https://example.com/current-avatar.png');
    expect(avatar.initials, 'NV');
  });
  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'reference detail page has one address, expandable intro and sticky actions text=$scale',
      (t) async {
        t.view.physicalSize = const Size(393, 820);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        var directions = 0;
        const address =
            'Vincom Mega Mall Grand Park, Nguyễn Xiển, Long Thạnh Mỹ, TP. Thủ Đức, TP. Hồ Chí Minh';
        await t.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: RepaintBoundary(
              key: const ValueKey('standalone-detail-preview'),
              child: BuildingDetailsPage(
                building: const BuildingModel(
                  id: 'demo',
                  name: 'Wayflo Demo Mall',
                  address: address,
                  latitude: 10,
                  longitude: 106,
                  openingTime: '09:00:00',
                  closingTime: '22:00:00',
                  description:
                      'Trung tâm thương mại 4 tầng với sảnh thông tầng, thang máy, thang bộ và thang cuốn. Có hơn 70 cửa hàng, quán ăn, quán cà phê và rạp chiếu phim.',
                ),
                distanceMeters: 131800,
                favorites: FakeFavoritesSource(),
                recommendationSource: FakeRecommendationSource(),
                eventSource: Events(),
                reviews: const BuildingReviewCollection(
                  items: [],
                  isMock: false,
                ),
                onStartDirections: () => directions++,
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text(address), findsOneWidget);
        expect(find.byType(DraggableScrollableSheet), findsNothing);
        if (scale == 1) {
          final backCenter = t.getCenter(find.byTooltip('Quay lại'));
          final saveCenter = t.getCenter(find.byTooltip('Lưu tòa nhà'));
          expect(backCenter.dy, closeTo(saveCenter.dy, .1));
          expect(find.text('Xem 3D').hitTestable(), findsOneWidget);
          expect(find.text('Chỉ đường').hitTestable(), findsOneWidget);
          final directionsRect = t.getRect(
            find.byKey(const ValueKey('building-action-directions')),
          );
          final view3dRect = t.getRect(
            find.byKey(const ValueKey('building-action-3d')),
          );
          expect(directionsRect.width, closeTo(view3dRect.width, .1));
          expect(directionsRect.height, closeTo(view3dRect.height, .1));
          final viewButton = find.descendant(
            of: find.byKey(const ValueKey('building-action-3d')),
            matching: find.byType(FilledButton),
          );
          final button = t.widget<FilledButton>(viewButton);
          final buttonTheme = Theme.of(
            t.element(viewButton),
          ).filledButtonTheme.style;
          // No inherited primary painter may cover the secondary fill/content.
          expect(buttonTheme?.backgroundBuilder, isNull);
          expect(
            button.style!.backgroundColor!.resolve({}),
            WayFloTokens.selectedFill,
          );
          expect(
            button.style!.foregroundColor!.resolve({}),
            WayFloTokens.brandBlue,
          );
          await t.tap(find.text('Chỉ đường'));
          await t.pumpAndSettle();
          expect(directions, 1);
        }
        if (const bool.fromEnvironment('BUILDING_DETAILS_PREVIEW') &&
            scale == 1) {
          final context = t.element(find.byType(BuildingDetailsPage));
          final images = t.widgetList<Image>(find.byType(Image)).toList();
          await t.runAsync(() async {
            for (final image in images) {
              await precacheImage(image.image, context);
            }
          });
          await t.pumpAndSettle();
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('standalone-detail-preview')),
          );
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('build/building-details-preview/details.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await t.scrollUntilVisible(
          find.text('Xem thêm'),
          100,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('building-details-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await t.pumpAndSettle();
        await Scrollable.ensureVisible(
          t.element(find.text('Xem thêm')),
          alignment: .3,
        );
        await t.pumpAndSettle();
        await t.tap(find.text('Xem thêm'));
        await t.pumpAndSettle();
        expect(find.text('Thu gọn'), findsOneWidget);
        if (scale == 1) {
          expect(find.text('Chỉ đường').hitTestable(), findsOneWidget);
        }
        expect(t.takeException(), isNull);
        if (const bool.fromEnvironment('BUILDING_DETAILS_PREVIEW') &&
            scale == 1) {
          await t.scrollUntilVisible(
            find.byKey(const ValueKey('building-reviews-section')),
            140,
            scrollable: find
                .descendant(
                  of: find.byKey(const ValueKey('building-details-scroll')),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await Scrollable.ensureVisible(
            t.element(find.byKey(const ValueKey('building-reviews-section'))),
            alignment: .15,
          );
          await t.pumpAndSettle();
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('standalone-detail-preview')),
          );
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('build/building-details-preview/reviews.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      },
    );
  }

  testWidgets('photo strip swipes every building image and opens viewer', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 820);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        home: BuildingDetailsPage(
          building: const BuildingModel(
            id: 'gallery',
            name: 'Gallery Mall',
            address: 'Address',
            latitude: 10,
            longitude: 106,
            images: [
              'assets/images/onboarding_2.jpg',
              'assets/images/onboarding_3.jpg',
            ],
          ),
          favorites: FakeFavoritesSource(),
          recommendationSource: FakeRecommendationSource(),
          eventSource: Events(),
          reviews: const BuildingReviewCollection(items: [], isMock: false),
        ),
      ),
    );
    await t.pumpAndSettle();
    final carousel = find.byKey(const ValueKey('building-photo-carousel'));
    await t.scrollUntilVisible(
      carousel,
      140,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey('building-details-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(carousel, findsOneWidget);
    expect(find.bySemanticsLabel('Xem ảnh tòa nhà 1'), findsOneWidget);
    await t.drag(carousel, const Offset(-320, 0));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Xem ảnh tòa nhà 2'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Xem ảnh tòa nhà 2'));
    await t.pumpAndSettle();
    expect(find.text('Gallery Mall'), findsOneWidget);
    expect(find.byTooltip('Đóng ảnh'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final width in [320.0, 390.0]) {
    testWidgets(
      'clean detail layout at $width keeps CTA visible and hides missing contact',
      (t) async {
        t.view.physicalSize = Size(width, 740);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final favorites = FakeFavoritesSource();
        await t.pumpWidget(
          MaterialApp(
            home: BuildingDetailsPage(
              building: const BuildingModel(
                id: 'b2',
                name: 'Mall',
                address: 'Address',
                latitude: 10,
                longitude: 106,
                description: 'About the building',
              ),
              favorites: favorites,
              recommendationSource: FakeRecommendationSource(),
              eventSource: Events(),
              reviews: const BuildingReviewCollection(items: [], isMock: false),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('Chưa cập nhật hotline'), findsNothing);
        expect(find.text('Chưa cập nhật website'), findsNothing);
        expect(find.text('Liên hệ'), findsNothing);
        expect(find.byType(DraggableScrollableSheet), findsNothing);
        expect(find.text('Address'), findsOneWidget);
        await t.scrollUntilVisible(
          find.text('Cửa hàng & tiện ích'),
          120,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('building-details-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(find.text('Cửa hàng & tiện ích'), findsOneWidget);
        await Scrollable.ensureVisible(
          t.element(find.text('Xem 3D')),
          alignment: .35,
        );
        await t.pumpAndSettle();
        expect(find.text('Xem 3D').hitTestable(), findsOneWidget);
        expect(t.takeException(), isNull);
      },
    );
  }

  testWidgets('details route opens fully and back preserves map route state', (
    t,
  ) async {
    const building = BuildingModel(
      id: 'b1',
      name: 'Test Mall',
      address: 'Address',
      latitude: 10,
      longitude: 106,
    );
    final favorites = FakeFavoritesSource();
    var mapBuilds = 0;
    late StateSetter updateMap;
    var cameraPosition = 'original zoom';
    await t.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) {
            updateMap = setState;
            mapBuilds++;
            return Scaffold(
              body: Column(
                children: [
                  Text(cameraPosition),
                  TextButton(
                    onPressed: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => BuildingDetailsPage(
                          building: building,
                          favorites: favorites,
                          recommendationSource: FakeRecommendationSource(),
                          eventSource: Events(),
                          reviews: const BuildingReviewCollection(
                            items: [],
                            isMock: false,
                          ),
                        ),
                      ),
                    ),
                    child: const Text('Open marker'),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
    updateMap(() => cameraPosition = 'user zoom');
    await t.pump();
    final buildsBeforeOpen = mapBuilds;
    await t.tap(find.text('Open marker'));
    await t.pumpAndSettle();
    expect(find.text('Chi tiết tòa nhà'), findsNothing);
    expect(find.text('Test Mall'), findsOneWidget);
    expect(find.text('Xem 3D'), findsOneWidget);
    expect(find.byTooltip('Quay lại'), findsOneWidget);
    expect(find.byType(DraggableScrollableSheet), findsNothing);
    expect(find.byType(AppBottomNavigation), findsNothing);
    final backTop = t.getTopLeft(find.byTooltip('Quay lại')).dy;
    await t.drag(
      find.byKey(const ValueKey('building-details-scroll')),
      const Offset(0, -280),
    );
    await t.pumpAndSettle();
    expect(t.getTopLeft(find.byTooltip('Quay lại')).dy, lessThan(backTop));
    await t.drag(
      find.byKey(const ValueKey('building-details-scroll')),
      const Offset(0, 280),
    );
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Quay lại'));
    await t.pumpAndSettle();
    expect(find.text('user zoom'), findsOneWidget);
    expect(mapBuilds, buildsBeforeOpen);
    expect(t.takeException(), isNull);
  });
}
