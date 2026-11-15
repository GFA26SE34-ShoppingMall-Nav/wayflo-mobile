import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/home/presentation/widgets/home_map_attribution.dart';

void main() {
  testWidgets(
    'Text credit replaces info glyph and still opens provider attribution',
    (t) async {
      var opened = false;
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(body: HomeMapAttribution(onOpen: () => opened = true)),
        ),
      );
      expect(find.text('© Goong Maps'), findsOneWidget);
      expect(find.byType(Icon), findsNothing);
      await t.tap(find.text('© Goong Maps'));
      expect(opened, isTrue);
      expect(t.takeException(), isNull);
    },
  );
}
