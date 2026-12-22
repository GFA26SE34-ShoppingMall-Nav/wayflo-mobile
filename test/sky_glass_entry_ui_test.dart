import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/splash/presentation/pages/splash_page.dart';
import 'package:wayflo_mobile/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/login_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/register_otp_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/forgot_password_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/otp_verification_page.dart';
import 'package:wayflo_mobile/features/authentication/presentation/pages/reset_password_page.dart';
import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/personalization_options.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/experience_setup_intro_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/user_type_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/visit_purpose_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/preferences_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/location_permission_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/profile_ready_page.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_option_tile.dart';

const catalog = PersonalizationOptions(
  visitorTypes: [
    OptionItem(
      code: 'OFFICE_WORKER',
      title: 'Nhân viên văn phòng',
      iconKey: 'work',
    ),
    OptionItem(code: 'STUDENT', title: 'Sinh viên', iconKey: 'school'),
    OptionItem(code: 'FAMILY', title: 'Gia đình có trẻ nhỏ', iconKey: 'family'),
    OptionItem(code: 'VISITOR', title: 'Khách tham quan', iconKey: 'camera'),
  ],
  visitPurposes: [
    OptionItem(code: 'FOOD', title: 'Ăn uống'),
    OptionItem(code: 'SHOPPING', title: 'Mua sắm'),
    OptionItem(code: 'ENTERTAINMENT', title: 'Giải trí'),
    OptionItem(code: 'MEET_FRIENDS', title: 'Gặp bạn bè'),
    OptionItem(code: 'FAMILY_ACTIVITIES', title: 'Đi cùng gia đình'),
    OptionItem(code: 'USE_SERVICES', title: 'Sử dụng tiện ích'),
  ],
  poiCategories: [
    PoiCategory(categoryId: 'coffee', name: 'Cà phê', iconUrl: 'coffee-icon'),
    PoiCategory(
      categoryId: 'food',
      name: 'Ẩm thực',
      iconUrl: 'restaurant-icon',
    ),
    PoiCategory(
      categoryId: 'fashion',
      name: 'Thời trang',
      iconUrl: 'apparel-icon',
    ),
    PoiCategory(categoryId: 'cinema', name: 'Điện ảnh', iconUrl: 'movie-icon'),
    PoiCategory(categoryId: 'gym', name: 'Sức khỏe', iconUrl: 'gym-icon'),
    PoiCategory(
      categoryId: 'services',
      name: 'Tiện ích',
      iconUrl: 'supermarket-icon',
    ),
  ],
);

VisitorProfileDraft draft() =>
    VisitorProfileDraft(fullName: 'Quân', email: 'quan@example.com')
      ..occupationCode = 'OFFICE_WORKER'
      ..occupationTitle = 'Nhân viên văn phòng'
      ..visitPurposeCodes.addAll(['FOOD', 'SHOPPING'])
      ..visitPurposeTitles.addAll(['Ăn uống', 'Mua sắm'])
      ..preferredCategoryIds.addAll(['coffee', 'food'])
      ..preferredCategoryNames.addAll({'coffee': 'Cà phê', 'food': 'Ẩm thực'});

Map<String, Widget Function()> pages() => {
  '01-splash': () => const SplashPage(),
  '02-onboarding': () => const OnboardingPage(),
  '03-login': () => const LoginPage(),
  '04-register': () => const RegisterPage(),
  '05-register-otp': () =>
      const RegisterOtpPage(fullName: 'Quân', email: 'quan@example.com'),
  '06-forgot-password': () => const ForgotPasswordPage(),
  '07-reset-otp': () => const OtpVerificationPage(email: 'quan@example.com'),
  '08-reset-password': () =>
      const ResetPasswordPage(email: 'quan@example.com', otpCode: '123456'),
  '09-setup-intro': () => const ExperienceSetupIntroPage(
    fullName: 'Quân',
    email: 'quan@example.com',
  ),
  '10-user-type': () => UserTypePage(draft: draft()),
  '11-visit-purpose': () => VisitPurposePage(draft: draft(), options: catalog),
  '12-interests': () => PreferencesPage(draft: draft(), options: catalog),
  '13-location-permission': () => LocationPermissionPage(draft: draft()),
  '14-profile-ready': () => ProfileReadyPage(draft: draft()),
};

