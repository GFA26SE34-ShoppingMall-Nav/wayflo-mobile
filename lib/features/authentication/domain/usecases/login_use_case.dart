import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/domain/entities/auth_session.dart';
import 'package:wayflo_mobile/features/authentication/domain/repositories/auth_repository.dart';

class LoginUseCase {
  const LoginUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<AuthSession>> call({
    required String email,
    required String password,
  }) {
    return _repository.login(email: email, password: password);
  }
}
