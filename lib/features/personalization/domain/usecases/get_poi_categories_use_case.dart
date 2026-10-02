import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';
import 'package:wayflo_mobile/features/personalization/domain/repositories/personalization_repository.dart';

class GetPoiCategoriesUseCase {
  const GetPoiCategoriesUseCase(this._repository);

  final PersonalizationRepository _repository;

  Future<Result<List<PoiCategory>>> call() {
    return _repository.getPoiCategories();
  }
}
