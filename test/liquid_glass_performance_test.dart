import 'package:wayflo_mobile/features/building/presentation/widgets/indoor_map_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';

void main() {
  testWidgets(
    'map navigation avoids backdrop sampling and remains interactive',
    (tester) async {
      var selected = 0;
      Widget screen(bool blur) => MaterialApp(
        home: Scaffold(
          bottomNavigationBar: LiquidGlassPerformanceScope(
            allowBackdropBlur: blur,
            child: AppBottomNavigation(
              visitorStyle: true,
              mapStyle: true,
              items: const [
                AppNavItem(Icons.map_outlined, 'Bản đồ'),
                AppNavItem(Icons.person_outline, 'Tôi'),
              ],
              selectedIndex: selected,
              onSelected: (value) => selected = value,
            ),
          ),
        ),
      );
      await tester.pumpWidget(screen(false));
      expect(tester.layers.whereType<BackdropFilterLayer>(), isEmpty);
      await tester.tap(find.text('Tôi'));
      expect(selected, 1);
      await tester.pumpWidget(screen(true));
      expect(tester.layers.whereType<BackdropFilterLayer>(), hasLength(1));
    },
  );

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
                      child: const IndoorGlass(child: Text('3D control')),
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
