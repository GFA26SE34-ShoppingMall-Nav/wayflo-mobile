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
