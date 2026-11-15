import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/map_building_preview.dart';
import 'building_events_section_test.dart' show Events;
import 'support/fake_favorites_source.dart';
import 'support/fake_recommendation_source.dart';

void main() {
  testWidgets(
    'dragging within expanded mode does not rebuild building content every frame',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const building = BuildingModel(
        id: 'perf-building',
        name: 'WayFlo Mall',
        address: 'Địa chỉ tòa nhà',
        latitude: 10,
        longitude: 106,
        description: 'Thông tin tòa nhà',
      );
      final recommendations = FakeRecommendationSource();
      final events = Events();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BuildingDetailsSheet(
              building: building,
              onClose: () {},
              buildingLoader: (_) async => building,
              favorites: FakeFavoritesSource(),
              recommendationSource: recommendations,
              eventSource: events,
              reviews: const BuildingReviewCollection(items: [], isMock: false),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final controller = tester
          .widget<DraggableScrollableSheet>(
            find.byType(DraggableScrollableSheet),
          )
          .controller!;
      controller.jumpTo(.55);
      await tester.pumpAndSettle();
      final background = find.byKey(
        const ValueKey('building-sheet-background'),
      );
      final backgroundSize = tester.getSize(background);
      final previousCallback = debugOnRebuildDirtyWidget;
      var contentBuilds = 0;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        previousCallback?.call(element, builtOnce);
        if (element.widget is MapBuildingPreview) contentBuilds++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = previousCallback);
      for (var frame = 0; frame < 24; frame++) {
        controller.jumpTo(.56 + frame * .01);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(controller.size, closeTo(.79, .001));
      expect(tester.getSize(background), backgroundSize);
      debugPrint(
        'Sheet content rebuilds during 24 drag updates: $contentBuilds',
      );
      expect(
        contentBuilds,
        lessThanOrEqualTo(1),
        reason: 'Content rebuilt $contentBuilds times for 24 extent updates',
      );
      controller.jumpTo(1);
      await tester.pump();
      final scroll = tester
          .widget<CustomScrollView>(
            find.byKey(const ValueKey('building-details-scroll')),
          )
          .controller!;
      for (var pass = 0; pass < 4; pass++) {
        scroll.jumpTo(scroll.position.maxScrollExtent);
        for (var frame = 0; frame < 30; frame++) {
          await tester.pump(const Duration(milliseconds: 16));
        }
        scroll.jumpTo(0);
        await tester.pump();
      }
      expect(
        events.calls,
        1,
        reason: 'Review scrolling must not recreate and reload the events feed',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
