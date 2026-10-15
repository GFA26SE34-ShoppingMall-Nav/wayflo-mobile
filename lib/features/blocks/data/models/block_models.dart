/// Why a place is closed (the backend's `BlockReason`).
enum BlockReason {
  cleaning('CLEANING', 'Vệ sinh'),
  maintenance('MAINTENANCE', 'Bảo trì'),
  event('EVENT', 'Sự kiện'),
  safety('SAFETY', 'An toàn'),
  construction('CONSTRUCTION', 'Thi công'),
  other('OTHER', 'Khác');

  const BlockReason(this.code, this.label);

  final String code;
  final String label;

  static BlockReason fromCode(String? code) => values.firstWhere(
    (reason) => reason.code == code,
    orElse: () => BlockReason.other,
  );
}

/// What a block closes. Staff close a room, a shop, or a lift (or one of its stops) from the phone.
enum BlockTarget {
  space('SPACE'),
  poi('POI'),
  zone('ZONE'),
  connector('CONNECTOR'),
  connectorStop('CONNECTOR_STOP'),
  edge('EDGE'),
  node('NODE');

  const BlockTarget(this.code);

  final String code;

  static BlockTarget fromCode(String? code) => values.firstWhere(
    (target) => target.code == code,
    orElse: () => BlockTarget.space,
  );

  String get label => switch (this) {
    BlockTarget.space => 'Phòng',
    BlockTarget.poi => 'Gian hàng',
    BlockTarget.zone => 'Vùng',
    BlockTarget.connector => 'Thang',
    BlockTarget.connectorStop => 'Thang tại một tầng',
    BlockTarget.edge => 'Đoạn đường',
    BlockTarget.node => 'Điểm đi bộ',
  };
}

/// Where a block is in time: waiting, in force, over, lifted, or no longer matching the map.
enum BlockPhase { scheduled, inForce, ended, cancelled, orphaned }

BlockPhase _phase(String? code) => switch (code) {
  'SCHEDULED' => BlockPhase.scheduled,
  'ENDED' => BlockPhase.ended,
  'CANCELLED' => BlockPhase.cancelled,
  'ORPHANED' => BlockPhase.orphaned,
  _ => BlockPhase.inForce,
};

class TemporaryBlock {
  const TemporaryBlock({
    required this.blockId,
    required this.target,
    required this.label,
    required this.reason,
    required this.startTime,
    required this.phase,
    this.targetId,
    this.floorId,
    this.floorVersionId,
    this.note,
    this.endTime,
    this.createdBy,
    this.zone,
    this.line,
    this.x,
    this.y,
  });

  final String blockId;
  final BlockTarget target;
  final String? targetId;
  final String? floorId;
  final String? floorVersionId;
  final String label;
  final BlockReason reason;

  /// What staff wrote for visitors, if anything.
  final String? note;
  final DateTime startTime;

  /// Null: until someone lifts it.
  final DateTime? endTime;
  final BlockPhase phase;

  /// Who made it; the public map leaves it out.
  final String? createdBy;

  final Map<String, dynamic>? zone;
  final List<List<double>>? line;
  final double? x;
  final double? y;

  bool get live => phase == BlockPhase.inForce || phase == BlockPhase.scheduled;

  factory TemporaryBlock.fromJson(Map<String, dynamic> json) {
    final target = BlockTarget.fromCode(json['targetType']?.toString());
    final label = json['label']?.toString() ?? '';
    final rawZone = json['zone'];
    final Map<String, dynamic>? zone =
        rawZone is Map ? Map<String, dynamic>.from(rawZone) : null;
    final rawLine = json['line'];
    List<List<double>>? line;
    if (rawLine is List) {
      line = [
        for (final item in rawLine)
          if (item is List)
            [for (final v in item) (v as num).toDouble()],
      ];
    }
    return TemporaryBlock(
      blockId: json['blockId']?.toString() ?? '',
      target: target,
      targetId: json['targetId']?.toString(),
      floorId: json['floorId']?.toString(),
      floorVersionId: json['floorVersionId']?.toString(),
      label: label.isEmpty ? target.label : label,
      reason: BlockReason.fromCode(json['reasonCode']?.toString()),
      note: json['reason']?.toString(),
      startTime:
          DateTime.tryParse(json['startTime']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      endTime: DateTime.tryParse(json['endTime']?.toString() ?? '')?.toLocal(),
      phase: _phase(json['phase']?.toString()),
      createdBy: json['createdBy']?.toString(),
      zone: zone,
      line: line,
      x: (json['x'] as num?)?.toDouble(),
      y: (json['y'] as num?)?.toDouble(),
    );
  }
}

/// The blocks in force on the published map; [version] changes whenever that set does.
class MapBlocks {
  const MapBlocks({required this.version, required this.blocks});

  final String version;
  final List<TemporaryBlock> blocks;

  factory MapBlocks.fromJson(Map<String, dynamic> json) {
    final raw = json['blocks'];
    return MapBlocks(
      version: json['version']?.toString() ?? '',
      blocks: raw is List
          ? [
              for (final item in raw.whereType<Map>())
                TemporaryBlock.fromJson(Map<String, dynamic>.from(item)),
            ]
          : const [],
    );
  }
}

class ConnectorStopInfo {
  const ConnectorStopInfo({
    required this.connectorStopId,
    required this.floorId,
    this.floorName,
    this.floorNumber,
  });

  final String connectorStopId;
  final String floorId;
  final String? floorName;
  final String? floorNumber;

  String get floorTitle {
    if ((floorName ?? '').isNotEmpty) return floorName!;
    if ((floorNumber ?? '').isNotEmpty) return 'Tầng $floorNumber';
    return 'Tầng';
  }
}

/// A lift, stairs or escalator and the floors it stops at.
class ConnectorInfo {
  const ConnectorInfo({
    required this.connectorId,
    required this.type,
    required this.label,
    required this.stops,
  });

  final String connectorId;

  /// `elevator`, `stairs` or `escalator`.
  final String type;
  final String label;
  final List<ConnectorStopInfo> stops;

  factory ConnectorInfo.fromJson(Map<String, dynamic> json) {
    final raw = json['stops'];
    return ConnectorInfo(
      connectorId: json['connectorId']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      label: json['label']?.toString() ?? 'Thang',
      stops: raw is List
          ? [
              for (final stop in raw.whereType<Map>())
                ConnectorStopInfo(
                  connectorStopId: stop['connectorStopId']?.toString() ?? '',
                  floorId: stop['floorId']?.toString() ?? '',
                  floorName: stop['floorName']?.toString(),
                  floorNumber: stop['floorNumber']?.toString(),
                ),
            ]
          : const [],
    );
  }
}
