import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';

const building = BuildingModel(
  id: 'test-building',
  name: 'Vincom Mega Mall Thảo Điền',
  address: '161 Xa lộ Hà Nội, Thảo Điền, TP. Hồ Chí Minh',
  latitude: 10.8,
  longitude: 106.7,
);

void main() {
  for (final size in [const Size(320, 740), const Size(740, 360)]) {
    testWidgets('3D shell fits $size without inventing floors', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(home: Building3DPage(building: building)),
      );
      expect(find.text(building.name), findsOneWidget);
      expect(find.text('Không gian 3D chưa được kết nối'), findsOneWidget);
      expect(find.text('L1'), findsNothing);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      expect(tester.takeException(), isNull);
      await tester.tap(find.byTooltip('Hướng dẫn xem 3D'));
      await tester.pumpAndSettle();
      expect(find.text('Khám phá không gian 3D'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('3D button opens selected building and Back returns to sheet', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BuildingDetailsSheet(building: building, onClose: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem bản đồ 3D'));
    await tester.pumpAndSettle();
    expect(find.byType(Building3DPage), findsOneWidget);
    expect(
      tester.widget<Building3DPage>(find.byType(Building3DPage)).building.id,
      building.id,
    );
    await tester.tap(find.byTooltip('Quay lại bản đồ'));
    await tester.pumpAndSettle();
    expect(find.byType(Building3DPage), findsNothing);
    expect(find.byType(BuildingDetailsSheet), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
