import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets('notices wrap content and keep action tappable at text=$scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var tapped = 0;
      final capture = GlobalKey();
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData(fontFamily: 'Geist'),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: RepaintBoundary(key: capture, child: child!),
          ),
          home: ContinuousPageBackground(
            force: true,
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppNotificationCard(
                        message:
                            'Ứng dụng WayFlo chỉ hỗ trợ tài khoản khách tham quan.',
                        type: AppNotificationType.error,
                      ),
                      const SizedBox(height: 16),
                      AppNotificationCard(
                        message:
                            'Email chưa được xác thực. Nhập mã 6 số WayFlo đã gửi qua email để kích hoạt.',
                        type: AppNotificationType.error,
                        actionLabel: 'Nhập mã xác thực',
                        onAction: () => tapped++,
                      ),
                      const SizedBox(height: 16),
                      const AppNotificationCard(
                        message: 'Thông tin đã được cập nhật.',
                        type: AppNotificationType.success,
                      ),
                      const SizedBox(height: 16),
                      const AppNotificationCard(
                        message: 'Bạn có thể thay đổi lựa chọn sau.',
                        type: AppNotificationType.info,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      if (scale == 1) {
        final boundary =
            capture.currentContext!.findRenderObject() as RenderRepaintBoundary;
        await t.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await Directory('dist').create(recursive: true);
          await File(
            'dist/inline-notices.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }
      await t.ensureVisible(find.text('Nhập mã xác thực'));
      await t.tap(find.text('Nhập mã xác thực'));
      await t.pumpAndSettle();
      expect(tapped, 1);
      await t.ensureVisible(find.text('Bạn có thể thay đổi lựa chọn sau.'));
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'floating banner replacement and timed dismissal retain the latest message',
    (t) async {
      late BuildContext context;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (value) {
              context = value;
              return const Scaffold();
            },
          ),
        ),
      );
      AppTopNotification.show(
        context,
        message: 'Thông báo trước',
        duration: const Duration(seconds: 1),
      );
      await t.pumpAndSettle();
      AppTopNotification.show(
        context,
        message: 'Thông báo mới',
        type: AppNotificationType.success,
        duration: const Duration(seconds: 2),
      );
      await t.pumpAndSettle();
      expect(find.text('Thông báo trước'), findsNothing);
      expect(find.text('Thông báo mới'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      await t.pumpAndSettle();
      expect(find.text('Thông báo mới'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}
