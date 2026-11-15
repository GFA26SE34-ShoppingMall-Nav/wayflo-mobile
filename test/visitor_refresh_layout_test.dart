import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_offer.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_discovery_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/offer_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/poi_search_page.dart';

void main() {
  setUpAll(() async {
    final geist = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      geist.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await geist.load();
    final font = FontLoader('VisitorPreview')
      ..addFont(
        Future.value(
          ByteData.sublistView(
            File('C:/Windows/Fonts/arial.ttf').readAsBytesSync(),
          ),
        ),
      );
    await font.load();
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
    await icons.load();
  });
  final pages = <String, Widget Function()>{
    'poi-detail': () => const VisitorPoiDetailPage(
      poi: VisitorPoi(
        id: 'test-poi',
        name: 'Địa điểm kiểm thử',
        buildingName: 'Tòa nhà kiểm thử',
        floorName: 'Tầng 1',
        description: 'Thông tin từ tòa nhà.',
      ),
    ),
    'offers': () => VisitorOffersPage(onExplore: () {}),
    'offer-detail': () => OfferDetailPage(offer: visitorDemoOffers.first),
    'events': () => const VisitorEventsPage(),
    'assistant': () => const VisitorAssistantPage(),
    'search-results': () => PoiSearchPage(
      initialQuery: 'cà phê',
      loader: (_, _) async => const VisitorPoiPage([
        VisitorPoi(
          id: 'test-result',
          name: 'Địa điểm kiểm thử',
          buildingName: 'Tòa nhà kiểm thử',
          floorName: 'Tầng 1',
        ),
      ], false),
    ),
  };
  for (final entry in pages.entries) {
    for (final large in [false, true]) {
      testWidgets(
        '${entry.key} fits ${large ? 'small screen with large text' : '390px'}',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = large
              ? const Size(320, 640)
              : const Size(390, 844);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(fontFamily: 'VisitorPreview'),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
                child: child!,
              ),
              home: Scaffold(
                body: RepaintBoundary(
                  key: const ValueKey('visitor-preview'),
                  child: entry.value(),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (!large && const bool.fromEnvironment('VISITOR_PREVIEWS')) {
            await tester.runAsync(() async {
              final context = tester.element(
                find.byKey(const ValueKey('visitor-preview')),
              );
              for (final image in tester.widgetList<Image>(
                find.byType(Image),
              )) {
                if (image.image is AssetImage) {
                  await precacheImage(image.image, context);
                }
              }
            });
            await tester.pumpAndSettle();
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('visitor-preview')),
            );
            await tester.runAsync(() async {
              final frame = await boundary.toImage(pixelRatio: 2);
              final bytes = await frame.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final output = File(
                'build/visitor-refresh-preview/${entry.key}.png',
              );
              await output.parent.create(recursive: true);
              await output.writeAsBytes(bytes!.buffer.asUint8List());
              frame.dispose();
            });
          }
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 1));
        },
      );
    }
  }

  testWidgets('event modal keeps Close visible while its details scroll', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showVisitorEventDetails(context, visitorDemoEvents.first),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Đóng').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
