import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_reviews_section.dart';
import 'package:wayflo_mobile/features/reviews/presentation/review_reply.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'support/fake_favorites_source.dart';
import 'visitor_reviews_flow_test.dart' as fixtures;

void main() {
  const logo = 'https://example.com/mall-logo.png';
  for (final mode in ['known', 'fetch', 'missing']) {
    testWidgets('POI management reply uses building logo $mode', (t) async {
      var buildingRequests = 0;
      final dio = AppDependencies.dioClient.dio;
      final interceptor = InterceptorsWrapper(
        onRequest: (r, h) {
          if (r.path == '/api/v1/buildings/b1') {
            buildingRequests++;
            h.resolve(
              Response(
                requestOptions: r,
                data: {
                  'success': true,
                  'data': {
                    'buildingId': 'b1',
                    'buildingName': 'Mall',
                    'logoUrl': mode == 'missing' ? null : logo,
                  },
                },
              ),
            );
          } else if (r.path.endsWith('/live')) {
            h.resolve(
              Response(
                requestOptions: r,
                data: {'success': true, 'data': <Object>[]},
              ),
            );
          } else {
            h.reject(DioException(requestOptions: r));
          }
        },
      );
      dio.interceptors.insert(0, interceptor);
      addTearDown(() => dio.interceptors.remove(interceptor));
      const poi = VisitorPoi(id: 'p1', buildingId: 'b1', name: 'Phúc Long');
      await t.pumpWidget(
        MaterialApp(
          home: VisitorPoiDetailPage(
            poi: poi,
            detailLoader: (_) async => poi,
            favorites: FakeFavoritesSource(),
            building: mode == 'known'
                ? const BuildingModel(
                    id: 'b1',
                    name: 'Mall',
                    address: '',
                    latitude: null,
                    longitude: null,
                    logoUrl: logo,
                  )
                : null,
            initialReviews: const BuildingReviewCollection(
              isMock: false,
              items: [
                BuildingReview(
                  name: 'Khách',
                  initials: 'K',
                  dateLabel: '24/11/2026',
                  stars: 4,
                  comment: 'Tốt',
                  replyBy: 'MALL',
                  replyContent: 'Cảm ơn bạn',
                  replyDateLabel: '24/11/2026',
                ),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.byType(BuildingReviewsSection),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      final section = t.widget<BuildingReviewsSection>(
        find.byType(BuildingReviewsSection),
      );
      expect(section.buildingLogoUrl, mode == 'missing' ? null : logo);
      expect(
        section.storeLogoUrl,
        isNull,
        reason: 'Never substitute store identity for mall identity',
      );
      expect(buildingRequests, mode == 'known' ? 0 : 1);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('review history resolves MALL reply logo from its own building', (
    t,
  ) async {
    final dio = AppDependencies.dioClient.dio;
    var requests = 0;
    final interceptor = InterceptorsWrapper(
      onRequest: (r, h) {
        if (r.path == '/api/v1/buildings/b1') {
          requests++;
          h.resolve(
            Response(
              requestOptions: r,
              data: {
                'success': true,
                'data': {
                  'buildingId': 'b1',
                  'buildingName': 'Mall',
                  'logoUrl': logo,
                },
              },
            ),
          );
        } else {
          h.reject(DioException(requestOptions: r));
        }
      },
    );
    dio.interceptors.insert(0, interceptor);
    addTearDown(() => dio.interceptors.remove(interceptor));
    final source = fixtures.FakeReviews()
      ..detailReview = {
        ...fixtures.review,
        'reply': {
          'by': 'MALL',
          'content': 'Cảm ơn bạn',
          'repliedAt': '2026-11-24T08:00:00Z',
        },
      };
    await t.pumpWidget(
      MaterialApp(
        home: VisitorReviewDetailPage(reviewId: 'r1', source: source),
      ),
    );
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.byType(ReviewReply),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    expect(t.widget<ReviewReply>(find.byType(ReviewReply)).logoUrl, logo);
    expect(requests, 1);
    expect(t.takeException(), isNull);
  });
}
