import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_source.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/start_point_remote_data_source.dart';
import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';
import 'package:wayflo_mobile/features/reviews/data/review_source.dart';

Dio apiDio(
  Object? Function(RequestOptions) response,
  List<RequestOptions> calls,
) => Dio()
  ..interceptors.add(
    InterceptorsWrapper(
      onRequest: (request, handler) {
        calls.add(request);
        handler.resolve(
          Response<Object?>(
            requestOptions: request,
            data: {'success': true, 'data': response(request)},
          ),
        );
      },
    ),
  );

void main() {
  test(
    'building reviews use mall-only endpoint, global summary and pagination',
    () async {
      final calls = <RequestOptions>[];
      final source = ApiReviewSource(
        apiDio(
          (request) => request.path.endsWith('/summary')
              ? {
                  'ratingAvg': 4.5,
                  'ratingCount': 2,
                  'myReview': {
                    'reviewId': 'mine',
                    'rating': 5,
                    'content': 'My mall review',
                    'author': {'displayName': 'Me'},
                  },
                }
              : {
                  'content': [
                    {
                      'reviewId': 'r${request.queryParameters['page']}',
                      'author': {'displayName': 'Lan'},
                      'rating': 4,
                      'content': 'Good service',
                      'reply': {'content': 'Thank you', 'by': 'MALL'},
                    },
                  ],
                  'totalElements': 2,
                  'last': request.queryParameters['page'] == 1,
                },
          calls,
        ),
      );
      final feed = await source.buildingReviews('b1');
      expect(
        calls.map((c) => c.path),
        containsAll([
          '/api/v1/buildings/b1/reviews',
          '/api/v1/buildings/b1/reviews/summary',
        ]),
      );
      expect(calls.any((c) => c.path.contains('poi-reviews')), false);
      expect(feed.count, 2);
      expect(feed.average, 4.5);
      expect(feed.items.single.poiName, isNull);
      expect(feed.myReview?.id, 'mine');
      expect(feed.items.single.name, 'Lan');
      expect(feed.items.single.comment, 'Good service');
      expect(feed.items.single.replyContent, 'Thank you');
      final next = await feed.loadNext!();
      expect(calls.last.queryParameters['page'], 1);
      expect(next.loadNext, isNull);
      await source.poiReviews('b1', 'p1');
      expect(calls.last.path, '/api/v1/buildings/b1/pois/p1/reviews');
    },
  );

  test('incident source sends backend multipart contract', () async {
    final calls = <RequestOptions>[];
    final source = ApiIncidentSource(
      apiDio((_) => {'incidentReportId': 'r1'}, calls),
    );
    final result = await source.create(
      'b1',
      IncidentCreateInput(
        category: 'MAP_WRONG',
        description: 'Sai vị trí',
        poiId: 'p1',
        photos: [
          Uint8List.fromList([1, 2, 3]),
        ],
      ),
    );
    expect(result['incidentReportId'], 'r1');
    expect(calls.single.path, '/api/v1/buildings/b1/incident-reports');
    expect(calls.single.method, 'POST');
    final form = calls.single.data as FormData;
    expect(
      form.fields.any(
        (field) => field.key == 'category' && field.value == 'MAP_WRONG',
      ),
      true,
    );
    expect(
      form.fields.any((field) => field.key == 'poiId' && field.value == 'p1'),
      true,
    );
    expect(form.files, hasLength(1));
  });

  test(
    'staff incident source uses list, detail, accept and resolve contracts',
    () async {
      final calls = <RequestOptions>[];
      final source = ApiIncidentSource(
        apiDio(
          (request) =>
              request.method == 'GET' &&
                  request.path.endsWith('/incident-reports')
              ? {
                  'content': [
                    {'incidentReportId': 'r1'},
                  ],
                }
              : {'incidentReportId': 'r1'},
          calls,
        ),
      );
      expect(
        await source.staffReports(
          'b 1',
          status: 'SUBMITTED',
          category: 'MAP_WRONG',
          mine: true,
          page: 1,
          size: 8,
        ),
        hasLength(1),
      );
      await source.staffDetail('b 1', 'r/1');
      await source.accept('b 1', 'r/1');
      await source.resolve('b 1', 'r/1', note: 'Đã xử lý');
      expect(calls[0].path, '/api/v1/buildings/b%201/incident-reports');
      expect(calls[0].queryParameters, {
        'status': 'SUBMITTED',
        'category': 'MAP_WRONG',
        'mine': true,
        'page': 1,
        'size': 8,
      });
      expect(calls[1].path, '/api/v1/buildings/b%201/incident-reports/r%2F1');
      expect(calls[1].method, 'GET');
      expect(
        calls[2].path,
        '/api/v1/buildings/b%201/incident-reports/r%2F1/accept',
      );
      expect(calls[2].method, 'POST');
      expect(
        calls[3].path,
        '/api/v1/buildings/b%201/incident-reports/r%2F1/resolve',
      );
      expect(calls[3].data, {'note': 'Đã xử lý'});
    },
  );

  test('review source reads real review page', () async {
    final calls = <RequestOptions>[];
    final source = ApiReviewSource(
      apiDio(
        (_) => {
          'content': [
            {
              'reviewId': 'r1',
              'rating': 5,
              'content': 'Rất tốt',
              'author': {
                'displayName': 'Minh Anh',
                'avatarUrl': 'https://example.com/avatar.jpg',
              },
              'photos': [
                {'photoId': 'ph1', 'url': 'https://example.com/a.jpg'},
              ],
              'createdAt': DateTime.now().toIso8601String(),
            },
          ],
        },
        calls,
      ),
    );
    final reviews = await source.poiReviews('b1', 'p1');
    expect(reviews.isMock, false);
    expect(reviews.items.single.name, 'Minh Anh');
    expect(reviews.items.single.avatarUrl, 'https://example.com/avatar.jpg');
    expect(reviews.items.single.stars, 5);
    expect(calls.single.path, '/api/v1/buildings/b1/pois/p1/reviews');
  });

  test('review source opens one review from a notification', () async {
    final calls = <RequestOptions>[];
    final source = ApiReviewSource(
      apiDio((_) => {'reviewId': 'r/1', 'rating': 4}, calls),
    );
    final review = await source.detail('r/1');
    expect(review['rating'], 4);
    expect(calls.single.path, '/api/v1/reviews/r%2F1');
  });

  test('review source loads the current visitor review summary', () async {
    final calls = <RequestOptions>[];
    final source = ApiReviewSource(
      apiDio(
        (_) => {
          'ratingAvg': 4.5,
          'ratingCount': 12,
          'myReview': {'reviewId': 'mine-1', 'rating': 5},
        },
        calls,
      ),
    );
    final summary = await source.poiSummary('b 1', 'p/1');
    expect((summary['myReview'] as Map)['reviewId'], 'mine-1');
    expect(
      calls.single.path,
      '/api/v1/buildings/b%201/pois/p%2F1/reviews/summary',
    );
  });

  test(
    'notification source uses inbox, read and preference contracts',
    () async {
      final calls = <RequestOptions>[];
      final source = ApiNotificationSource(
        apiDio((request) {
          if (request.path.endsWith('/notification-preferences')) {
            return [
              {'type': 'EVENT', 'enabled': true},
            ];
          }
          if (request.path.endsWith('/notifications')) {
            return {
              'content': [
                {
                  'notificationId': 'n1',
                  'type': 'EVENT',
                  'title': 'Sự kiện',
                  'body': 'Bắt đầu lúc 18:00',
                  'read': false,
                },
              ],
            };
          }
          if (request.path.endsWith('/notifications/unread-count')) {
            return {'unreadCount': 3};
          }
          return null;
        }, calls),
      );
      expect((await source.inbox()).single.id, 'n1');
      expect(await source.unreadCount(), 3);
      expect((await source.preferences())['EVENT'], true);
      await source.markRead('n1');
      expect(calls.last.path, '/api/v1/accounts/me/notifications/n1/read');
      await source.markAllRead();
      expect(calls.last.path, '/api/v1/accounts/me/notifications/read-all');
    },
  );

  test(
    'start point source resolves scanned code through APP channel',
    () async {
      final calls = <RequestOptions>[];
      final source = StartPointRemoteDataSource(
        apiDio(
          (_) => {
            'code': 'ABC',
            'buildingId': 'b1',
            'buildingName': 'WayFlo Mall',
            'floorId': 'f1',
            'floorName': 'Ground Floor',
            'x': 12.5,
            'y': 20.0,
            'label': 'Sảnh chính',
          },
          calls,
        ),
      );
      final point = await source.resolve('ABC');
      expect(point.label, 'Sảnh chính');
      expect(calls.single.path, '/api/v1/start-points/ABC');
      expect(calls.single.queryParameters['channel'], 'APP');
    },
  );
}
