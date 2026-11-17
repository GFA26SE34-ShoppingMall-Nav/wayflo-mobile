import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';

enum RecommendationStatus { idle, loading, ready, failed }

class RecommendationController extends ChangeNotifier {
  RecommendationController({
    required RecommendationSource source,
    required this.surface,
    this.buildingId,
    this.floorId,
    this.poiId,
    this.limit,
  }) : _source = source;

  final RecommendationSource _source;
  final RecommendationSurface surface;
  final String? buildingId, floorId, poiId;
  final int? limit;

  RecommendationStatus status = RecommendationStatus.idle;
  Recommendations data = Recommendations.empty;
  bool moreLoading = false;
  bool moreFailed = false;
  late int _requestedLimit = limit ?? 8;
  final _hasMore = <RecommendationSectionKind, bool>{};

  bool hasMore(RecommendationSectionKind kind) => _hasMore[kind] ?? false;

  bool _disposed = false;
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
    moreLoading = false;
    moreFailed = false;
    _requestedLimit = limit ?? 8;
    status = RecommendationStatus.loading;
    _notify();
    try {
      final result = await _source.fetch(
        surface,
        buildingId: buildingId,
        floorId: floorId,
        poiId: poiId,
        limit: limit,
      );
      if (_disposed || generation != _generation) return;
      data = result;
      _hasMore.clear();
      for (final section in result.sections) {
        _hasMore[section.kind] = section.items.length >= _requestedLimit;
      }
      status = RecommendationStatus.ready;
    } on Object {
      if (_disposed || generation != _generation) return;
      data = Recommendations.empty;
      status = RecommendationStatus.failed;
    }
    _notify();
  }

  /// This endpoint exposes a ranked prefix, not a page/cursor. Increase the
  /// prefix only on demand and append unseen IDs without moving existing rows.
  Future<void> loadMore({int step = 8}) async {
    if (_disposed || moreLoading || status != RecommendationStatus.ready) {
      return;
    }
    final generation = _generation;
    final nextLimit = _requestedLimit + step;
    moreLoading = true;
    moreFailed = false;
    _notify();
    try {
      final result = await _source.fetch(
        surface,
        buildingId: buildingId,
        floorId: floorId,
        poiId: poiId,
        limit: nextLimit,
      );
      if (_disposed || generation != _generation) return;
      final sections = <RecommendationSection>[];
      for (final kind in RecommendationSectionKind.values) {
        final previous = data.section(kind);
        final incoming = result.section(kind);
        if (previous == null && incoming == null) continue;
        final byId = {
          for (final item in previous?.items ?? <RecommendationItem>[])
            item.id: item,
        };
        final before = byId.length;
        for (final item in incoming?.items ?? <RecommendationItem>[]) {
          byId.putIfAbsent(item.id, () => item);
        }
        _hasMore[kind] =
            (incoming?.items.length ?? 0) >= nextLimit && byId.length > before;
        sections.add(
          RecommendationSection(
            kind: kind,
            title: incoming?.title ?? previous!.title,
            items: byId.values.toList(),
          ),
        );
      }
      _requestedLimit = nextLimit;
      data = Recommendations(
        personalized: result.personalized,
        sections: sections,
      );
    } on Object {
      if (_disposed || generation != _generation) return;
      moreFailed = true;
    }
    if (_disposed || generation != _generation) return;
    moreLoading = false;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
