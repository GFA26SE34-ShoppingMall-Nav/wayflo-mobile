import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'search_redesign_ui_test.dart' show page;
import 'support/fake_search_source.dart';

void main() {
  testWidgets(
    'all previews two results and view all isolates the chosen type',
    (t) async {
      final source = FakeSearchSource(
        respond: (call) async => searchResult(
          call.query,
          buildings: List.generate(4, (i) => buildingItem('b$i', 'Mall $i')),
          pois: List.generate(4, (i) => poiItem('p$i', 'Shop $i')),
        ),
      );
      await t.pumpWidget(page(source: source));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'mall');
      await t.pump(const Duration(milliseconds: 400));
      await t.pumpAndSettle();
      expect(find.text('Mall 0'), findsOneWidget);
      expect(find.text('Mall 2'), findsNothing);
      await t.ensureVisible(find.text('Xem tất cả tòa nhà'));
      await t.pumpAndSettle();
      await t.tap(find.text('Xem tất cả tòa nhà'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Mall 3'),
        150,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('place-search-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('Mall 3'), findsOneWidget);
      expect(find.text('Shop 0'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}
