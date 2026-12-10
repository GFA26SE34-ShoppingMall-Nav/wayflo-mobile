import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/app_logout_button.dart';
import 'package:wayflo_mobile/core/widgets/dash_auth.dart';
import 'package:wayflo_mobile/core/widgets/dash_profile.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_overlays.dart';

void main() {
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'approved dialog orders secondary before primary and adapts scale $scale',
      (t) async {
        t.view.physicalSize = const Size(393, 750);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        var primary = 0;
        var secondary = 0;
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light.copyWith(
              textTheme: AppTheme.light.textTheme.apply(fontFamily: 'Geist'),
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: WayFloGlassDialog(
                title: const Text('Report sent'),
                content: const Text('Your report has been received.'),
                actions: [
                  FilledButton(
                    onPressed: () => primary++,
                    child: const Text('View report'),
                  ),
                  TextButton(
                    onPressed: () => secondary++,
                    child: const Text('Back'),
                  ),
                ],
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final filled = find.widgetWithText(FilledButton, 'View report');
        final outlined = find.widgetWithText(OutlinedButton, 'Back');
        final dialog = t.widget<Dialog>(find.byType(Dialog));
        expect(dialog.backgroundColor, WayFloTokens.bgPrimary);
        if (scale == 1) {
          expect(t.getTopLeft(outlined).dy, t.getTopLeft(filled).dy);
          expect(t.getTopLeft(outlined).dx, lessThan(t.getTopLeft(filled).dx));
        } else {
          expect(
            t.getBottomLeft(outlined).dy,
            lessThan(t.getTopLeft(filled).dy),
          );
        }
        await t.tap(outlined);
        await t.tap(filled);
        expect(secondary, 1);
        expect(primary, 1);
        expect(t.takeException(), isNull);
      },
    );
  }

  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final large in [false, true]) {
    testWidgets(
      'both logout paths share glass and cancel/confirm results large=$large',
      (t) async {
        t.view.physicalSize = large
            ? const Size(320, 640)
            : const Size(393, 852);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final key = GlobalKey();
        bool? result;
        for (final legacy in [false, true]) {
          await t.pumpWidget(
            MaterialApp(
              theme: ThemeData(fontFamily: 'Geist'),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
                child: RepaintBoundary(key: key, child: child!),
              ),
              home: Builder(
                builder: (context) => ContinuousPageBackground(
                  force: true,
                  child: Scaffold(
                    backgroundColor: WayFloTokens.transparent,
                    body: Center(
                      child: TextButton(
                        onPressed: () async {
                          result = legacy
                              ? await confirmDashLogout(context)
                              : await showAppLogoutConfirmation(context);
                        },
                        child: const Text('Mở đăng xuất'),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await t.tap(find.text('Mở đăng xuất'));
          await t.pumpAndSettle();
          expect(find.byType(WayFloGlassDialog), findsOneWidget);
          expect(find.byType(Icon), findsNothing);
          if (!large && !legacy) {
            final boundary =
                key.currentContext!.findRenderObject() as RenderRepaintBoundary;
            await t.runAsync(() async {
              final image = await boundary.toImage(pixelRatio: 2);
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              await Directory('dist').create(recursive: true);
              await File(
                'dist/logout-glass.png',
              ).writeAsBytes(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }
          await t.ensureVisible(find.text('Hủy'));
          await t.tap(find.text('Hủy'));
          await t.pumpAndSettle();
          expect(result, isFalse);
          await t.tap(find.text('Mở đăng xuất'));
          await t.pumpAndSettle();
          await t.ensureVisible(find.text('Xác nhận'));
          await t.tap(find.text('Xác nhận'));
          await t.pumpAndSettle();
          expect(result, isTrue);
          expect(find.byType(WayFloGlassDialog), findsNothing);
          expect(t.takeException(), isNull);
        }
      },
    );
  }
  testWidgets(
    'auth close never retries; locked success only continues explicitly',
    (t) async {
      var retried = 0;
      var success = false;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDashAuthDialog(
                  context,
                  title: success ? 'Thành công' : 'Mã xác thực không đúng',
                  description: 'Vui lòng kiểm tra mã xác thực.',
                  action: success ? 'Tiếp tục' : 'Nhập lại',
                  success: success,
                  allowClose: true,
                  onAction: () => retried++,
                ),
                child: const Text('Mở'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Mở'));
      await t.pumpAndSettle();
      await t.tap(find.text('Đóng'));
      await t.pumpAndSettle();
      expect(retried, 0);
      success = true;
      await t.tap(find.text('Mở'));
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(WayFloGlassDialog), findsOneWidget);
      expect(find.text('Đóng'), findsNothing);
      await t.tap(find.text('Tiếp tục'));
      await t.pumpAndSettle();
      expect(retried, 1);
    },
  );
  testWidgets('destructive primary is red and cancel does not execute it', (
    t,
  ) async {
    var deleted = false;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (dialog) => WayFloGlassDialog(
                  destructiveAction: true,
                  title: const Text('Xác nhận thao tác'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: const Text('Hủy'),
                    ),
                    TextButton(
                      onPressed: () {
                        deleted = true;
                        Navigator.pop(dialog);
                      },
                      child: const Text('Xác nhận'),
                    ),
                  ],
                ),
              ),
              child: const Text('Mở'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Mở'));
    await t.pumpAndSettle();
    final primary = t.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Xác nhận'),
    );
    expect(
      primary.style!.backgroundColor!.resolve({}),
      WayFloTokens.dangerText,
    );
    await t.tap(find.text('Hủy'));
    await t.pumpAndSettle();
    expect(deleted, isFalse);
  });

  testWidgets('bottom sheet surface is opaque so underlying content does not bleed through', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showWayFloGlassSheet<void>(
                context: context,
                builder: (_) => const Text('Sheet content'),
              ),
              child: const Text('Mở sheet'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Mở sheet'));
    await t.pumpAndSettle();
    final sheetMaterial = t.widget<Material>(
      find
          .descendant(
            of: find.byType(WayFloGlassSheetSurface),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(sheetMaterial.color, WayFloTokens.bgPrimary);
    expect(sheetMaterial.color?.a, 1.0);
  });
}
