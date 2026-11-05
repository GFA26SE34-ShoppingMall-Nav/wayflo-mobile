import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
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
        final calls = List.filled(6, 0);
        var selected = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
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
                    onNearby: () => calls[3]++,
                    onEvents: () => calls[4]++,
                    onOffers: () => calls[5]++,
                  ),
                  const Expanded(child: SizedBox()),
                ],
              ),
              bottomNavigationBar: AppBottomNavigation(
                items: const [
                  AppNavItem(Icons.map, 'Bản đồ'),
                  AppNavItem(Icons.chat_outlined, 'Trợ lý'),
                  AppNavItem(Icons.auto_awesome_outlined, 'Dành cho bạn'),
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
        final nearbySelectedColor = tester
            .widget<Material>(
              find.byKey(const ValueKey('home-map-action-Gần tôi')),
            )
            .color;
        final eventNeutralColor = tester
            .widget<Material>(
              find.byKey(const ValueKey('home-map-action-Sự kiện')),
            )
            .color;
        expect(nearbySelectedColor, isNot(eventNeutralColor));
        for (final label in [
          'Bản đồ',
          'Trợ lý',
          'Dành cho bạn',
          'Đã lưu',
          'Tôi',
        ]) {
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
        for (final label in ['Gần tôi', 'Sự kiện', 'Ưu đãi']) {
          final action = find.text(label);
          await tester.ensureVisible(action);
          expect(action.hitTestable(), findsOneWidget);
          await tester.tap(find.text(label));
          await tester.pump();
          expect(
            tester
                .widget<Material>(
                  find.byKey(ValueKey('home-map-action-$label')),
                )
                .color,
            nearbySelectedColor,
          );
        }
        await tester.tap(find.text('Tìm tòa nhà, cửa hàng…'));
        await tester.tap(find.byTooltip('Tìm kiếm bằng giọng nói'));
        await tester.tap(find.byTooltip('Quét mã QR'));
        expect(calls[0], 1);
        expect(calls[1], 1);
        expect(calls.skip(2), everyElement(1));
        await tester.tap(find.text('Tôi'));
        expect(selected, 4);
        expect(find.text('Khám phá tòa nhà'), findsNothing);
        expect(find.text('Tìm tòa nhà'), findsNothing);
        expect(find.byType(BackdropFilter), findsWidgets);
        expect(
          find.byKey(const ValueKey('home-map-quick-actions')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
