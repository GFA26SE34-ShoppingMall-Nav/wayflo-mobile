import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/personalization_options.dart';
import 'package:wayflo_mobile/features/personalization/domain/repositories/personalization_repository.dart';

class GetPersonalizationOptionsUseCase {
  const GetPersonalizationOptionsUseCase(this._repository);

  final PersonalizationRepository _repository;

  Future<Result<PersonalizationOptions>> call() {
    return _repository.getPersonalizationOptions();
  }
}
