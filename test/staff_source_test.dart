import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/staff/data/staff_source.dart';

Map<String, dynamic> shift(String id, String staff) => {
  'shiftId': id,
  'buildingId': 'b',
  'staffId': staff,
  'shiftName': 'MORNING',
  'startTime': '2026-10-10T01:00:00Z',
  'endTime': '2026-10-10T09:00:00Z',
  'status': 'SCHEDULED',
};
void main() {
  for (final code in ['PASSWORD_CHANGE_REQUIRED', 'FORBIDDEN']) {
    test(
      '403 $code has a distinct actionable message and is not retried',
      () async {
        var calls = 0;
        final dio = Dio()
          ..interceptors.add(
            InterceptorsWrapper(
              onRequest: (r, h) {
                calls++;
                h.reject(
                  DioException(
                    requestOptions: r,
                    type: DioExceptionType.badResponse,
                    response: Response(
                      requestOptions: r,
                      statusCode: 403,
                      data: {
                        'success': false,
                        'error': {'code': code},
                      },
                    ),
                  ),
                );
              },
            ),
          );
        await expectLater(
          ApiStaffSource(dio).start('a'),
          throwsA(
            isA<StaffApiException>().having(
              (e) => e.message,
              'message',
              code == 'PASSWORD_CHANGE_REQUIRED'
                  ? contains('đăng nhập lại bằng mật khẩu mới')
                  : contains('chưa có quyền'),
            ),
          ),
        );
        expect(calls, 1);
      },
    );
  }
  test('Mine uses staff filter and rejects unrelated rows', () async {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            expect(r.path, '/api/v1/buildings/b/shifts');
            expect(r.queryParameters['staffId'], 'me');
            h.resolve(
              Response(
                requestOptions: r,
                data: {
                  'success': true,
                  'data': [shift('a', 'me'), shift('x', 'other')],
                },
              ),
            );
          },
        ),
      );
    final rows = await ApiStaffSource(dio).shifts('b', staffId: 'me');
    expect(rows.map((s) => s.id), ['a']);
  });
  test('Mutations use BE endpoints and payload exactly', () async {
    final requests = <RequestOptions>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            requests.add(r);
            h.resolve(
              Response(
                requestOptions: r,
                data: {'success': true, 'data': null},
              ),
            );
          },
        ),
      );
    final source = ApiStaffSource(dio);
    await source.start('a');
    await source.complete('a');
    await source.createHandover('a', 'b', 'Notes');
    await source.respond('h', accept: false, reason: 'Missing work');
    expect(requests.map((r) => r.path), [
      '/api/v1/shifts/a/start',
      '/api/v1/shifts/a/complete',
      '/api/v1/shifts/a/handovers',
      '/api/v1/handovers/h/status',
    ]);
    expect(requests.map((r) => r.method), ['POST', 'POST', 'POST', 'PATCH']);
    expect(requests[2].data, {
      'incomingShiftId': 'b',
      'handoverNotes': 'Notes',
    });
    expect(requests[3].data, {
      'action': 'DISPUTE',
      'rejectionReason': 'Missing work',
    });
  });
  test(
    'Missing handover is empty, forbidden and timeout remain errors',
    () async {
      for (final code in [404, 403, 500]) {
        final dio = Dio()
          ..interceptors.add(
            InterceptorsWrapper(
              onRequest: (r, h) => h.reject(
                DioException(
                  requestOptions: r,
                  type: DioExceptionType.badResponse,
                  response: Response(requestOptions: r, statusCode: code),
                ),
              ),
            ),
          );
        final future = ApiStaffSource(dio).handover('a', incoming: true);
        if (code == 404) {
          expect(await future, isNull);
        } else {
          await expectLater(future, throwsA(isA<StaffApiException>()));
        }
      }
    },
  );
  test('Unrelated handover cannot be displayed as this shift', () async {
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) => h.resolve(
            Response(
              requestOptions: r,
              data: {
                'success': true,
                'data': {
                  'handoverId': 'h',
                  'incomingShiftId': 'wrong',
                  'outgoingShiftId': 'old',
                  'handoverTime': '2026-10-10T01:00:00Z',
                  'status': 'PENDING',
                },
              },
            ),
          ),
        ),
      );
    await expectLater(
      ApiStaffSource(dio).handover('a', incoming: true),
      throwsA(isA<StaffApiException>()),
    );
  });
}
