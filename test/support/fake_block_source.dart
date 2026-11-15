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
