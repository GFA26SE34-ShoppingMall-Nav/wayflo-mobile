import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_favorite_icon.dart';

void main() {
  for (final reduceMotion in [false, true]) {
    testWidgets('saving respects reduced motion ($reduceMotion)', (
      tester,
    ) async {
      Future<void> show(bool? saved) => tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: WayFloFavoriteIcon(saved: saved),
          ),
        ),
      );

      final transition = find.descendant(
        of: find.byType(WayFloFavoriteIcon),
        matching: find.byType(ScaleTransition),
      );
      await show(null);
      await show(true);
      if (!reduceMotion) {
        expect(tester.widget<ScaleTransition>(transition).scale.value, 1);
      }
      await show(false);
      await show(true);
      await tester.pump(const Duration(milliseconds: 80));
      expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
      if (reduceMotion) {
        expect(transition, findsNothing);
      } else {
        expect(
          tester.widget<ScaleTransition>(transition).scale.value,
          greaterThan(1),
        );
        await tester.pumpAndSettle();
        expect(tester.widget<ScaleTransition>(transition).scale.value, 1);
      }
    });
  }
}
