import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/api_error_response_mapper.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/profile/data/models/user_account_model.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';

class StaffShift {
  const StaffShift({
    required this.id,
    required this.buildingId,
    required this.staffId,
    required this.type,
    required this.start,
    required this.end,
    required this.status,
    this.notes = '',
  });
  final String id, buildingId, staffId, type, status, notes;
  final DateTime start, end;
  factory StaffShift.fromJson(Map<String, dynamic> j) => StaffShift(
    id: j['shiftId'] as String,
    buildingId: j['buildingId'] as String,
    staffId: j['staffId'] as String,
    type: j['shiftName'] as String,
    start: DateTime.parse(j['startTime'] as String).toLocal(),
    end: DateTime.parse(j['endTime'] as String).toLocal(),
    status: j['status'] as String,
    notes: j['notes']?.toString() ?? '',
  );
  String get title => switch (type) {
    'MORNING' => 'Ca sáng',
    'AFTERNOON' => 'Ca chiều',
    'NIGHT' => 'Ca đêm',
    'FULL_DAY' => 'Ca cả ngày',
    _ => 'Ca trực',
  };
  String get statusLabel => switch (status) {
    'SCHEDULED' => 'Sắp bắt đầu',
    'IN_PROGRESS' => 'Đang trực',
    'COMPLETED' => wasAutoCompleted ? 'Hệ thống đóng' : 'Đã hoàn thành',
    'CANCELLED' => 'Đã hủy',
    'NO_SHOW' => 'Vắng mặt',
    _ => 'Chưa xác định',
  };
  bool get canStart => status == 'SCHEDULED';
  // The current API records automation in notes, not a dedicated flag.
  bool get wasAutoCompleted =>
      status == 'COMPLETED' && notes.contains('[Tự kết thúc lúc ');
  String get displayNotes =>
      notes.replaceAll(RegExp(r'\[Tự kết thúc lúc [^\]]*\]'), '').trim();
  bool get canComplete => status == 'IN_PROGRESS';
  bool isToday(DateTime now) =>
      start.isBefore(DateTime(now.year, now.month, now.day + 1)) &&
      end.isAfter(DateTime(now.year, now.month, now.day));
}

class StaffHandover {
  const StaffHandover({
    required this.id,
    required this.outgoingId,
    required this.incomingId,
    required this.time,
    required this.status,
    this.notes = '',
    this.reason = '',
  });
  final String id, outgoingId, incomingId, status, notes, reason;
  final DateTime time;
  factory StaffHandover.fromJson(Map<String, dynamic> j) => StaffHandover(
    id: j['handoverId'] as String,
    outgoingId: j['outgoingShiftId'] as String,
    incomingId: j['incomingShiftId'] as String,
    time: DateTime.parse(j['handoverTime'] as String).toLocal(),
    status: j['status'] as String,
    notes: j['handoverNotes']?.toString() ?? '',
    reason: j['rejectionReason']?.toString() ?? '',
  );
  String get statusLabel => switch (status) {
    'PENDING' => 'Chờ phản hồi',
    'ACCEPTED' => 'Đã chấp nhận',
    'REJECTED' => 'Không đồng ý',
    _ => 'Chưa xác định',
  };
}

abstract class StaffSource {
  Future<UserAccount> account();
  Future<BuildingModel> building(String id);
  Future<List<StaffShift>> shifts(String buildingId, {String? staffId});
  Future<StaffShift> detail(
    String id, {
    required String buildingId,
    required String staffId,
  }) async {
    final items = await shifts(buildingId, staffId: staffId);
    final current = items.where((s) => s.id == id).firstOrNull;
    if (current == null) {
      throw const StaffApiException('Ca không còn được phân công cho bạn.');
    }
    return current;
  }

  Future<StaffHandover?> handover(String shiftId, {required bool incoming});
  Future<void> start(String id);
  Future<void> complete(String id);
  Future<void> createHandover(String id, String incomingId, String notes);
  Future<void> respond(String id, {required bool accept, String? reason});
}

