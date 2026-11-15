import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_offer.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_discovery_pages.dart';
import 'package:wayflo_mobile/features/visitor/presentation/offer_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_preview_settings_page.dart';
import 'support/fake_notification_source.dart';

void main() {
  test('Every demo offer has details and an explicit demo flag', () {
    expect(visitorDemoOffers.length, 4);
    expect(visitorDemoOffers.map((offer) => offer.id).toSet().length, 4);
    for (final offer in visitorDemoOffers) {
      expect(offer.isDemo, isTrue);
      expect(offer.terms, isNotEmpty);
      expect(offer.benefitLabel, isNotEmpty);
    }
  });

  testWidgets('Offer fixture is opt-in and opens without redemption', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VisitorOffersPage(onExplore: () {}, offers: visitorDemoOffers),
        ),
      ),
    );
    await tester.scrollUntilVisible(
      find.text(visitorDemoOffers.first.title),
      180,
      scrollable: find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(visitorDemoOffers.first.title));
    await tester.pumpAndSettle();
    expect(find.byType(OfferDetailPage), findsOneWidget);
    expect(
      find.textContaining('không thể sử dụng tại cửa hàng'),
      findsOneWidget,
    );
    expect(find.text('Đổi ưu đãi'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final notifications in [false, true]) {
    testWidgets(
      'Preview settings fit narrow phones, notifications=$notifications',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            home: VisitorPreviewSettingsPage(
              notifications: notifications,
              notificationSource: FakeNotificationSource(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byType(Switch),
          notifications ? findsNWidgets(3) : findsNothing,
        );
        expect(
          find.text('Chưa hỗ trợ'),
          notifications ? findsNothing : findsWidgets,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }
}
