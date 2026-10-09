import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';

void main() {
  testWidgets('Directions shows inline loading and blocks repeated taps', (tester) async {
    SharedPreferences.setMockInitialValues({});
    var taps = 0;
    Widget page(bool busy) => MaterialApp(home: Scaffold(body: BuildingDetailsSheet(
      building: const BuildingModel(id: '1', name: 'Test', address: '', latitude: 10, longitude: 106),
      onClose: () {},
      onStartDirections: () => taps++,
      isRouting: busy,
    )));
    await tester.pumpWidget(page(false));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chỉ đường'));
    expect(taps, 1);
    await tester.pumpWidget(page(true));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    await tester.tap(find.byTooltip('Chỉ đường'));
    expect(taps, 1);
    await tester.pumpWidget(page(false));
    await tester.pumpAndSettle();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tester.tap(find.byTooltip('Chỉ đường'));
    expect(taps, 2);
    expect(tester.takeException(), isNull);
  });
}
