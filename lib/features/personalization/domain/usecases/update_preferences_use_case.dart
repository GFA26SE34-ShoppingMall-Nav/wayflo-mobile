import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/personalization/domain/repositories/personalization_repository.dart';

class UpdatePreferencesUseCase {
  const UpdatePreferencesUseCase(this._repository);

  final PersonalizationRepository _repository;

  Future<Result<void>> call({
    required String routeMode,
    required List<String> preferredCategories,
    required bool personalizationEnabled,
    required String occupation,
    required List<String> visitPurpose,
  }) {
    return _repository.updatePreferences(
      routeMode: routeMode,
      preferredCategories: preferredCategories,
      personalizationEnabled: personalizationEnabled,
      occupation: occupation,
      visitPurpose: visitPurpose,
    );
  }
}
