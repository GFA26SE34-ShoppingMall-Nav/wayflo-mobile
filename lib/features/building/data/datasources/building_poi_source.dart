import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/data/models/poi_metadata.dart';

class BuildingPoi {
  const BuildingPoi({
    required this.id,
    required this.name,
    required this.floorId,
    this.spaceId,
    this.categoryId,
    this.spaceName = '',
    this.description = '',
    this.status = 'PENDING_REVIEW',
    this.placed = false,
    this.googleMapsUrl = '',
    this.openingHours = const {},
    this.metadata = const PoiMetadata(),
  });
  final String id, name, floorId, spaceName, description, status, googleMapsUrl;
  final String? spaceId, categoryId;
  final bool placed;
  final PoiMetadata metadata;
  final Map<String, List<List<String>>> openingHours;
  factory BuildingPoi.fromJson(Map<String, dynamic> j) {
    final detail = PoiDetail.fromJson(j);
    final id = j['poiId']?.toString() ?? '';
    final name = j['poiName']?.toString() ?? '';
    if (id.isEmpty || name.trim().isEmpty) {
      throw const PoiApiException('Dữ liệu POI không hợp lệ.');
    }
    return BuildingPoi(
      id: id,
      name: name,
      floorId: j['floorId']?.toString() ?? '',
      spaceId: j['spaceId']?.toString(),
      categoryId: j['categoryId']?.toString(),
      spaceName: j['spaceName']?.toString() ?? '',
      description: j['description']?.toString() ?? '',
      status: j['displayStatus']?.toString() ?? 'PENDING_REVIEW',
      placed: j['placed'] == true,
      googleMapsUrl: j['googleMapsUrl']?.toString() ?? '',
      openingHours: detail.openingHours,
      metadata: PoiMetadata.fromJson(j),
    );
  }
  String get statusLabel => switch (status) {
    'VISIBLE' => 'Đang hiển thị',
    'HIDDEN' => 'Đã ẩn',
    'PENDING_REVIEW' => 'Chờ xét duyệt',
    _ => 'Chưa xác định',
  };
  List<List<String>>? hoursOn(int day) => PoiDetail(
    poiId: id,
    name: name,
    floorId: floorId,
    openingHours: openingHours,
  ).hoursOn(day);
}

class PoiOption {
  const PoiOption(this.id, this.name);
  final String id, name;
}

class BuildingPoiPage {
  const BuildingPoiPage(this.items, this.hasMore, this.total);
  final List<BuildingPoi> items;
  final bool hasMore;
  final int total;
}

class PoiApiException implements Exception {
  const PoiApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract class BuildingPoiSource {
  Future<BuildingPoiPage> list(
    String buildingId, {
    int page = 0,
    int size = 20,
    String keyword = '',
    String? floorId,
    String? categoryId,
    String? status,
  });
  Future<List<PoiOption>> floors(String buildingId);
  Future<List<PoiOption>> categories();
  Future<BuildingPoi> detail(String buildingId, String poiId);
  Future<BuildingPoi> update(
    String buildingId,
    String poiId,
    Map<String, dynamic> changes,
  );
  Future<BuildingPoi> setStatus(String buildingId, String poiId, String status);
}

class ApiBuildingPoiSource implements BuildingPoiSource {
  const ApiBuildingPoiSource.visitor(this.dio) : _visitor = true;
  const ApiBuildingPoiSource.staff(this.dio) : _visitor = false;
  final Dio dio;
  final bool _visitor;
  String _path(String buildingId, [String suffix = '']) =>
      '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/pois$suffix';

  Future<Object?> _request(
    String path, {
    String method = 'GET',
    Object? data,
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await dio.request<Object?>(
        path,
        data: data,
        queryParameters: query,
        options: Options(method: method),
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      if (body?['success'] != true) {
        throw const PoiApiException(
          'Phản hồi máy chủ không hợp lệ. Vui lòng tải lại.',
        );
      }
      return body!['data'];
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 401) {
        throw const PoiApiException(
          'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
        );
      }
      if (code == 403) {
        throw const PoiApiException(
          'Tài khoản chưa có quyền thao tác POI này. Liên hệ quản lý.',
        );
      }
      if (code == 404) {
        throw const PoiApiException(
          'POI hoặc tòa nhà không còn tồn tại. Vui lòng tải lại danh sách.',
        );
      }
      if (code == null) {
        throw const PoiApiException(
          'Chưa kết nối được máy chủ. Kiểm tra mạng rồi thử lại.',
        );
      }
      final body = ApiResponseDecoder.tryDecodeMap(e.response?.data);
      final error = body?['error'];
      final errorCode = error is Map ? error['code']?.toString() : null;
      if (errorCode == 'TENANT_SUSPENDED') {
        throw const PoiApiException(
          'Tổ chức chưa hoạt động. Liên hệ quản lý trước khi cập nhật POI.',
        );
      }
      if (errorCode == 'BUSINESS_RULE_VIOLATION') {
        throw const PoiApiException(
          'POI chưa đáp ứng điều kiện cập nhật. Muốn hiển thị, POI phải được gắn vào space trên bản đồ.',
        );
      }
      throw const PoiApiException(
        'Máy chủ chưa thực hiện được thao tác. Nội dung được giữ lại để bạn thử lại.',
      );
    }
  }

