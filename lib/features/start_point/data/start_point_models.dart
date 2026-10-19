class ResolvedStartPoint {
  const ResolvedStartPoint({
    required this.code,
    required this.buildingId,
    required this.buildingName,
    required this.floorId,
    required this.x,
    required this.y,
    required this.label,
    this.floorName,
    this.floorNumber,
    this.landmark,
    this.needsCheck = false,
  });

  final String code;
  final String buildingId;
  final String buildingName;
  final String floorId;
  final String? floorName;
  final String? floorNumber;

  final double x;
  final double y;
  final String label;

  final String? landmark;

  final bool needsCheck;

  String get floorTitle {
    final name = (floorName ?? '').trim();
    final number = (floorNumber ?? '').trim();
    if (name.isNotEmpty && number.isNotEmpty && name != number) {
      return '$number · $name';
    }
    return name.isNotEmpty ? name : number;
  }

  String get subtitle {
    final parts = [
      if (floorTitle.isNotEmpty) floorTitle,
      if ((landmark ?? '').isNotEmpty) 'gần $landmark',
    ];
    return parts.join(' · ');
  }

  factory ResolvedStartPoint.fromJson(Map<String, dynamic> json) {
    String? text(String key) {
      final value = json[key]?.toString().trim();
      return value == null || value.isEmpty ? null : value;
    }

    return ResolvedStartPoint(
      code: json['code']?.toString() ?? '',
      buildingId: json['buildingId']?.toString() ?? '',
      buildingName: json['buildingName']?.toString() ?? '',
      floorId: json['floorId']?.toString() ?? '',
      floorName: text('floorName'),
      floorNumber: text('floorNumber'),
      x: (json['x'] as num?)?.toDouble() ?? 0,
      y: (json['y'] as num?)?.toDouble() ?? 0,
      label: text('label') ?? 'Vị trí của bạn',
      landmark: text('landmark'),
      needsCheck: json['needsCheck'] == true,
    );
  }
}
