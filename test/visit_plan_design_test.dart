import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/features/visit_plan/data/visit_plan_models.dart';
import 'package:wayflo_mobile/features/visit_plan/presentation/visit_plan_page.dart';
import 'visit_plan_test.dart' as fixtures;

void main() {
  testWidgets(
    'iOS itinerary footer covers the home inset and edit sheets use Flutter glass',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(tester.view.reset);
      await fixtures.open(tester, fixtures.FakeVisits());

      final start = find.ancestor(
        of: find.text('Bắt đầu buổi đi'),
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      );
      final ask = find.ancestor(
        of: find.text('Hỏi trợ lý'),
        matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
      );
      final surface = find.ancestor(
        of: start,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color ==
                  WayFloTokens.bgPrimary,
        ),
      );
      expect(tester.getRect(surface).bottom, 844);
      expect(tester.getRect(ask).bottom, lessThanOrEqualTo(810));
      expect(start.hitTestable(), findsOneWidget);
      expect(ask.hitTestable(), findsOneWidget);

      final duration = find.text('Thời lượng').first;
      await tester.scrollUntilVisible(
        duration,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await Scrollable.ensureVisible(tester.element(duration), alignment: .5);
      await tester.pumpAndSettle();
      await tester.tap(duration);
      await tester.pumpAndSettle();
      expect(find.textContaining('bao lâu?').hitTestable(), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is PointerInterceptor && widget.intercepting,
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final config in [
    (const Size(393, 852), 1.0),
    (const Size(320, 640), 2.0),
    (const Size(740, 360), 1.3),
  ]) {
    testWidgets(
      'itinerary visual restyle fits ${config.$1} scale ${config.$2}',
      (t) async {
        t.view.physicalSize = config.$1;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final source = fixtures.FakeVisits();
        source.current = VisitPlan({
          ...fixtures.fixture(),
          'startKnown': false,
          'canReturnToStart': false,
          'feasibility': 'INFEASIBLE',
          'warnings': [
            {'code': 'OVER_TIME', 'minutes': 58},
          ],
        });
        final capture = GlobalKey();
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light.copyWith(
              textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Geist'),
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(config.$2)),
              child: RepaintBoundary(key: capture, child: child!),
            ),
            home: VisitPlanPage(planId: 'p1', source: source),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(find.text('Chọn điểm bắt đầu'), findsNothing);
        // The first warning is the informational start/return note, which now
        // lives behind the (i) icon in the summary card.
        final infoWarning = source.current.warnings.first;
        for (final warning in source.current.warnings.skip(1)) {
          await t.scrollUntilVisible(
            find.text(warning),
            120,
            scrollable: find.byType(Scrollable).first,
          );
          expect(find.text(warning), findsOneWidget);
        }
        expect(find.text(infoWarning), findsNothing);
        await t.ensureVisible(find.byTooltip('Lưu ý về giờ dự kiến'));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Lưu ý về giờ dự kiến'));
        await t.pumpAndSettle();
        expect(find.text(infoWarning), findsOneWidget);
        await t.ensureVisible(find.byTooltip('Lưu ý về giờ dự kiến'));
        await t.pumpAndSettle();
        await t.tap(find.byTooltip('Lưu ý về giờ dự kiến'));
        await t.pumpAndSettle();
        expect(
          t
              .widget<FilledButton>(
                find
                    .ancestor(
                      of: find.text('Bắt đầu buổi đi'),
                      matching: find.byWidgetPredicate(
                        (widget) => widget is FilledButton,
                      ),
                    )
                    .first,
              )
              .onPressed,
          isNull,
        );
        if (config.$2 == 1) {
          await t.runAsync(() async {
            final context = t.element(find.byType(VisitPlanPage));
            await precacheImage(
              const AssetImage('assets/backgrounds/entry/approved-sky-top.png'),
              context,
            );
            await precacheImage(
              const AssetImage(
                'assets/backgrounds/entry/approved-sky-bottom.png',
              ),
              context,
            );
          });
          await t.pumpAndSettle();
          final boundary =
              capture.currentContext!.findRenderObject()
                  as RenderRepaintBoundary;
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await Directory('dist').create(recursive: true);
            await File(
              'dist/visit-plan-design.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await t.scrollUntilVisible(
          find.text('Mua giày'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(source.previews, 0);
        expect(source.progresses, 0);
      },
    );
  }
  testWidgets(
    'missing start is only informational and does not add a new start gate',
    (t) async {
      final source = fixtures.FakeVisits();
      source.current = VisitPlan({...fixtures.fixture(), 'startKnown': false});
      await fixtures.open(t, source);
      expect(
        t
            .widget<FilledButton>(
              find
                  .ancestor(
                    of: find.text('Bắt đầu buổi đi'),
                    matching: find.byWidgetPredicate(
                      (widget) => widget is FilledButton,
                    ),
                  )
                  .first,
            )
            .onPressed,
        isNotNull,
      );
      expect(find.text('Chọn điểm bắt đầu'), findsNothing);
    },
  );
}
