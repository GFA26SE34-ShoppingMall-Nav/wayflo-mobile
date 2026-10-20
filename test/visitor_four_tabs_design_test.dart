import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/visitor_tab_ui.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_discovery_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/saved_places_page.dart';
import 'support/fake_favorites_source.dart';

void main() {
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
  for (final size in [
    const Size(393, 852),
    const Size(320, 640),
    const Size(740, 360),
  ]) {
    for (final index in [1, 2, 3]) {
      testWidgets('new Visitor tab $index fits $size and keeps actions', (
        t,
      ) async {
        t.view.physicalSize = size;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        var explored = 0;
        String? sent;
        final page = switch (index) {
          1 => VisitorAssistantPage(
            sender: (messages) async {
              sent = messages.last.text;
              return 'Kết quả kiểm thử';
            },
          ),
          2 => VisitorOffersPage(onExplore: () => explored++),
          _ => SavedPlacesPage(
            favorites: FakeFavoritesSource(),
            onBuilding: (_) {},
            onExplore: () => explored++,
          ),
        };
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(size.width == 320 ? 2 : 1),
              ),
              child: child!,
            ),
            home: RepaintBoundary(
              key: const ValueKey('four-tabs-preview'),
              child: Scaffold(
                body: page,
                bottomNavigationBar: AppBottomNavigation(
                  visitorStyle: true,
                  mapStyle: true,
                  items: const [
                    AppNavItem(Icons.home_outlined, 'Bản đồ'),
                    AppNavItem(Icons.chat_bubble_outline, 'Trợ lý'),
                    AppNavItem(Icons.sell_outlined, 'Ưu đãi'),
                    AppNavItem(Icons.favorite_border, 'Đã lưu'),
                    AppNavItem(Icons.person_outline, 'Tôi'),
                  ],
                  selectedIndex: index,
                  onSelected: (_) {},
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(find.byType(DiscoveryBackdrop), findsNothing);
        expect(find.byType(VisitorTabArtwork), findsOneWidget);
        expect(t.takeException(), isNull);
        if (size.width == 393) {
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('four-tabs-preview')),
          );
          await t.runAsync(() async {
            final screenshot = await boundary.toImage(pixelRatio: 2);
            final bytes = await screenshot.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final file = File('build/four-tabs-preview/tab-$index.png');
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
            screenshot.dispose();
          });
          final action = find.text(
            index == 1
                ? 'Tìm quán cà phê'
                : index == 2
                ? 'Khám phá tòa nhà'
                : 'Khám phá bản đồ',
          );
          await t.ensureVisible(action);
          await t.pumpAndSettle();
          await t.tap(action);
          await t.pumpAndSettle();
          if (index == 1) {
            expect(sent, 'Có quán cà phê nào không?');
            expect(find.text('Kết quả kiểm thử'), findsOneWidget);
            expect(find.text('Bạn muốn khám phá gì?'), findsNothing);
          } else {
            expect(explored, 1);
          }
        }
        expect(t.takeException(), isNull);
      });
    }
  }
}
