import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';
import 'package:wayflo_mobile/features/profile/domain/repositories/profile_repository.dart';

class UpdateProfileUseCase {
  const UpdateProfileUseCase(this._repository);

  final ProfileRepository _repository;

  Future<Result<UserAccount>> call({
    String? fullName,
    String? phoneNumber,
    String? address,
  }) {
    return _repository.updateProfile(
      fullName: fullName,
      phoneNumber: phoneNumber,
      address: address,
    );
  }
}
