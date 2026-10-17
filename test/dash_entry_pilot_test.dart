import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:wayflo_mobile/features/splash/presentation/pages/splash_page.dart';
import 'package:wayflo_mobile/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';

void main() {
  testWidgets(
    'login has a restrained background without changing register defaults',
    (t) async {
      await t.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const LoginPage()),
      );
      var page = t.widget<DashEntryPage>(find.byType(DashEntryPage));
      expect(page.background, 'app-soft-blue-portrait.png');
      expect(page.backgroundOpacity, .3);
      expect(page.centerContent, isFalse);
      final loginBackTop = t.getTopLeft(find.byTooltip('Quay lại')).dy;
      final loginBrandSize = t
          .widget<DashEntryBrand>(find.byType(DashEntryBrand))
          .size;
      await t.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const RegisterPage()),
      );
      page = t.widget<DashEntryPage>(find.byType(DashEntryPage));
      expect(page.background, 'ice-minimal-portrait.png');
      expect(page.backgroundOpacity, 1);
      expect(page.centerContent, isFalse);
      expect(t.getTopLeft(find.byTooltip('Quay lại')).dy, loginBackTop);
      expect(
        t.widget<DashEntryBrand>(find.byType(DashEntryBrand)).size,
        loginBrandSize,
      );
    },
  );
  setUpAll(() async {
    final font = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final entry in <String, Widget Function()>{
    'splash': () => const SplashPage(),
    'onboarding': () => const OnboardingPage(),
    'login': () => const LoginPage(),
    'register': () => const RegisterPage(),
  }.entries) {
    testWidgets(
      '${entry.key} uses the scoped token theme and local background',
      (t) async {
        t.view.physicalSize = const Size(780, 1688);
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: RepaintBoundary(
              key: const ValueKey('pilot-preview'),
              child: entry.value(),
            ),
          ),
        );
        await t.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        });
        await t.pump(const Duration(milliseconds: 200));
        expect(find.byType(DashEntryPage), findsOneWidget);
        if (entry.key == 'login' || entry.key == 'register') {
          final surface = find.byKey(const ValueKey('auth-fullwidth-surface'));
          expect(t.getTopLeft(surface).dx, 0);
          expect(t.getSize(surface).width, 390);
          if (entry.key == 'register') {
            expect(
              t
                  .widget<DashEntryPage>(find.byType(DashEntryPage))
                  .plainBackground,
              isTrue,
            );
            expect(
              find.byKey(const ValueKey('entry-background-image')),
              findsNothing,
            );
          } else {
            expect(
              t
                  .getSize(find.byKey(const ValueKey('entry-background-image')))
                  .height,
              844,
            );
          }
          expect(
            t
                .widget<ColoredBox>(
                  find.byKey(const ValueKey('auth-body-background')),
                )
                .color,
            Colors.transparent,
          );
          expect(
            t.getTopLeft(find.byType(TextFormField).first).dx,
            WfDashSpace.pageGutter,
          );
        }
        expect(t.takeException(), isNull);
        for (final button in t.widgetList<ElevatedButton>(
          find.byType(ElevatedButton),
        )) {
          expect(
            button.style!.shape!.resolve({}),
            const RoundedRectangleBorder(borderRadius: WfDashRadius.all),
          );
        }
        if (const bool.fromEnvironment('DASH_ENTRY_PREVIEWS')) {
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('pilot-preview')),
          );
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final output = File('build/dash-entry-preview/${entry.key}.png');
            await output.parent.create(recursive: true);
            await output.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await t.pumpWidget(const SizedBox());
      },
    );
  }
  testWidgets('register password eye only reveals its own field', (t) async {
    await t.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const RegisterPage()),
    );
    final fields = find.byType(TextField);
    expect(t.widget<TextField>(fields.at(2)).obscureText, isTrue);
    expect(t.widget<TextField>(fields.at(3)).obscureText, isTrue);
    await t.ensureVisible(find.byIcon(Icons.visibility_off_outlined).first);
    await t.tap(find.byIcon(Icons.visibility_off_outlined).first);
    await t.pump();
    expect(t.widget<TextField>(fields.at(2)).obscureText, isFalse);
    expect(t.widget<TextField>(fields.at(3)).obscureText, isTrue);
  });
}
