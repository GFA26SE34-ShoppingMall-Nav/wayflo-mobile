import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_profile.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/profile_page.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/edit_preferences_page.dart';
import 'package:wayflo_mobile/features/profile/presentation/pages/personalization_summary_page.dart';

// UI-only fixtures: no live HTTP or production fallback data.
const account = <String, Object?>{
  'accountId': 'ui-preview',
  'fullName': 'Nguyễn Minh Anh',
  'email': 'preview@example.com',
  'phone': '0901234567',
  'address': 'Thành phố Hồ Chí Minh',
  'role': 'VISITOR',
};
const preferences = <String, Object?>{
  'routeMode': 'ACCESSIBLE',
  'personalizationEnabled': true,
  'preferredCategories': ['coffee'],
  'description': {
    'occupation': 'OFFICE_WORKER',
    'visitPurpose': ['SHOPPING'],
  },
};
const options = <String, Object?>{
  'visitorTypes': [
    {'code': 'OFFICE_WORKER', 'title': 'Nhân viên văn phòng'},
    {'code': 'STUDENT', 'title': 'Sinh viên'},
  ],
  'visitPurposes': [
    {'code': 'SHOPPING', 'title': 'Mua sắm'},
    {'code': 'FOOD', 'title': 'Ăn uống'},
  ],
  'poiCategories': [
    {'categoryId': 'coffee', 'name': 'Cà phê'},
    {'categoryId': 'food', 'name': 'Ẩm thực'},
  ],
};

void main() {
  late List<Interceptor> saved;
  bool fail = false;
  final requests = <RequestOptions>[];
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
  setUp(() {
    fail = false;
    requests.clear();
    final dio = AppDependencies.dioClient.dio;
    saved = dio.interceptors.toList();
    dio.interceptors
      ..clear(keepImplyContentTypeInterceptor: false)
      ..add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            requests.add(request);
            if (fail) {
              handler.reject(
                DioException(
                  requestOptions: request,
                  response: Response(
                    requestOptions: request,
                    statusCode: 503,
                    data: {
                      'success': false,
                      'error': {'message': 'Không thể kết nối máy chủ.'},
                    },
                  ),
                ),
              );
              return;
            }
            final data = request.path.endsWith('/preferences')
                ? preferences
                : request.path.endsWith('/options')
                ? options
                : account;
            handler.resolve(
              Response(
                requestOptions: request,
                statusCode: 200,
                data: {'success': true, 'data': data},
              ),
            );
          },
        ),
      );
  });
  tearDown(() {
    AppDependencies.dioClient.dio.interceptors
      ..clear(keepImplyContentTypeInterceptor: false)
      ..addAll(saved);
  });
  testWidgets('preferences icons, selections and save preserve API values', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const EditPreferencesPage()),
    );
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.badge_outlined), findsOneWidget);
    await t.tap(find.text('Sinh viên'));
    await t.scrollUntilVisible(
      find.text('Lộ trình đề xuất').hitTestable(),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byIcon(Icons.schedule_outlined), findsOneWidget);
    await t.tap(find.text('Lộ trình đề xuất'));
    await t.pump();
    await t.tap(find.text('Lưu thay đổi'));
    await t.pumpAndSettle();
    final saved = requests.lastWhere((r) => r.method == 'PUT');
    final body = saved.data as Map;
    expect(body['routeMode'], 'FASTEST');
    expect(body['personalizationEnabled'], true);
    expect(body['preferredCategories'], ['coffee']);
    expect(body['description']['occupation'], 'STUDENT');
    expect(body['description']['visitPurpose'], ['SHOPPING']);
    expect(t.takeException(), isNull);
  });
  final pages = <String, Widget Function()>{
    'profile': () => const ProfilePage(),
    'edit-profile': () => const EditProfilePage(),
    'preferences': () => const EditPreferencesPage(),
    'summary': () => const PersonalizationSummaryPage(),
  };
  for (final entry in pages.entries) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('${entry.key} layout at text scale $scale', (t) async {
        t.view.physicalSize = scale == 1
            ? const Size(390, 844)
            : const Size(320, 640);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: RepaintBoundary(
              key: const ValueKey('profile-preview'),
              child: entry.value(),
            ),
          ),
        );
        await t.pumpAndSettle();
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 300)),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(
          t.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
          entry.key == 'preferences'
              ? WayFloTokens.transparent
              : WfDashColors.background,
        );
        for (final card in t.widgetList<DashProfileCard>(
          find.byType(DashProfileCard),
        )) {
          final box = t.widget<Container>(
            find
                .descendant(
                  of: find.byWidget(card),
                  matching: find.byType(Container),
                )
                .first,
          );
          expect(
            (box.decoration! as BoxDecoration).borderRadius,
            WayFloTokens.radiusCard,
          );
        }
        for (final button in t.widgetList<ElevatedButton>(
          find.byType(ElevatedButton),
        )) {
          expect(
            button.style!.shape!.resolve({}),
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          );
        }
        if (scale == 1 && const bool.fromEnvironment('PROFILE_PREVIEWS')) {
          await t.runAsync(() async {
            final boundary = t.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('profile-preview')),
            );
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final output = File('build/profile-preview/${entry.key}.png');
            await output.parent.create(recursive: true);
            await output.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        if (entry.key == 'edit-profile') {
          t.view.viewInsets = const FakeViewPadding(bottom: 280);
          await t.pumpAndSettle();
          await t.ensureVisible(find.byType(TextFormField).first);
          await t.tap(find.byType(TextFormField).first);
          await t.pumpAndSettle();
          expect(t.takeException(), isNull);
          addTearDown(t.view.resetViewInsets);
        }
        await t.pumpWidget(const SizedBox());
      });
    }
    testWidgets('${entry.key} failure is visible with retry', (t) async {
      fail = true;
      await t.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: entry.value()),
      );
      await t.pumpAndSettle();
      expect(find.text('Thử lại'), findsWidgets);
      expect(t.takeException(), isNull);
    });
  }
}
