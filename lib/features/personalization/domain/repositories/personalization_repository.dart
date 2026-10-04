import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';

abstract interface class PersonalizationRepository {
  Future<Result<List<PoiCategory>>> getPoiCategories();

  Future<Result<void>> updatePreferences({
    required String routeMode,
    required List<String> preferredCategories,
    required bool personalizationEnabled,
    required String occupation,
    required List<String> visitPurpose,
  });
}
