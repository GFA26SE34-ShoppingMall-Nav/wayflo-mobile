import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

Map<String, dynamic> visitMap(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

String visitClock(String? value) {
  if (value == null) return '—';
  // Preserve the venue offset, rather than converting an indoor visit to device UTC.
  final match = RegExp(r'T(\d{2}:\d{2})').firstMatch(value);
  return match?.group(1) ?? value;
}

String? visitDay(String? value, DateTime now) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})T').firstMatch(value ?? '');
  if (match == null) return null;
  final day = DateTime(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
  final diff = day.difference(DateTime(now.year, now.month, now.day)).inDays;
  final date = '${match.group(3)}/${match.group(2)}';
  return switch (diff) {
    0 => null,
    1 => 'Ngày mai ($date)',
    -1 => 'Hôm qua ($date)',
    _ => 'Ngày $date',
  };
}

class VisitStop {
  VisitStop(this.json);
  final Map<String, dynamic> json;
  String get id => json['stopId'] as String;
  String get poiId => json['poiId'] as String;
  String get title => json['title'] as String? ?? '';
  String get floor => json['floorName'] as String? ?? '';
  String get purpose => json['purpose'] as String? ?? '';
  String? get imageUrl => json['imageUrl'] as String?;
  int get minutes => (json['minutes'] as num?)?.toInt() ?? 30;
  int? get walkMinutes => (json['walkMinutes'] as num?)?.toInt();
  bool get pinned => json['pinned'] == true;
  bool get suggested => json['source'] == 'AUTO';
  bool get routeKnown => json['routeKnown'] == true;
  bool get paired => json['overlapsStage'] != null;
  String get arrive => visitClock(json['arriveAt'] as String?);
  String get leave => visitClock(json['leaveAt'] as String?);
  RouteEndpoint? get walkFrom => AssistantRouteCard.endpoint(json['walkFrom']);
  String? get walkFromLabel {
    final raw = json['walkFromLabel']?.toString().trim();
    return raw == null || raw.isEmpty ? null : raw;
  }
}

class VisitPlan {
  VisitPlan(this.json);
  final Map<String, dynamic> json;
  String get id => json['planId'] as String? ?? json['itineraryId'] as String;
  String get buildingId => json['buildingId'] as String;
  String get conversationId => json['conversationId'] as String? ?? '';
  int get version => (json['version'] as num?)?.toInt() ?? 0;
  String get status =>
      visitMap(json['progress'])['status'] as String? ?? 'DRAFT';
  bool get finished => status == 'FINISHED';
  bool get active => status == 'ACTIVE';
  bool get canUndo => json['canUndo'] == true;
  bool get hasStart => json['startKnown'] == true;
  bool get canReturn => json['canReturnToStart'] == true;
  bool get hasReturn => json['returnTo'] != null;
  bool get feasible => json['feasibility'] != 'INFEASIBLE';
  RouteMode get mode => RouteMode.fromPreference(json['mode'] as String?);
  RouteEndpoint? get returnTo => AssistantRouteCard.endpoint(json['returnTo']);
  int get walking => (json['walkMinutes'] as num?)?.toInt() ?? 0;
  int get buffer => (json['bufferMinutes'] as num?)?.toInt() ?? 0;
  int? get flex => (json['flexMinutes'] as num?)?.toInt();
  String get start => visitClock(json['startAt'] as String?);
  String? day([DateTime? now]) =>
      visitDay(json['startAt'] as String?, now ?? DateTime.now());
  String get end => visitClock(json['endAt'] as String?);
  String get returnBy => visitClock(json['returnBy'] as String?);
  String get returnAt => visitClock(json['returnAt'] as String?);
  List<VisitStop> get stops => [
    for (final raw in json['stops'] as List? ?? const [])
      if (raw is Map && raw['stopId'] is String && raw['poiId'] is String)
        VisitStop(visitMap(raw)),
  ];
  List<String> get warnings => [
    if (!hasStart && !hasReturn)
      'Chưa tính đường quay về và chặng đầu. Chọn điểm bắt đầu khi mở chỉ đường.'
    else if (!hasStart)
      'Chọn điểm bắt đầu khi mở chỉ đường. Giờ dự kiến chưa tính chặng đầu.'
    else if (!hasReturn)
      'Chưa tính đường quay về. Giờ kết thúc là giờ rời điểm cuối.',
    for (final raw in json['warnings'] as List? ?? const [])
      warningText(visitMap(raw)),
  ];
  String stopStatus(String id) =>
      visitMap(visitMap(json['progress'])['stops'])[id] as String? ?? 'PENDING';
  bool protected(VisitStop stop) =>
      {'DONE', 'SKIPPED'}.contains(stopStatus(stop.id));
  VisitStop? get next {
    for (final stop in stops) {
      if (!{'DONE', 'SKIPPED'}.contains(stopStatus(stop.id))) return stop;
    }
    return null;
  }
}

class VisitProposal {
  VisitProposal(this.json);
  final Map<String, dynamic> json;
  String get id => json['proposalId'] as String;
  bool get canApply => json['canApply'] == true;
  VisitPlan get candidate => VisitPlan(visitMap(json['plan']));
  Map<String, dynamic> get before => visitMap(json['before']);
  List<Map<String, dynamic>> get changes => [
    for (final raw in json['changes'] as List? ?? const []) visitMap(raw),
  ];
}

String warningText(Map<String, dynamic> warning) {
  final name = warning['name'] as String? ?? 'Một điểm';
  return switch (warning['code']) {
    'NO_WAY' => 'Chưa có đường hợp lệ tới $name.',
    'NO_RETURN_ROUTE' => 'Chưa có đường quay về hợp lệ.',
    'CLOSED' => '$name đóng cửa vào giờ dự kiến ghé.',
    'AFTER_CLOSE' => '$name vượt giờ đóng cửa của tòa nhà.',
    'OVER_TIME' =>
      'Vượt thời gian hoặc khoảng dự phòng ${warning['minutes'] ?? ''} phút.',
    'POI_UNAVAILABLE' => 'Chưa xác minh được $name.',
    'HOURS_UNKNOWN' =>
      'Một số nơi chưa cập nhật giờ mở cửa. Bạn nên kiểm tra trước khi ghé.',
    'MEAL_OUT_OF_HOURS' => '$name nằm ngoài khung bữa ăn thường lệ.',
    _ => 'Thời gian có thể thay đổi theo tình hình thực tế.',
  };
}
