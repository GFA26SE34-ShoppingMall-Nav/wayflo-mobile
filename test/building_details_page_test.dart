import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'support/fake_favorites_source.dart';
import 'support/fake_recommendation_source.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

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
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.text('Chưa cập nhật hotline'), findsNothing);
        expect(find.text('Chưa cập nhật website'), findsNothing);
        expect(find.text('Liên hệ'), findsNothing);
        for (final button in t.widgetList<OutlinedButton>(
          find.byType(OutlinedButton),
        )) {
          expect(
            button.style!.shape!.resolve({}),
            const RoundedRectangleBorder(borderRadius: WfDashRadius.all),
          );
          expect(button.style!.side!.resolve({}), BorderSide.none);
        }
        await t.tap(find.text('Lưu địa điểm'));
        await t.pumpAndSettle();
        expect((await favorites.ids()).buildingIds, contains('b2'));
        await t.drag(find.byType(ListView).first, const Offset(0, -500));
        await t.pumpAndSettle();
        expect(find.text('Xem bản đồ 3D').hitTestable(), findsOneWidget);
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
    expect(find.text('Chi tiết tòa nhà'), findsOneWidget);
    expect(find.text('Test Mall'), findsOneWidget);
    expect(find.text('Xem bản đồ 3D'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);
    expect(find.byType(DraggableScrollableSheet), findsNothing);
    expect(find.byType(AppBottomNavigation), findsNothing);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(find.text('user zoom'), findsOneWidget);
    expect(mapBuilds, buildsBeforeOpen);
    expect(t.takeException(), isNull);
  });
}
