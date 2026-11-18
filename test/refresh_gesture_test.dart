import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';

void main() {
  for (final physics in [
    const ClampingScrollPhysics(),
    const BouncingScrollPhysics(),
  ]) {
    testWidgets('only a new downward pull at header refreshes: $physics', (
      tester,
    ) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      var requests = 0;
      final pending = Completer<void>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: WayFloRefreshIndicator(
              onRefresh: () {
                requests++;
                return pending.future;
              },
              child: ListView.builder(
                controller: controller,
                physics: AlwaysScrollableScrollPhysics(parent: physics),
                itemExtent: 80,
                itemCount: 40,
                itemBuilder: (_, i) => Text('Row $i'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final list = find.byType(ListView);
      await tester.drag(list, const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(requests, 0);
      expect(find.bySemanticsLabel('Đang làm mới'), findsNothing);
      await tester.drag(list, const Offset(0, 180));
      await tester.pumpAndSettle();
      expect(requests, 0);
      controller.jumpTo(150);
      await tester.pump();
      // Reaching the header in a drag that began mid-list must not refresh.
      await tester.drag(list, const Offset(0, 550));
      await tester.pumpAndSettle();
      expect(requests, 0);
      controller.jumpTo(0);
      await tester.pump();
      final gesture = await tester.startGesture(tester.getCenter(list));
      await gesture.moveBy(const Offset(0, 20));
      await tester.pump();
      expect(find.bySemanticsLabel('Đang làm mới'), findsNothing);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(requests, 0);
      await tester.drag(list, const Offset(0, 400));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();
      expect(requests, 1);
      expect(find.bySemanticsLabel('Đang làm mới'), findsOneWidget);
      pending.complete();
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Đang làm mới'), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets(
    'collapsed panel blocks refresh; fully expanded panel allows it',
    (tester) async {
      var expanded = false;
      var requests = 0;
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                update = setState;
                return WayFloRefreshScope(
                  enabled: expanded,
                  child: WayFloRefreshIndicator(
                    onRefresh: () async {
                      requests++;
                    },
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [Text('Header')],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(requests, 0);
      update(() => expanded = true);
      await tester.pump();
      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(requests, 1);
    },
  );
}
