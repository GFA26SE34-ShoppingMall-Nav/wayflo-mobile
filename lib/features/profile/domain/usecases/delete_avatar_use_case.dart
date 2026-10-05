import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/profile/domain/repositories/profile_repository.dart';

class DeleteAvatarUseCase {
  const DeleteAvatarUseCase(this._repository);

  final ProfileRepository _repository;

  Future<Result<void>> call() {
    return _repository.deleteAvatar();
  }
}