Future<void> mount(
  WidgetTester tester,
  Widget page, {
  double scale = 1,
  bool keyboard = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = scale == 1
      ? const Size(390, 844)
      : const Size(320, 640);
  tester.view.viewInsets = FakeViewPadding(bottom: keyboard ? 280 : 0);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: RepaintBoundary(key: const ValueKey('entry-preview'), child: page),
    ),
  );
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 30)),
  );
  await tester.pump(const Duration(milliseconds: 120));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<Interceptor> originalInterceptors;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    final dio = AppDependencies.dioClient.dio;
    originalInterceptors = dio.interceptors.toList();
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
                      for (final item in catalog.visitorTypes)
                        {
                          'code': item.code,
                          'title': item.title,
                          'iconKey': item.iconKey,
                        },
                    ],
                    'visitPurposes': [
                      for (final item in catalog.visitPurposes)
                        {
                          'code': item.code,
                          'title': item.title,
                          'iconKey': item.iconKey,
                        },
                    ],
                    'poiCategories': [
                      for (final item in catalog.poiCategories)
                        {
                          'categoryId': item.categoryId,
                          'name': item.name,
                          'iconUrl': item.iconUrl,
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
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    AppDependencies.dioClient.dio.interceptors
      ..clear(keepImplyContentTypeInterceptor: false)
      ..addAll(originalInterceptors);
  });

  for (final entry in pages().entries) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('${entry.key} no overflow at scale $scale', (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetViewInsets);
        await mount(tester, entry.value(), scale: scale);
        expect(tester.takeException(), isNull);
        if (entry.key != '01-splash') {
          await tester.drag(
            find.byType(SingleChildScrollView).first,
            const Offset(0, -2200),
          );
          await tester.pump();
          expect(tester.takeException(), isNull);
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
      });
    }
  }

  for (final name in [
    '03-login',
    '04-register',
    '05-register-otp',
    '06-forgot-password',
    '07-reset-otp',
    '08-reset-password',
  ]) {
    testWidgets('$name supports a keyboard on a compact screen', (
      tester,
    ) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetViewInsets);
      await mount(tester, pages()[name]!(), scale: 2, keyboard: true);
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -4000),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 2));
    });
  }

  testWidgets('setup intro keeps Start and defer actions on the same row', (
    tester,
  ) async {
    await mount(
      tester,
      const ExperienceSetupIntroPage(
        fullName: 'Quân',
        email: 'quan@example.com',
      ),
    );
    final skip = find.widgetWithText(OutlinedButton, 'Để sau');
    final start = find.widgetWithText(ElevatedButton, 'Khám phá ngay');
    expect(skip, findsOneWidget);
    expect(tester.widget<OutlinedButton>(skip).onPressed, isNotNull);
    expect(tester.getCenter(skip).dy, tester.getCenter(start).dy);
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.byType(UserTypePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'profile ready blocks repeated saves and recovers after failure',
    (tester) async {
      RequestInterceptorHandler? pending;
      RequestOptions? request;
      var calls = 0;
      AppDependencies.dioClient.dio.interceptors
        ..clear(keepImplyContentTypeInterceptor: false)
        ..add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              calls++;
              request = options;
              pending = handler;
            },
          ),
        );
      await mount(tester, ProfileReadyPage(draft: draft()));
      final start = find.widgetWithText(ElevatedButton, 'Hoàn thành');
      final startPosition = tester.getCenter(start);
      await tester.tap(start);
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        find.byKey(const ValueKey('profile-saving-status')),
        findsOneWidget,
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
      final status = tester.widget<RichText>(
        find.descendant(
          of: find.byKey(const ValueKey('profile-saving-status')),
          matching: find.byType(RichText),
        ),
      );
      expect(status.text.style?.decoration, isNot(TextDecoration.underline));
      await tester.tapAt(startPosition);
      await tester.pump(const Duration(seconds: 7));
      expect(calls, 1);
      expect(find.text('Đang lưu…'), findsNothing);
      pending!.reject(
        DioException(
          requestOptions: request!,
          type: DioExceptionType.connectionError,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('profile-saving-status')), findsNothing);
      expect(tester.widget<ElevatedButton>(start).onPressed, isNotNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('profile ready summarizes actual selections without artwork', (
    tester,
  ) async {
    await mount(tester, ProfileReadyPage(draft: draft()));
    expect(find.text('Sẵn sàng khám phá!'), findsOneWidget);
    expect(find.text('Bạn là'), findsOneWidget);
    expect(find.text('Bạn muốn'), findsOneWidget);
    expect(find.text('Bạn thích'), findsOneWidget);
    expect(find.text('Hoàn thành'), findsOneWidget);
    expect(find.text('Sửa lại'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('purpose choices update the same draft and can be deselected', (
    tester,
  ) async {
    final value = draft();
    await mount(tester, VisitPurposePage(draft: value, options: catalog));
    expect(find.byIcon(Icons.check_box_rounded), findsNothing);
    expect(find.byIcon(Icons.check_box_outline_blank_rounded), findsNothing);
    expect(find.byIcon(Icons.check_circle), findsWidgets);
    await tester.ensureVisible(find.text('Ăn uống'));
    await tester.tap(find.text('Ăn uống'));
    await tester.pump();
    expect(value.visitPurposeCodes, isNot(contains('FOOD')));
    expect(value.visitPurposeTitles, isNot(contains('Ăn uống')));
    await tester.tap(find.text('Ăn uống'));
    await tester.pump();
    expect(value.visitPurposeCodes, contains('FOOD'));
  });

  testWidgets(
    'categories use purpose-style icon rows and preserve backend IDs',
    (tester) async {
      final value = draft();
      await mount(tester, PreferencesPage(draft: value, options: catalog));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image && w.key != const ValueKey('entry-background-image'),
        ),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('mall-setup-background')),
        findsOneWidget,
      );
      for (final tile in tester.widgetList<SetupOptionTile>(
        find.byType(SetupOptionTile),
      )) {
        expect(tile.art, isNull);
        expect(tile.grid, isFalse);
        expect(tile.compact, isTrue);
        expect(tile.multiSelect, isTrue);
      }
      await tester.tap(find.widgetWithText(SetupOptionTile, 'Cà phê'));
      await tester.pump();
      expect(value.preferredCategoryIds, isNot(contains('coffee')));
      expect(value.preferredCategoryNames.containsKey('coffee'), isFalse);
      expect(value.preferredCategoryIds, ['food']);
      expect(find.byType(InputChip), findsNothing);
      await tester.tap(find.widgetWithText(SetupOptionTile, 'Cà phê'));
      await tester.pump();
      expect(value.preferredCategoryIds, contains('coffee'));
      expect(value.preferredCategoryNames['coffee'], 'Cà phê');
    },
  );

  testWidgets('purpose icons match lunch, work, family and shopping content', (
    tester,
  ) async {
    const options = PersonalizationOptions(
      poiCategories: [],
      visitorTypes: [],
      visitPurposes: [
        OptionItem(code: 'QUICK_LUNCH', title: 'Ăn trưa nhanh giữa giờ'),
        OptionItem(code: 'WORK_STUDY', title: 'Cà phê làm việc, học bài'),
        OptionItem(
          code: 'WEEKEND_OUTING',
          title: 'Đi chơi cuối tuần cùng gia đình',
        ),
        OptionItem(code: 'SHOPPING', title: 'Mua sắm thời trang'),
      ],
    );
    await mount(tester, VisitPurposePage(draft: draft(), options: options));
    expect(find.byIcon(Icons.restaurant_outlined), findsOneWidget);
    expect(find.byIcon(Icons.laptop_mac_rounded), findsOneWidget);
    expect(find.byIcon(Icons.family_restroom_rounded), findsOneWidget);
    expect(find.byIcon(Icons.shopping_bag_outlined), findsOneWidget);
    expect(find.byType(SetupOptionTile), findsNWidgets(4));
    final skip = find.widgetWithText(OutlinedButton, 'Quay lại');
    final next = find.widgetWithText(ElevatedButton, 'Tiếp tục');
    expect(tester.getCenter(skip).dy, tester.getCenter(next).dy);
  });

  testWidgets('login still validates before any API request', (tester) async {
    await mount(tester, const LoginPage());
    await tester.ensureVisible(find.byType(ElevatedButton));
    await tester.tap(find.byType(ElevatedButton));
    await tester.pump();
    expect(find.text('Vui lòng nhập email'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu'), findsOneWidget);
  });

  testWidgets('OTP distributes pasted digits across cells', (tester) async {
    await mount(
      tester,
      const RegisterOtpPage(fullName: 'Quân', email: 'quan@example.com'),
    );
    await tester.enterText(find.byType(TextField).first, '12345');
    await tester.pump();
    final inputs = tester
        .widgetList<TextField>(find.byType(TextField))
        .toList();
    expect(
      inputs.take(5).map((field) => field.controller!.text).join(),
      '12345',
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
  });

  if (const bool.fromEnvironment('ENTRY_PREVIEWS')) {
    for (final entry in pages().entries) {
      testWidgets('render ${entry.key}', (tester) async {
        final font = FontLoader('Geist')
          ..addFont(
            Future.value(
              ByteData.sublistView(
                File('assets/fonts/Geist-Regular.ttf').readAsBytesSync(),
              ),
            ),
          );
        await tester.runAsync(font.load);
        final icons = FontLoader('MaterialIcons')
          ..addFont(
            Future.value(
              ByteData.sublistView(
                File(
                  'C:/SDK_Flutter_ ADR/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
                ).readAsBytesSync(),
              ),
            ),
          );
        await tester.runAsync(icons.load);
        tester.view.devicePixelRatio = 2;
        tester.view.physicalSize = const Size(780, 1688);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(fontFamily: 'EntryPreview'),
            home: RepaintBoundary(
              key: const ValueKey('entry-preview'),
              child: entry.value(),
            ),
          ),
        );
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 120));
        expect(tester.takeException(), isNull);
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const ValueKey('entry-preview')),
        );
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          final output = File('build/sky-glass-preview/${entry.key}.png');
          await output.parent.create(recursive: true);
          await output.writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 2));
      });
    }
  }
}
