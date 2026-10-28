import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/dash_entry.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/dash_setup_ui.dart';
import 'sky_glass_entry_ui_test.dart' as setup;
import 'staff_ui_test.dart' as staff;

void main() {
  setUpAll(() async {
    final font = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await font.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();
  });
  late List<Interceptor> interceptors;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    final dio = AppDependencies.dioClient.dio;
    interceptors = dio.interceptors.toList();
    dio.interceptors
      ..clear(keepImplyContentTypeInterceptor: false)
      ..add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'success': true,
                  'data': {
                    'visitorTypes': [
                      for (final v in setup.catalog.visitorTypes)
                        {
                          'code': v.code,
                          'title': v.title,
                          'iconKey': v.iconKey,
                        },
                    ],
                    'visitPurposes': [
                      for (final v in setup.catalog.visitPurposes)
                        {
                          'code': v.code,
                          'title': v.title,
                          'iconKey': v.iconKey,
                        },
                    ],
                    'poiCategories': [
                      for (final v in setup.catalog.poiCategories)
                        {
                          'categoryId': v.categoryId,
                          'name': v.name,
                          'iconUrl': v.iconUrl,
                        },
                    ],
                  },
                },
              ),
            );
          },
        ),
      );
  });
  tearDown(() {
    AppDependencies.dioClient.dio.interceptors
      ..clear(keepImplyContentTypeInterceptor: false)
      ..addAll(interceptors);
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
  });

  Future<void> mount(WidgetTester t, Widget page, bool large) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = large ? const Size(320, 640) : const Size(390, 844);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
          child: child!,
        ),
        home: RepaintBoundary(key: const ValueKey('dash-review'), child: page),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> capture(WidgetTester t, String name) async {
    if (!const bool.fromEnvironment('STAFF_SETUP_PREVIEWS')) return;
    await t.runAsync(() async {
      final context = t.element(find.byKey(const ValueKey('dash-review')));
      for (final image in t.widgetList<Image>(find.byType(Image))) {
        if (image.image is AssetImage || image.image is ResizeImage) {
          await precacheImage(image.image, context);
        }
      }
    });
    await t.pumpAndSettle();
    final boundary = t.renderObject<RenderRepaintBoundary>(
      find.byKey(const ValueKey('dash-review')),
    );
    await t.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final output = File('build/staff-setup-preview/$name.png');
      await output.parent.create(recursive: true);
      await output.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final entry in setup.pages().entries.where(
    (entry) => entry.key.startsWith(RegExp('09|10|11|12|13|14')),
  )) {
    for (final large in [false, true]) {
      testWidgets('${entry.key} dashboard rules and layout large=$large', (
        t,
      ) async {
        await mount(t, entry.value(), large);
        final page = t.widget<DashEntryPage>(find.byType(DashEntryPage));
        expect(page.padding, const EdgeInsets.all(24));
        final expectedBackgrounds = {
          '09-setup-intro': 'ice-minimal-portrait.png',
          '10-user-type': 'ice-minimal-portrait.png',
          '11-visit-purpose': 'ice-minimal-portrait.png',
          '12-interests': 'ice-minimal-portrait.png',
          '13-location-permission': 'ice-minimal-portrait.png',
          '14-profile-ready': 'ice-minimal-portrait.png',
        };
        if (entry.key == '09-setup-intro') {
          expect(page.plainBackground, isTrue);
          expect(find.text('Khám phá theo\ncách bạn thích'), findsOneWidget);
          expect(find.text('3 bước để tìm điều bạn thích.'), findsNothing);
        } else {
          expect(page.background, expectedBackgrounds[entry.key]);
        }
        expect(page.backgroundOpacity, 1);
        final centered =
            entry.key == '13-location-permission' ||
            entry.key == '14-profile-ready';
        expect(page.centerContent, centered);
        if (centered && !large) {
          final content = find.byWidget(page.child);
          final viewport = find.ancestor(
            of: content,
            matching: find.byType(SingleChildScrollView),
          );
          expect(t.getCenter(content).dy, closeTo(t.getCenter(viewport).dy, 1));
        }
        expect(
          find.byKey(const ValueKey('entry-background-image')),
          entry.key == '09-setup-intro' ? findsNothing : findsOneWidget,
        );
        for (final button in t.widgetList<DashSetupButton>(
          find.byType(DashSetupButton),
        )) {
          expect(button.text, isNotEmpty);
        }
        for (final button in t.widgetList<ElevatedButton>(
          find.byType(ElevatedButton),
        )) {
          final shape =
              button.style!.shape!.resolve({})! as RoundedRectangleBorder;
          expect(shape.borderRadius, EntryMockupTheme.radius);
          expect(
            button.style!.minimumSize!.resolve({})!.height,
            greaterThanOrEqualTo(44),
          );
        }
        expect(t.takeException(), isNull);
        if (!large) await capture(t, entry.key);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 1));
      });
    }
  }
  for (final large in [false, true]) {
    testWidgets(
      'Staff tabs share calm artwork and accessible navigation large=$large',
      (t) async {
        await mount(
          t,
          StaffHomePage(source: staff.FakeStaff(), clock: () => staff.today),
          large,
        );
        final seen = <String>{};
        for (final label in ['Tổng quan', 'Ca trực', 'Bàn giao', 'Tôi']) {
          final target = find.descendant(
            of: find.byType(AppBottomNavigation),
            matching: find.text(label),
          );
          await t.tap(target);
          await t.pumpAndSettle();
          expect(find.byType(RemainingUiBackdrop), findsWidgets);
          seen.add(label);
          final context = t.element(find.byType(AppBottomNavigation));
          expect(DashVisitorScope.active(context), isTrue);
          expect(RemainingUiTheme.active(context), isTrue);
          expect(
            t.getSize(find.byType(AppBottomNavigation)).height,
            greaterThanOrEqualTo(64),
          );
          expect(t.takeException(), isNull);
          if (!large) await capture(t, 'staff-$label');
        }
        expect(seen.length, 4);
      },
    );
  }
}
