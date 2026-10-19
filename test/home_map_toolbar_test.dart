import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/features/home/presentation/widgets/home_map_toolbar.dart';

void main() {
  for (final width in [320.0, 360.0, 390.0]) {
    for (final scale in [1.0, 1.8, 3.0]) {
      testWidgets('flat Home toolbar fits width=$width text=$scale', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 800);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final calls = List.filled(7, 0);
        var selected = 0;
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              body: Column(
                children: [
                  HomeMapToolbar(
                    onSearch: () => calls[0]++,
                    onVoice: () => calls[1]++,
                    onScan: () => calls[2]++,
                    onBuildings: () => calls[3]++,
                    onNearby: () => calls[4]++,
                    onEvents: () => calls[5]++,
                    onRecommendations: () => calls[6]++,
                  ),
                  const Expanded(child: SizedBox()),
                ],
              ),
              bottomNavigationBar: AppBottomNavigation(
                items: const [
                  AppNavItem(Icons.map, 'Bản đồ'),
                  AppNavItem(Icons.chat_outlined, 'Trợ lý'),
                  AppNavItem(Icons.sell_outlined, 'Ưu đãi'),
                  AppNavItem(Icons.favorite_outline, 'Đã lưu'),
                  AppNavItem(Icons.person_outline, 'Tôi'),
                ],
                selectedIndex: 0,
                mapStyle: true,
                onSelected: (index) => selected = index,
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        for (final label in ['Bản đồ', 'Trợ lý', 'Ưu đãi', 'Đã lưu', 'Tôi']) {
          final text = tester.widget<Text>(find.text(label));
          final paragraph = tester.renderObject<RenderParagraph>(
            find.text(label),
          );
          final painter = TextPainter(
            text: TextSpan(text: label, style: text.style),
            textDirection: TextDirection.ltr,
            textScaler: TextScaler.linear(scale),
            maxLines: 1,
          )..layout(maxWidth: paragraph.size.width);
          expect(
            paragraph.size.height,
            greaterThanOrEqualTo(painter.height - 0.1),
            reason:
                '$label must have room for the complete line and Vietnamese diacritics',
          );
          painter.dispose();
          final nav = tester.getRect(find.byType(AppBottomNavigation));
          expect(
            tester.getRect(find.text(label)).bottom,
            lessThanOrEqualTo(nav.bottom),
          );
        }
        for (final label in [
          'Tìm tòa nhà, địa điểm',
          'Tòa nhà 3D',
          'Gần tôi',
          'Sự kiện',
          'Gợi ý',
        ]) {
          expect(find.text(label).hitTestable(), findsOneWidget);
          await tester.tap(find.text(label));
        }
        await tester.tap(find.byTooltip('Tìm kiếm bằng giọng nói'));
        await tester.tap(find.byTooltip('Quét mã'));
        expect(calls, everyElement(1));
        await tester.tap(find.text('Tôi'));
        expect(selected, 4);
        expect(find.text('Khám phá tòa nhà'), findsNothing);
        expect(find.text('Tìm tòa nhà'), findsNothing);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(find.byType(Scrollable), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
