import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/reveal_lazy_list_item.dart';
import 'package:wayflo_mobile/core/widgets/sheet_content_layout.dart';

void main() {
  testWidgets(
    'drag retains content but mode, data and width changes update it',
    (tester) async {
      final height = ValueNotifier(300.0);
      addTearDown(height.dispose);
      var builds = 0;
      Widget screen(String label, double width) => MaterialApp(
        home: Center(
          child: ValueListenableBuilder<double>(
            valueListenable: height,
            child: SheetContentLayout(
              mode: (box) => box.maxHeight >= 500,
              builder: (context, box) {
                builds++;
                return ColoredBox(
                  color: Colors.white,
                  child: Text('$label ${box.maxHeight >= 500}'),
                );
              },
            ),
            builder: (context, value, child) =>
                SizedBox(width: width, height: value, child: child),
          ),
        ),
      );
      await tester.pumpWidget(screen('initial', 300));
      final initialBuilds = builds;
      for (var frame = 0; frame < 24; frame++) {
        height.value += 4;
        await tester.pump();
      }
      expect(builds, initialBuilds);
      height.value = 550;
      await tester.pump();
      expect(find.text('initial true'), findsOneWidget);
      expect(builds, initialBuilds + 1);
      await tester.pumpWidget(screen('updated', 300));
      expect(find.text('updated true'), findsOneWidget);
      final beforeWidth = builds;
      await tester.pumpWidget(screen('updated', 350));
      expect(builds, greaterThan(beforeWidth));
    },
  );

  testWidgets('lazy rows reveal a distant selection in both directions', (
    tester,
  ) async {
    final controller = ScrollController();
    final keys = List.generate(100, (_) => GlobalKey());
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView.builder(
            controller: controller,
            itemCount: keys.length,
            itemBuilder: (context, index) => SizedBox(
              key: keys[index],
              height: 90 + index % 4 * 20,
              child: Text('Row $index'),
            ),
          ),
        ),
      ),
    );
    expect(
      keys.where((key) => key.currentContext != null).length,
      lessThan(20),
    );
    Future<void> reveal(int index) async {
      var done = false;
      final operation = revealLazyListItem(
        controller: controller,
        keys: keys,
        index: index,
        isCurrent: () => true,
        duration: Duration.zero,
      ).then((_) => done = true);
      for (var frame = 0; frame < 200 && !done; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(done, isTrue);
      await operation;
      await tester.pump();
      expect(find.text('Row $index').hitTestable(), findsOneWidget);
      expect(
        keys.where((key) => key.currentContext != null).length,
        lessThan(20),
      );
    }

    await reveal(90);
    await reveal(2);
  });
}
