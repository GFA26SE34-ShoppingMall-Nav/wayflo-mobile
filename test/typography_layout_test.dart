import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/approved_entry_background.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await font.load();
    // Replace the test-only fallback, not the production system font.
    final fallback = FontLoader('Ahem');
    fallback.addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'));
    await fallback.load();
    final materialFallback = FontLoader('Roboto');
    materialFallback.addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'));
    await materialFallback.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('semantic typography and shared actions fit at scale $scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final base = AppTheme.light;
      await tester.pumpWidget(
        MaterialApp(
          theme: base.copyWith(
            textTheme: base.textTheme.apply(fontFamily: 'Geist'),
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: RepaintBoundary(
            key: const ValueKey('typography-review'),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ApprovedEntryBackground(),
                Scaffold(
                  backgroundColor: Colors.transparent,
                  body: SafeArea(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        const Text(
                          'Kiểu chữ WayFlo',
                          style: WayFloTypography.title1,
                        ),
                        const SizedBox(height: 24),
                        const WayFloSectionHeader(
                          title: 'Khám phá địa điểm',
                          subtitle: 'Tiêu đề nhóm và thông tin phụ',
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Tìm cửa hàng, ưu đãi và chỉ đường trong trung tâm thương mại.',
                          style: WayFloTypography.body,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'WayFlo Demo Mall · Tầng 3',
                          style: WayFloTypography.caption,
                        ),
                        const SizedBox(height: 24),
                        WayFloButton(
                          label: 'Chỉ đường đến cửa hàng',
                          icon: Icons.near_me_outlined,
                          onPressed: () {},
                        ),
                        const SizedBox(height: 16),
                        WayFloListRow(
                          title: 'Lịch sử trò chuyện',
                          subtitle:
                              'Nội dung dài vẫn xuống dòng khi tăng cỡ chữ',
                          trailing: const Text(
                            'Hôm nay 14:05',
                            style: WayFloTypography.caption,
                          ),
                          onTap: () {},
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.text('Lịch sử trò chuyện'), 180);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      if (scale == 1) {
        await tester.runAsync(() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('typography-review')),
          );
          final picture = await boundary.toImage(pixelRatio: 2);
          final bytes = await picture.toByteData(
            format: ui.ImageByteFormat.png,
          );
          final file = File('build/typography-review.png');
          await file.writeAsBytes(bytes!.buffer.asUint8List());
          picture.dispose();
        });
      }
    });
  }
}
