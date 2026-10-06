import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/domain/repositories/auth_repository.dart';

class ResendVerificationUseCase {
  const ResendVerificationUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call({required String email}) {
    return _repository.resendVerification(email: email.trim());
  }
}
