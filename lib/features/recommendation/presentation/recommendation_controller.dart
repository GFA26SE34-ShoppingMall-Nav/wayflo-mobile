import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_attribution.dart';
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
    RecommendationAttribution? attribution,
  }) : _source = source,
       _attribution = attribution;

  final RecommendationSource _source;
  final RecommendationAttribution? _attribution;
  final RecommendationSurface surface;
  final String? buildingId, floorId, poiId;
  final int? limit;

  RecommendationStatus status = RecommendationStatus.idle;
  Recommendations data = Recommendations.empty;

  bool _disposed = false;
  int _generation = 0;

  Future<void> load() async {
    final generation = ++_generation;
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
      status = RecommendationStatus.ready;
    } on Object {
      if (_disposed || generation != _generation) return;
      data = Recommendations.empty;
      status = RecommendationStatus.failed;
    }
    _notify();
  }

  void pick(PoiRecommendation item, RecommendationSectionKind kind) {
    final id = data.recommendationId;
    if (id == null || !kind.isLogged) return;
    _attribution?.remember(id, item.id);
    unawaited(_source.click(id, item.id));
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
