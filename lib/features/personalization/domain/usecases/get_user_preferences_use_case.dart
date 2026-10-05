import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/user_preferences.dart';
import 'package:wayflo_mobile/features/personalization/domain/repositories/personalization_repository.dart';

class GetUserPreferencesUseCase {
  const GetUserPreferencesUseCase(this._repository);

  final PersonalizationRepository _repository;

  Future<Result<UserPreferences>> call() {
    return _repository.getPreferences();
  }
}
