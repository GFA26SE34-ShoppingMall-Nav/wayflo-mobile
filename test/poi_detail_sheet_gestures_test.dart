import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/navigation/presentation/widgets/poi_detail_sheet.dart';

Future<void> pumpSheet(
  WidgetTester tester, {
  required VoidCallback onClose,
  VoidCallback? onDirections,
}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: PoiDetailSheet(
                name: 'Puma',
                floorTitle: 'Ground Floor',
                now: DateTime(2026, 10, 13),
                onClose: onClose,
                onDirections: onDirections ?? () {},
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  const scrollKey = ValueKey('poi-details-scroll');
  testWidgets('POI sheet has no X; upward swipe expands details', (
    tester,
  ) async {
    var closes = 0;
    await pumpSheet(tester, onClose: () => closes++);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
    final scroll = find.byKey(scrollKey);
    final sheet = find.byType(DraggableScrollableSheet);
    expect(tester.getSize(sheet).height, 800);
    expect(tester.getTopLeft(scroll).dy, closeTo(400, 1));
    await tester.timedDragFrom(
      tester.getTopLeft(scroll) + const Offset(160, 20),
      const Offset(0, -280),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(scroll).dy, closeTo(0, 1));
    expect(closes, 0);
  });

  testWidgets('downward swipe from resting height dismisses exactly once', (
    tester,
  ) async {
    var closes = 0;
    await pumpSheet(tester, onClose: () => closes++);
    final scroll = find.byKey(scrollKey);
    await tester.timedDragFrom(
      tester.getTopLeft(scroll) + const Offset(160, 20),
      const Offset(0, 300),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(closes, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('downward swipe from full sheet returns to half height', (
    tester,
  ) async {
    var closes = 0;
    await pumpSheet(tester, onClose: () => closes++);
    final scroll = find.byKey(scrollKey);
    await tester.timedDragFrom(
      tester.getTopLeft(scroll) + const Offset(160, 20),
      const Offset(0, -280),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    await tester.timedDragFrom(
      tester.getTopLeft(scroll) + const Offset(160, 20),
      const Offset(0, 350),
      const Duration(seconds: 1),
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(scroll).dy, closeTo(400, 1));
    expect(closes, 0);
  });

  testWidgets('directions button still works without dismissing POI', (
    tester,
  ) async {
    var routes = 0;
    var closes = 0;
    await pumpSheet(
      tester,
      onClose: () => closes++,
      onDirections: () => routes++,
    );
    await tester.tap(find.text('Chỉ đường'));
    await tester.pump();
    expect(routes, 1);
    expect(closes, 0);
  });
}
