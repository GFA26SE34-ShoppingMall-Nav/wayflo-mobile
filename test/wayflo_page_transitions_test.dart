import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      'route canvas covers old content during push and pop $platform',
      (tester) async {
        final navigator = GlobalKey<NavigatorState>();
        final boundary = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            navigatorKey: navigator,
            theme: AppTheme.light.copyWith(platform: platform),
            builder: (_, child) => RepaintBoundary(
              key: boundary,
              child: ContinuousPageBackground(child: child!),
            ),
            home: const Scaffold(backgroundColor: Color(0xFFFF0000)),
          ),
        );
        await tester.pumpAndSettle();

        Future<void> expectCovered() async {
          final render =
              boundary.currentContext!.findRenderObject()
                  as RenderRepaintBoundary;
          final image = (await tester.runAsync(() => render.toImage()))!;
          final data = (await tester.runAsync(
            () => image.toByteData(format: ui.ImageByteFormat.rawRgba),
          ))!;
          // The right side is inside the incoming route, away from its content.
          final offset = (400 * image.width + image.width - 30) * 4;
          final rgb = [
            data.getUint8(offset),
            data.getUint8(offset + 1),
            data.getUint8(offset + 2),
          ];
          expect(
            rgb,
            isNot([255, 0, 0]),
            reason: 'Old red page leaked through',
          );
          image.dispose();
        }

        navigator.currentState!.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(
              backgroundColor: Colors.transparent,
              body: Center(child: Text('New route')),
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 150));
        await expectCovered();
        await tester.pumpAndSettle();
        await expectCovered();
        navigator.currentState!.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 80));
        await expectCovered();
        await tester.pumpAndSettle();
        expect(find.text('New route'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
