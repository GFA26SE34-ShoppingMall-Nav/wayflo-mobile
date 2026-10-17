import 'package:flutter/foundation.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/blocks/data/datasources/block_remote_data_source.dart';
import 'package:wayflo_mobile/features/blocks/data/models/block_models.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_map_remote_data_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';

enum StaffBlockStatus { loading, ready, error }

/// How long a block lasts, as staff pick it: they close things for a shift's worth of time, never more than a day.
enum BlockDuration {
  halfHour('30 phút', Duration(minutes: 30)),
  oneHour('1 giờ', Duration(hours: 1)),
  twoHours('2 giờ', Duration(hours: 2)),
  fourHours('4 giờ', Duration(hours: 4)),
  eightHours('Cả ca (8 giờ)', Duration(hours: 8));

  const BlockDuration(this.label, this.span);

  final String label;
  final Duration span;
}

/// The blocks of one building as its staff see and change them: what is closed now, and closing or lifting a room,
/// a shop or a lift from the phone.
class StaffBlockController extends ChangeNotifier {
  StaffBlockController({
    required this.buildingId,
    required this.accountId,
    required BlockRemoteDataSource blocks,
    required BuildingMapRemoteDataSource map,
    DateTime Function()? clock,
  }) : _blocks = blocks,
       _map = map,
       _clock = clock ?? DateTime.now;

  final String buildingId;

  /// The signed-in staff: a block is theirs when they made it.
  final String accountId;
  final BlockRemoteDataSource _blocks;
  final BuildingMapRemoteDataSource _map;
  final DateTime Function() _clock;

  StaffBlockStatus status = StaffBlockStatus.loading;
  String? errorMessage;
  List<TemporaryBlock> blocks = const [];
  List<MapFloor> floors = const [];
  List<ConnectorInfo> connectors = const [];
  bool _disposed = false;

  final _spaces = <String, List<MapSpace>>{};

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool isMine(TemporaryBlock block) => block.createdBy == accountId;

  Future<void> load() async {
    status = StaffBlockStatus.loading;
    errorMessage = null;
    _notify();
    try {
      final results = await Future.wait<Object>([
        _blocks.list(buildingId),
        _map.getMap(buildingId),
        _blocks.connectors(buildingId),
      ]);
      blocks = (results[0] as List<TemporaryBlock>)
          .where((block) => block.live)
          .toList(growable: false);
      floors = [...(results[1] as BuildingMap).floors]
        ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
      connectors = results[2] as List<ConnectorInfo>;
      _spaces.clear();
      status = StaffBlockStatus.ready;
    } on AppException catch (error) {
      errorMessage = error.message;
      status = StaffBlockStatus.error;
    } on Object {
      errorMessage = 'Không tải được dữ liệu. Vui lòng thử lại.';
      status = StaffBlockStatus.error;
    }
    _notify();
  }

  /// Rooms of a floor that have a name or a shop, which are the ones staff would close.
  Future<List<MapSpace>> spacesOf(MapFloor floor) async {
    final known = _spaces[floor.floorId];
    if (known != null) return known;
    final all = await _map.getSpaces(buildingId, floor);
    final named =
        all
            .where((space) => space.hasPoi || (space.name ?? '').isNotEmpty)
            .toList()
          ..sort((a, b) => a.title.compareTo(b.title));
    return _spaces[floor.floorId] = named;
  }

  /// Closes a room: only its shop (the way through the room stays open) or the whole room.
  /// Returns what went wrong, or null when it is closed.
  Future<String?> closeRoom(
    MapSpace space, {
    required BlockReason reason,
    required BlockDuration duration,
    bool wholeRoom = false,
    String? note,
  }) {
    final shopOnly = space.hasPoi && !wholeRoom;
    return _create(
      target: shopOnly ? BlockTarget.poi : BlockTarget.space,
      targetId: shopOnly ? space.poiId! : space.spaceId,
      reason: reason,
      duration: duration,
      note: note,
    );
  }

  /// Closes a lift, or one of its stops (it still runs between the other floors).
  Future<String?> closeConnector(
    ConnectorInfo connector, {
    ConnectorStopInfo? stop,
    required BlockReason reason,
    required BlockDuration duration,
    String? note,
  }) => _create(
    target: stop == null ? BlockTarget.connector : BlockTarget.connectorStop,
    targetId: stop?.connectorStopId ?? connector.connectorId,
    reason: reason,
    duration: duration,
    note: note,
  );

  Future<String?> _create({
    required BlockTarget target,
    required String targetId,
    required BlockReason reason,
    required BlockDuration duration,
    String? note,
  }) => _act(() async {
    await _blocks.create(
      buildingId,
      target: target,
      targetId: targetId,
      reason: reason,
      endTime: _clock().add(duration.span),
      note: note,
    );
  });

  /// Lifts a block of theirs.
  Future<String?> lift(TemporaryBlock block) async {
    if (!isMine(block)) return 'Bạn chỉ được gỡ chặn lối do mình tạo.';
    return _act(() => _blocks.cancel(buildingId, block.blockId));
  }

  /// Moves the end of a block of theirs later by [by] (from now if it is nearly over).
  Future<String?> extend(TemporaryBlock block, Duration by) async {
    if (!isMine(block)) return 'Bạn chỉ được gia hạn chặn lối do mình tạo.';
    final now = _clock();
    final from = block.endTime != null && block.endTime!.isAfter(now)
        ? block.endTime!
        : now;
    final end = from.add(by);
    if (by <= Duration.zero ||
        end.isAfter(now.add(const Duration(hours: 24)))) {
      return 'Thời gian gia hạn phải lớn hơn 0 và không quá 24 giờ từ hiện tại.';
    }
    return _act(() async {
      await _blocks.extend(buildingId, block.blockId, end);
    });
  }

  Future<String?> _act(Future<void> Function() action) async {
    try {
      await action();
    } on AppException catch (error) {
      return error.message;
    } on Object {
      return 'Không thể xử lý chặn lối. Vui lòng thử lại.';
    }
    await load();
    return null;
  }
}
