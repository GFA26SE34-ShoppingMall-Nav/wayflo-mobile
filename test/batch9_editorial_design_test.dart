import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_offer.dart';
import 'package:wayflo_mobile/features/visitor/presentation/offer_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_discovery_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_event_details_page.dart';
import 'package:wayflo_mobile/features/promotions/presentation/poi_promotions_section.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';

const offer = VisitorOffer(
  id: 'o',
  title: 'Mua 1 tặng 1 Frappuccino',
  description: 'Áp dụng mỗi ngày trong khung giờ công bố.',
  merchantName: 'Starbucks',
  buildingName: 'Vincom Grand Park',
  terms: '14:00–17:00. Không áp dụng cùng ưu đãi khác.',
  buildingId: 'b',
  poiId: 'p',
  floorName: 'Tầng 1',
  validityLabel: '30/10–05/11/2026',
  isOngoing: true,
);
const event = VisitorEvent(
  id: 'e',
  title: 'Đêm nhạc tại trung tâm',
  buildingId: 'b',
  poiId: 'p',
  building: 'Vincom Grand Park',
  location: 'Sảnh Atrium · Tầng G',
  schedule: '18:00–21:00 · 30/10/2026',
  description: 'Thưởng thức âm nhạc và khám phá các hoạt động tại trung tâm.',
  isOngoing: true,
  icon: Icons.event_outlined,
);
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
  for (final config in [
    (const Size(393, 852), 1.0),
    (const Size(320, 640), 2.0),
    (const Size(740, 360), 1.0),
  ]) {
    for (final name in [
      'offers',
      'offer-detail',
      'building-offers',
      'events',
      'event-detail',
    ]) {
      testWidgets('Batch9 $name fits ${config.$1} at ${config.$2}', (t) async {
        if (name == 'offer-detail') {
          final dio = AppDependencies.dioClient.dio;
          final analytics = InterceptorsWrapper(
            onRequest: (request, handler) {
              if (request.path.endsWith('/views')) {
                handler.resolve(
                  Response<void>(requestOptions: request, statusCode: 204),
                );
              } else {
                handler.next(request);
              }
            },
          );
          dio.interceptors.insert(0, analytics);
          addTearDown(() => dio.interceptors.remove(analytics));
        }
        t.view.physicalSize = config.$1;
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        final page = switch (name) {
          'offers' => Scaffold(
            body: VisitorOffersPage(onExplore: () {}, offers: const [offer]),
          ),
          'offer-detail' => const OfferDetailPage(offer: offer),
          'events' => const VisitorEventsPage(events: [event]),
          'building-offers' => const PromotionListPage(
            items: [
              StorePromotion(
                id: 'o',
                title: 'Mua 1 tặng 1',
                description: 'Điều kiện công bố',
                poiId: 'p',
                buildingId: 'b',
                phase: 'ONGOING',
                poiName: 'Starbucks',
                buildingName: 'Vincom Grand Park',
              ),
            ],
            poiName: 'Vincom Grand Park',
            buildingMode: true,
          ),
          _ => const VisitorEventDetailsPage(event: event),
        };
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(config.$2)),
              child: child!,
            ),
            home: RepaintBoundary(key: const ValueKey('preview'), child: page),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        if (config.$1.width == 393) {
          final boundary = t.renderObject<RenderRepaintBoundary>(
            find.byKey(const ValueKey('preview')),
          );
          await t.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            await File(
              'build/batch9-$name.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
      });
    }
  }
  testWidgets('offers search matches building without a building dropdown', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VisitorOffersPage(
            onExplore: () {},
            offers: const [
              offer,
              VisitorOffer(
                id: 'other',
                title: 'Other mall offer',
                description: '',
                merchantName: 'Shop',
                buildingName: 'Giga Mall',
                terms: '',
                buildingId: 'other',
              ),
            ],
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    expect(find.byTooltip('Tải lại ưu đãi'), findsNothing);
    await t.enterText(find.byType(TextField), 'Vincom Grand Park');
    await t.pumpAndSettle();
    expect(find.text('Other mall offer'), findsNothing);
    expect(find.text(offer.title), findsOneWidget);
  });
}
