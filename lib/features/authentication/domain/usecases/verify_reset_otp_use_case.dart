import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/domain/repositories/auth_repository.dart';

class VerifyResetOtpUseCase {
  const VerifyResetOtpUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call({required String email, required String token}) {
    return _repository.verifyResetOtp(email: email.trim(), token: token.trim());
  }
}
