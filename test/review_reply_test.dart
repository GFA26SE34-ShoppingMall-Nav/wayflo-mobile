import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_reviews_section.dart';
import 'package:wayflo_mobile/features/reviews/presentation/review_reply.dart';

void main() {
  for (final store in [false, true]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'reply identity, date and earlier-version note fit 320px store=$store text=$scale',
        (tester) async {
          tester.view.physicalSize = const Size(320, 740);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(
            MaterialApp(
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: BuildingReviewTile(
                    review: BuildingReview(
                      name: 'Đỗ Minh Quân',
                      initials: 'ĐM',
                      dateLabel: '31/10/2026',
                      stars: 3,
                      comment:
                          'Không gian đẹp nhưng nhà vệ sinh tầng 2 buổi tối hơi chậm dọn.',
                      replyBy: store ? 'STORE' : 'MALL',
                      replyDateLabel: '01/11/2026',
                      replyContent:
                          'Xin lỗi anh về trải nghiệm này, chúng tôi đã tăng ca dọn vệ sinh buổi tối ở tầng 2.',
                      replyToEarlierVersion: true,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.byType(ReviewReply), findsOneWidget);
          expect(find.text(store ? 'Cửa hàng' : 'Ban quản lý'), findsOneWidget);
          expect(find.text('01/11/2026'), findsOneWidget);
          expect(
            find.byIcon(
              store ? Icons.storefront_outlined : Icons.apartment_rounded,
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(
            find.text('Phản hồi này dành cho phiên bản đánh giá trước.'),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
