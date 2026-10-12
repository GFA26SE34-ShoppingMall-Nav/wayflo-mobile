/// A temporary block (closed room, shop, zone or lift) a route goes around or is stopped by.
class RouteNotice {
  const RouteNotice({
    required this.blockId,
    required this.targetType,
    required this.label,
    required this.reasonCode,
    this.reason,
    this.endTime,
    this.detourExtraM = 0,
  });

  final String blockId;

  /// `SPACE`, `POI`, `ZONE`, `CONNECTOR`, `CONNECTOR_STOP`, `EDGE` or `NODE`.
  final String targetType;
  final String label;

  /// `CLEANING`, `MAINTENANCE`, `EVENT`, `SAFETY`, `CONSTRUCTION` or `OTHER`.
  final String reasonCode;
  final String? reason;

  /// When it ends; null until someone lifts it.
  final DateTime? endTime;

  /// How much longer the route is than it would be without the block.
  final double detourExtraM;

  factory RouteNotice.fromJson(Map<String, dynamic> json) => RouteNotice(
    blockId: json['blockId']?.toString() ?? '',
    targetType: json['targetType']?.toString() ?? '',
    label: json['label']?.toString() ?? '',
    reasonCode: json['reasonCode']?.toString() ?? 'OTHER',
    reason: json['reason']?.toString(),
    endTime: DateTime.tryParse(json['endTime']?.toString() ?? '')?.toLocal(),
    detourExtraM: (json['detourExtraM'] as num?)?.toDouble() ?? 0,
  );

  static const _reasons = {
    'CLEANING': 'đang vệ sinh',
    'MAINTENANCE': 'đang bảo trì',
    'EVENT': 'có sự kiện',
    'SAFETY': 'để đảm bảo an toàn',
    'CONSTRUCTION': 'đang thi công',
    'OTHER': 'tạm đóng',
  };

  /// "đang bảo trì" for a reason code.
  static String reasonText(String code) => _reasons[code] ?? 'tạm đóng';

  /// "Thang máy L1–L3 đang bảo trì, dự kiến mở lại lúc 15:30."
  String get sentence {
    final until = endTime;
    final when = until == null ? '' : ', dự kiến mở lại lúc ${clockOf(until)}';
    final what = label.isEmpty ? 'Lối này' : label;
    return '$what ${reasonText(reasonCode)}$when.';
  }

  /// "15:30".
  static String clockOf(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
}
