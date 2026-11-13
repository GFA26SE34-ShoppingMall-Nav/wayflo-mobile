import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';

void main() {
  testWidgets(
    '3D scope removes backdrop layer while controls and other glass work',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Row(
              children: [
                LiquidGlassPerformanceScope(
                  allowBackdropBlur: false,
                  child: LiquidGlassSurface(
                    borderRadius: BorderRadius.circular(24),
                    child: TextButton(
                      onPressed: () => taps++,
                      child: const Text('3D control'),
                    ),
                  ),
                ),
                LiquidGlassSurface(
                  borderRadius: BorderRadius.circular(24),
                  child: const Text('Default glass'),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.layers.whereType<BackdropFilterLayer>(), hasLength(1));
      await tester.tap(find.text('3D control'));
      expect(taps, 1);
      expect(find.text('Default glass'), findsOneWidget);
    },
  );
}
