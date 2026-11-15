import 'package:wayflo_mobile/core/errors/error_mapper.dart';
import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';
import 'package:wayflo_mobile/features/profile/domain/repositories/profile_repository.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  const ProfileRepositoryImpl(this._remoteDataSource);

  final ProfileRemoteDataSource _remoteDataSource;

  @override
  Future<Result<UserAccount>> getProfile() async {
    try {
      final account = await _remoteDataSource.getProfile();
      return Success(account);
    } on Object catch (error) {
      return ResultFailure(ErrorMapper.fromException(error));
    }
  }

  @override
  Future<Result<UserAccount>> updateProfile({
    String? fullName,
    String? phoneNumber,
    String? address,
  }) async {
    try {
      final account = await _remoteDataSource.updateProfile(
        fullName: fullName,
        phoneNumber: phoneNumber,
        address: address,
      );
      return Success(account);
    } on Object catch (error) {
      return ResultFailure(ErrorMapper.fromException(error));
    }
  }

  @override
  Future<Result<String?>> uploadAvatar(String filePath) async {
    try {
      final url = await _remoteDataSource.uploadAvatar(filePath);
      return Success(url);
    } on Object catch (error) {
      return ResultFailure(ErrorMapper.fromException(error));
    }
  }

  @override
  Future<Result<void>> deleteAvatar() async {
    try {
      await _remoteDataSource.deleteAvatar();
      return const Success(null);
    } on Object catch (error) {
      return ResultFailure(ErrorMapper.fromException(error));
    }
  }
}
