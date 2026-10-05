import 'package:wayflo_mobile/core/errors/error_mapper.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/personalization/data/datasources/personalization_remote_data_source.dart';
import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/personalization_options.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/user_preferences.dart';
import 'package:wayflo_mobile/features/personalization/domain/repositories/personalization_repository.dart';

class PersonalizationRepositoryImpl implements PersonalizationRepository {
  const PersonalizationRepositoryImpl(this._remoteDataSource);

  final PersonalizationRemoteDataSource _remoteDataSource;

  @override
  Future<Result<List<PoiCategory>>> getPoiCategories() async {
    try {
      final models = await _remoteDataSource.getPoiCategories();
      return Success(models.map((model) => model.toEntity()).toList());
    } on Object catch (error) {
      return ResultFailure(ErrorMapper.fromException(error));
    }
  }

  @override
  Future<Result<UserPreferences>> getPreferences() async {
    try {
      final prefs = await _remoteDataSource.getPreferences();
      return Success(prefs);
    } on Object catch (error) {
      return ResultFailure(ErrorMapper.fromException(error));
    }
  }

  @override
  Future<Result<PersonalizationOptions>> getPersonalizationOptions() async {
    try {
      final options = await _remoteDataSource.getPersonalizationOptions();
      return Success(options);
    } on Object catch (error) {
      return ResultFailure(ErrorMapper.fromException(error));
    }
  }

  @override
  Future<Result<void>> updatePreferences({
    required String routeMode,
    required List<String> preferredCategories,
    required bool personalizationEnabled,
    required String occupation,
    required List<String> visitPurpose,
  }) async {
    try {
      await _remoteDataSource.updatePreferences(
        routeMode: routeMode,
        preferredCategories: preferredCategories,
        personalizationEnabled: personalizationEnabled,
        occupation: occupation,
        visitPurpose: visitPurpose,
      );
      return const Success(null);
    } on Object catch (error) {
      return ResultFailure(ErrorMapper.fromException(error));
    }
  }
}