  @override
  Future<BuildingPoiPage> list(
    String buildingId, {
    int page = 0,
    int size = 20,
    String keyword = '',
    String? floorId,
    String? categoryId,
    String? status,
  }) async {
    final data = await _request(
      _path(buildingId),
      query: {
        'page': page,
        'size': size,
        if (keyword.trim().isNotEmpty) 'keyword': keyword.trim(),
        'floorId': ?floorId,
        'categoryId': ?categoryId,
        if (!_visitor) 'displayStatus': ?status,
      },
    );
    if (data is! Map || data['content'] is! List) {
      throw const PoiApiException('Danh sách POI không đúng định dạng.');
    }
    final items = (data['content'] as List).map((j) {
      if (j is! Map) throw const PoiApiException('Dữ liệu POI không hợp lệ.');
      return BuildingPoi.fromJson(Map<String, dynamic>.from(j));
    }).toList();
    return BuildingPoiPage(
      items,
      data['last'] == false,
      (data['totalElements'] as num?)?.toInt() ?? items.length,
    );
  }

  @override
  Future<List<PoiOption>> floors(String buildingId) async {
    final data = await _request(
      '/api/v1/buildings/${Uri.encodeComponent(buildingId)}/map',
    );
    if (data is! Map || data['floors'] is! List) {
      throw const PoiApiException('Chưa đọc được tên tầng từ bản đồ xuất bản.');
    }
    return (data['floors'] as List)
        .whereType<Map>()
        .map((j) => MapFloor.fromJson(Map<String, dynamic>.from(j)))
        .where((f) => f.floorId.isNotEmpty)
        .map((f) => PoiOption(f.floorId, f.title))
        .toList();
  }

  @override
  Future<List<PoiOption>> categories() async {
    final data = await _request('/api/v1/poi-categories');
    if (data is! List) throw const PoiApiException('Chưa đọc được danh mục.');
    return data
        .whereType<Map>()
        .where((j) => j['categoryId'] != null && j['name'] != null)
        .map((j) => PoiOption(j['categoryId'].toString(), j['name'].toString()))
        .toList();
  }

  void _requireStaff() {
    if (_visitor) {
      throw const PoiApiException(
        'Visitor chỉ được xem POI, không được cập nhật.',
      );
    }
  }

  BuildingPoi _readPoi(Object? data, String id) {
    if (data is! Map) {
      throw const PoiApiException('Phản hồi chi tiết POI không hợp lệ.');
    }
    final poi = BuildingPoi.fromJson(Map<String, dynamic>.from(data));
    if (poi.id != id) {
      throw const PoiApiException(
        'Phản hồi không thuộc POI đã chọn. Vui lòng tải lại.',
      );
    }
    return poi;
  }

  @override
  Future<BuildingPoi> detail(String buildingId, String poiId) async {
    return _readPoi(
      await _request(_path(buildingId, '/${Uri.encodeComponent(poiId)}')),
      poiId,
    );
  }

  @override
  Future<BuildingPoi> update(
    String buildingId,
    String poiId,
    Map<String, dynamic> changes,
  ) async {
    _requireStaff();
    const allowed = {'poiName', 'description', 'openingHours', 'googleMapsUrl'};
    if (changes.keys.any((key) => !allowed.contains(key))) {
      throw const PoiApiException(
        'Trường cập nhật không được hỗ trợ trong màn này.',
      );
    }
    return _readPoi(
      await _request(
        _path(buildingId, '/${Uri.encodeComponent(poiId)}'),
        method: 'PATCH',
        data: changes,
      ),
      poiId,
    );
  }

  @override
  Future<BuildingPoi> setStatus(
    String buildingId,
    String poiId,
    String status,
  ) async {
    _requireStaff();
    if (!{'VISIBLE', 'HIDDEN', 'PENDING_REVIEW'}.contains(status)) {
      throw const PoiApiException('Trạng thái không hợp lệ.');
    }
    return _readPoi(
      await _request(
        _path(buildingId, '/${Uri.encodeComponent(poiId)}/display-status'),
        method: 'PATCH',
        data: {'displayStatus': status},
      ),
      poiId,
    );
  }
}
