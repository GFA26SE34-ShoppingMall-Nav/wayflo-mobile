import 'building_events_section_test.dart' show Events;
import 'package:wayflo_mobile/core/widgets/approved_entry_background.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'support/fake_recommendation_source.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'support/fake_map_source.dart';

const building = BuildingModel(
  id: 'test',
  name: 'Tòa nhà',
  address: 'Địa chỉ',
  latitude: 10,
  longitude: 106,
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Selected marker sheet fits a narrow phone and closes', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    var visible = true;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: Stack(
              children: [
                const Positioned.fill(child: ColoredBox(color: Colors.blue)),
                if (visible)
                  Positioned.fill(
                    child: BuildingDetailsSheet(
                      eventSource: Events(),
                      building: const BuildingModel(
                        id: 'long-name',
                        name: 'Trung tâm thương mại WayFlo Demo Mall',
                        address:
                            'Đường Nguyễn Văn Linh, Quận 7, Thành phố Hồ Chí Minh',
                        latitude: 10,
                        longitude: 106,
                      ),
                      onClose: () => setState(() => visible = false),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('building-preview-image')),
      findsOneWidget,
    );
    expect(tester.getBottomRight(find.text('Chỉ đường')).dy, lessThan(700));
    expect(find.byTooltip('Đóng chi tiết tòa nhà'), findsNothing);
    await tester.dragFrom(
      tester.getTopLeft(find.byKey(const ValueKey('building-details-scroll'))) +
          const Offset(100, 65),
      const Offset(0, 1000),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BuildingDetailsSheet), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Swipe up fills the screen; swipe down closes', (tester) async {
    var visible = true;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: visible
                ? BuildingDetailsSheet(
                    eventSource: Events(),
                    reviews: const BuildingReviewCollection(
                      items: [],
                      isMock: false,
                    ),
                    recommendationSource: FakeRecommendationSource(),
                    building: building,
                    onClose: () => setState(() => visible = false),
                  )
                : const Text('Map remains'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ApprovedEntryBackground), findsNothing);
    final handle = find.bySemanticsLabel(
      'Mở rộng hoặc thu gọn chi tiết tòa nhà',
    );
    await tester.drag(handle, const Offset(0, -700));
    await tester.pumpAndSettle();
    expect(find.byType(ApprovedEntryBackground), findsOneWidget);
    expect(
      tester
          .getTopLeft(find.byKey(const ValueKey('building-map-sheet-surface')))
          .dy,
      0,
    );
    await tester.drag(
      find.byKey(const ValueKey('building-details-scroll')),
      const Offset(0, 180),
    );
    await tester.pumpAndSettle();
    expect(find.byType(BuildingDetailsSheet), findsNothing);
    expect(find.text('Map remains'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final expanded in [false, true]) {
    testWidgets('Map sheet dismisses down, expanded=$expanded', (tester) async {
      var visible = true;
      var closes = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) => Scaffold(
              body: visible
                  ? BuildingDetailsSheet(
                      eventSource: Events(),
                      reviews: const BuildingReviewCollection(
                        items: [],
                        isMock: false,
                      ),
                      recommendationSource: FakeRecommendationSource(),
                      building: building,
                      onClose: () {
                        closes++;
                        setState(() => visible = false);
                      },
                    )
                  : const Text('Map remains'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(closes, 0);
      if (expanded) {
        await tester.drag(
          find.byKey(const ValueKey('building-details-scroll')),
          const Offset(0, -450),
        );
        await tester.pumpAndSettle();
        expect(closes, 0);
      }
      await tester.dragFrom(
        tester.getTopLeft(
              find.byKey(const ValueKey('building-details-scroll')),
            ) +
            const Offset(100, 65),
        const Offset(0, 1000),
      );
      await tester.pumpAndSettle();
      expect(closes, 1);
      expect(find.text('Map remains'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Explore panel hides without popping 3D and can reopen', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Building3DPage(
          building: building,
          dataSource: FakeMapSource(),
          mapBuilder: (context, controller, onTap) => const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Địa điểm trong tòa nhà'));
    await tester.drag(
      find.text('Địa điểm trong tòa nhà'),
      const Offset(0, 250),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('building-3d-explore-sheet')),
      findsNothing,
    );
    expect(find.byType(Building3DPage), findsOneWidget);
    await tester.ensureVisible(find.text('Khám phá tòa nhà'));
    await tester.tap(find.text('Khám phá tòa nhà'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('building-3d-explore-sheet')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Explore panel expands up and collapses down before hiding', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Building3DPage(
          building: building,
          dataSource: FakeMapSource(),
          mapBuilder: (context, controller, onTap) => const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final panel = find.byKey(const ValueKey('building-3d-explore-sheet'));
    final collapsed = tester.getSize(panel).height;
    await tester.drag(
      find.text('Địa điểm trong tòa nhà'),
      const Offset(0, -220),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(panel).height, greaterThan(collapsed));
    await tester.drag(
      find.text('Địa điểm trong tòa nhà'),
      const Offset(0, 220),
    );
    await tester.pumpAndSettle();
    expect(panel, findsOneWidget);
    expect(tester.getSize(panel).height, closeTo(collapsed, 1));
    expect(tester.takeException(), isNull);
  });
}
