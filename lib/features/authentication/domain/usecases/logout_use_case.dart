import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/domain/repositories/auth_repository.dart';

/// Signs the user out: calls the server-side logout endpoint (to invalidate
/// the refresh token) and then clears tokens from secure storage.
class LogoutUseCase {
  const LogoutUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<void>> call() => _repository.logout();
}
