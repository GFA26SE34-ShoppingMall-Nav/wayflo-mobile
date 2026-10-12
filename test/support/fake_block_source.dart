import 'package:dio/dio.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/blocks/data/datasources/block_remote_data_source.dart';
import 'package:wayflo_mobile/features/blocks/data/models/block_models.dart';

TemporaryBlock block({
  String id = 'k1',
  BlockTarget target = BlockTarget.connector,
  String label = 'Thang máy L1–L3',
  BlockReason reason = BlockReason.maintenance,
  String? createdBy = 'me',
  DateTime? endTime,
  BlockPhase phase = BlockPhase.inForce,
}) => TemporaryBlock(
  blockId: id,
  target: target,
  label: label,
  reason: reason,
  startTime: DateTime(2026, 10, 10, 8),
  endTime: endTime ?? DateTime(2026, 10, 10, 15, 30),
  phase: phase,
  createdBy: createdBy,
);

/// Keeps blocks in memory and remembers what it was asked to do.
class FakeBlockSource extends BlockRemoteDataSource {
  FakeBlockSource({List<TemporaryBlock>? blocks, this.failWith})
    : blocks = blocks ?? [],
      super(Dio());

  List<TemporaryBlock> blocks;
  AppException? failWith;
  String mapVersion = 'v1';

  final created =
      <
        ({
          BlockTarget target,
          String targetId,
          BlockReason reason,
          DateTime endTime,
          String? note,
        })
      >[];
  final cancelled = <String>[];
  final extended = <({String blockId, DateTime endTime})>[];

  static const lift = ConnectorInfo(
    connectorId: 'c1',
    type: 'elevator',
    label: 'Thang máy L1–L3',
    stops: [
      ConnectorStopInfo(
        connectorStopId: 's1',
        floorId: 'f1',
        floorName: 'Tầng 1',
        floorNumber: '1',
      ),
      ConnectorStopInfo(
        connectorStopId: 's2',
        floorId: 'f2',
        floorName: 'Tầng 2',
        floorNumber: '2',
      ),
    ],
  );

  @override
  Future<MapBlocks> mapBlocks(String buildingId) async {
    if (failWith != null) throw failWith!;
    return MapBlocks(
      version: mapVersion,
      blocks: blocks.where((b) => b.live).toList(),
    );
  }

  @override
  Future<List<ConnectorInfo>> connectors(String buildingId) async => const [
    lift,
  ];

  @override
  Future<List<TemporaryBlock>> list(
    String buildingId, {
    bool history = false,
  }) async {
    if (failWith != null) throw failWith!;
    return blocks;
  }

  @override
  Future<TemporaryBlock> create(
    String buildingId, {
    required BlockTarget target,
    required String targetId,
    required BlockReason reason,
    required DateTime endTime,
    String? note,
  }) async {
    if (failWith != null) throw failWith!;
    created.add((
      target: target,
      targetId: targetId,
      reason: reason,
      endTime: endTime,
      note: note,
    ));
    final made = block(
      id: 'new${created.length}',
      target: target,
      label: targetId,
      reason: reason,
      endTime: endTime,
    );
    blocks = [...blocks, made];
    return made;
  }

  @override
  Future<TemporaryBlock> extend(
    String buildingId,
    String blockId,
    DateTime endTime,
  ) async {
    if (failWith != null) throw failWith!;
    extended.add((blockId: blockId, endTime: endTime));
    return blocks.firstWhere((b) => b.blockId == blockId);
  }

  @override
  Future<void> cancel(String buildingId, String blockId) async {
    if (failWith != null) throw failWith!;
    cancelled.add(blockId);
    blocks = blocks.where((b) => b.blockId != blockId).toList();
  }
}
