import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/profile_page.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/edit_preferences_page.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/personalization_summary_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';
import 'support/fake_notification_source.dart';

// API fixtures stay in tests: never replace live account/building data.
void main() {
  setUpAll(() async {
    for (final entry in {
      'Preview': 'C:/Windows/Fonts/arial.ttf',
      'MaterialIcons':
          'C:/SDK_Flutter_ ADR/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    }.entries) {
      if (!File(entry.value).existsSync()) continue;
      await (FontLoader(entry.key)..addFont(
            Future.value(
              ByteData.sublistView(File(entry.value).readAsBytesSync()),
            ),
          ))
          .load();
    }
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final dio = AppDependencies.dioClient.dio;
    dio.interceptors.clear();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final data = options.path.endsWith('/me')
              ? {
                  'id': 'me',
                  'email': 'visitor@example.com',
                  'fullName': 'Người dùng kiểm thử',
                  'phone': '0912345678',
                  'role': 'VISITOR',
                }
              : options.path.contains('options')
              ? {
                  'visitorTypes': [
                    {'code': 'OFFICE_WORKER', 'title': 'Nhân viên văn phòng'},
                    {'code': 'FAMILY', 'title': 'Gia đình'},
                    {'code': 'STUDENT', 'title': 'Học sinh, sinh viên'},
                  ],
                  'visitPurposes': [
                    {'code': 'SHOPPING', 'title': 'Mua sắm'},
                    {'code': 'DINING', 'title': 'Ăn uống'},
                  ],
                  'poiCategories': [
                    {'categoryId': 'food', 'name': 'Ẩm thực'},
                    {'categoryId': 'fashion', 'name': 'Thời trang'},
                  ],
                }
              : {
                  'routeMode': 'ELEVATOR',
                  'personalizationEnabled': true,
                  'description': {
                    'occupation': 'OFFICE_WORKER',
                    'visitPurpose': ['SHOPPING'],
                  },
                  'preferredCategories': ['food'],
                };
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: {'success': true, 'data': data},
            ),
          );
        },
      ),
    );
  });
  final screens = <String, Widget Function()>{
    'profile': () => const ProfilePage(),
    'edit-profile': () => const EditProfilePage(),
    'preferences': () => const EditPreferencesPage(),
    'personalization': () => const PersonalizationSummaryPage(),
    'map-settings': () => const VisitorPreviewSettingsPage(),
    'notifications': () => VisitorPreviewSettingsPage(
      notifications: true,
      notificationSource: FakeNotificationSource(),
    ),
  };
  for (final screen in screens.entries) {
    for (final large in [false, true]) {
      testWidgets('${screen.key} ${large ? '320px 2x text' : '390px'}', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = large
            ? const Size(320, 740)
            : const Size(390, 844);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(fontFamily: 'Preview'),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
              child: child!,
            ),
            home: RepaintBoundary(
              key: const ValueKey('capture'),
              child: screen.value(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (!large && const bool.fromEnvironment('REMAINING_PREVIEWS')) {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('capture')),
          );
          await tester.runAsync(() async {
            final frame = await boundary.toImage(pixelRatio: 2);
            final bytes = await frame.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('build/remaining-sky-preview/${screen.key}.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            frame.dispose();
          });
        }
      });
    }
  }
}