class StaffApiException implements Exception {
  const StaffApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ApiStaffSource implements StaffSource {
  ApiStaffSource(this.dio);
  final Dio dio;
  Future<Object?> _request(
    String path, {
    String method = 'GET',
    Object? data,
    Map<String, dynamic>? query,
  }) async {
    try {
      final r = await dio.request<Object?>(
        path,
        data: data,
        queryParameters: query,
        options: Options(method: method),
      );
      final body = ApiResponseDecoder.tryDecodeMap(r.data);
      if (body?['success'] != true) {
        throw const StaffApiException(
          'Phản hồi máy chủ không hợp lệ. Vui lòng thử lại.',
        );
      }
      return body!['data'];
    } on DioException catch (e) {
      final decoded = ApiResponseDecoder.tryDecodeMap(e.response?.data);
      final failure = decoded?['error'];
      final code = failure is Map ? failure['code'] : null;
      if (code == 'FEATURE_NOT_IN_PACKAGE' ||
          code == 'QUOTA_EXCEEDED' ||
          code == 'TENANT_SUSPENDED' ||
          code == 'RESOURCE_NOT_FOUND' ||
          code == 'BUSINESS_RULE_VIOLATION' ||
          code == 'VALIDATION_FAILED') {
        throw StaffApiException(
          ApiErrorResponseMapper.toException(
            e.response?.data,
            statusCode: e.response?.statusCode,
          ).message,
        );
      }
      if (e.response?.statusCode == 403) {
        final body = ApiResponseDecoder.tryDecodeMap(e.response?.data);
        final error = body?['error'];
        if (error is Map && error['code'] == 'PASSWORD_CHANGE_REQUIRED') {
          throw const StaffApiException(
            'Phiên đăng nhập vẫn yêu cầu đổi mật khẩu. Nếu đã đổi, hãy đăng xuất và đăng nhập lại bằng mật khẩu mới.',
          );
        }
        throw const StaffApiException(
          'Tài khoản chưa có quyền cho thao tác này. Liên hệ quản lý.',
        );
      }
      if (e.response?.statusCode == 401) {
        throw const StaffApiException(
          'Phiên đăng nhập không hợp lệ. Vui lòng đăng nhập lại.',
        );
      }
      throw const StaffApiException(
        'Chưa kết nối được máy chủ hoặc thao tác bị từ chối. Vui lòng thử lại.',
      );
    }
  }

  @override
  Future<UserAccount> account() async => UserAccountModel.fromJson(
    Map<String, dynamic>.from(await _request('/api/v1/accounts/me') as Map),
  );
  @override
  Future<BuildingModel> building(String id) async => BuildingModel.fromJson(
    Map<String, dynamic>.from(await _request('/api/v1/buildings/$id') as Map),
  );
  @override
  Future<StaffShift> detail(
    String id, {
    required String buildingId,
    required String staffId,
  }) async {
    final current = StaffShift.fromJson(
      Map<String, dynamic>.from(
        await _request('/api/v1/shifts/${Uri.encodeComponent(id)}') as Map,
      ),
    );
    if (current.id != id ||
        current.buildingId != buildingId ||
        current.staffId != staffId) {
      throw const StaffApiException(
        'Ca không thuộc tòa nhà và tài khoản đang được phân công.',
      );
    }
    return current;
  }

  @override
  Future<List<StaffShift>> shifts(String buildingId, {String? staffId}) async {
    final data = await _request(
      '/api/v1/buildings/$buildingId/shifts',
      query: {'staffId': ?staffId},
    );
    return (data as List)
        .map((j) => StaffShift.fromJson(Map<String, dynamic>.from(j as Map)))
        .where(
          (s) =>
              s.buildingId == buildingId &&
              (staffId == null || s.staffId == staffId),
        )
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));
  }

  @override
  Future<StaffHandover?> handover(
    String shiftId, {
    required bool incoming,
  }) async {
    final path =
        '/api/v1/shifts/${Uri.encodeComponent(shiftId)}/handovers/${incoming ? 'incoming' : 'outgoing'}';
    try {
      final r = await dio.get<Object?>(path);
      final body = ApiResponseDecoder.tryDecodeMap(r.data);
      if (body?['success'] != true) {
        throw const StaffApiException('Chưa tải được biên bản bàn giao.');
      }
      if (body!['data'] == null) return null;
      final handover = StaffHandover.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
      if ((incoming ? handover.incomingId : handover.outgoingId) != shiftId) {
        throw const StaffApiException(
          'Biên bản không thuộc ca đã chọn. Vui lòng thử lại.',
        );
      }
      return handover;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw const StaffApiException(
        'Chưa tải được bàn giao. Kiểm tra kết nối hoặc quyền truy cập rồi thử lại.',
      );
    }
  }

  @override
  Future<void> start(String id) async {
    await _request(
      '/api/v1/shifts/${Uri.encodeComponent(id)}/start',
      method: 'POST',
    );
  }

  @override
  Future<void> complete(String id) async {
    await _request(
      '/api/v1/shifts/${Uri.encodeComponent(id)}/complete',
      method: 'POST',
    );
  }

  @override
  Future<void> createHandover(
    String id,
    String incomingId,
    String notes,
  ) async {
    await _request(
      '/api/v1/shifts/${Uri.encodeComponent(id)}/handovers',
      method: 'POST',
      data: {'incomingShiftId': incomingId, 'handoverNotes': notes},
    );
  }

  @override
  Future<void> respond(
    String id, {
    required bool accept,
    String? reason,
  }) async {
    await _request(
      '/api/v1/handovers/${Uri.encodeComponent(id)}/status',
      method: 'PATCH',
      data: {
        'action': accept ? 'ACCEPT' : 'DISPUTE',
        if (!accept) 'rejectionReason': reason,
      },
    );
  }
}
