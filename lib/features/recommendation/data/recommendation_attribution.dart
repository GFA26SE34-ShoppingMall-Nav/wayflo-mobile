class RecommendationAttribution {
  RecommendationAttribution({
    DateTime Function()? now,
    this.lifetime = const Duration(minutes: 30),
  }) : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  final Duration lifetime;

  String? _recommendationId;
  String? _poiId;
  DateTime? _at;

  void remember(String recommendationId, String poiId) {
    _recommendationId = recommendationId;
    _poiId = poiId;
    _at = _now();
  }

  String? take(String poiId) {
    final id = _recommendationId;
    final at = _at;
    if (id == null || at == null || _poiId != poiId) return null;
    final fresh = _now().difference(at) <= lifetime;
    _recommendationId = null;
    _poiId = null;
    _at = null;
    return fresh ? id : null;
  }
}
