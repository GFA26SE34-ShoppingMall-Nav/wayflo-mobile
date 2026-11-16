import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';

void main() {
  testWidgets('logo preserves proportions while photo fills its frame', (
    tester,
  ) async {
    for (final isLogo in [true, false]) {
      await tester.pumpWidget(
        MaterialApp(
          home: SizedBox(
            width: 72,
            height: 72,
            child: WayFloNetworkImage(
              'https://example.com/logo.png',
              isLogo: isLogo,
              fit: BoxFit.cover,
            ),
          ),
        ),
      );
      expect(
        tester.widget<Image>(find.byType(Image)).fit,
        isLogo ? BoxFit.contain : BoxFit.cover,
      );
    }
  });
}
