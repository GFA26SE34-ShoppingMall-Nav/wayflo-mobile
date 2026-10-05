import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';
import 'package:wayflo_mobile/features/profile/domain/repositories/profile_repository.dart';

class GetProfileUseCase {
  const GetProfileUseCase(this._repository);

  final ProfileRepository _repository;

  Future<Result<UserAccount>> call() {
    return _repository.getProfile();
  }
}
