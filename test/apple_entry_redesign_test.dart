import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/dash_auth.dart';
import 'package:wayflo_mobile/features/personalization/presentation/pages/experience_setup_intro_page.dart';

void main() {
  testWidgets('setup intro renders the mall route artwork on a compact phone', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      const MaterialApp(
        home: ExperienceSetupIntroPage(
          fullName: 'Nguyễn Huy',
          email: 'huy@example.com',
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Chào Huy!'), findsOneWidget);
    expect(find.text('Điểm đến nào\ndành cho bạn?'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image &&
            widget.image is ResizeImage &&
            (widget.image as ResizeImage).imageProvider is AssetImage &&
            ((widget.image as ResizeImage).imageProvider as AssetImage)
                    .assetName ==
                'assets/backgrounds/entry/location-mall-diorama.png',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('success state uses a locked bottom sheet and runs its action', (
    tester,
  ) async {
    var continued = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDashAuthDialog(
                context,
                title: 'Xác thực thành công!',
                description: 'Tài khoản huy@example.com đã được xác thực.',
                action: 'Tiếp tục thiết lập',
                success: true,
                onAction: () => continued = true,
              ),
              child: const Text('Mở'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Mở'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Xác thực thành công!'), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.tap(find.text('Tiếp tục thiết lập'));
    await tester.pumpAndSettle();
    expect(continued, isTrue);
    expect(find.byType(BottomSheet), findsNothing);
  });
}
