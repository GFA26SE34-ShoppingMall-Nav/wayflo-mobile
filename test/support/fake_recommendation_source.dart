import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';

class FakeRecommendationSource implements RecommendationSource {
  FakeRecommendationSource([Recommendations? answer])
    : answer = answer ?? Recommendations.empty;

  Recommendations answer;
  Object? failure;

  final fetches =
      <
        ({
          RecommendationSurface surface,
          String? buildingId,
          String? floorId,
          String? poiId,
          int? limit,
        })
      >[];
  final clicks = <(String, String)>[];

  @override
  Future<Recommendations> fetch(
    RecommendationSurface surface, {
    String? buildingId,
    String? floorId,
    String? poiId,
    int? limit,
  }) async {
    fetches.add((
      surface: surface,
      buildingId: buildingId,
      floorId: floorId,
      poiId: poiId,
      limit: limit,
    ));
    final error = failure;
    if (error != null) throw error;
    return answer;
  }

  @override
  Future<void> click(String recommendationId, String poiId) async {
    clicks.add((recommendationId, poiId));
  }
}
