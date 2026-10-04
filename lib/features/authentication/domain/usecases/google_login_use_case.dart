import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/domain/entities/auth_session.dart';
import 'package:wayflo_mobile/features/authentication/domain/repositories/auth_repository.dart';
import 'package:wayflo_mobile/features/authentication/domain/services/google_identity_provider.dart';

class GoogleLoginUseCase {
  const GoogleLoginUseCase(this._identityProvider, this._repository);

  final GoogleIdentityProvider _identityProvider;
  final AuthRepository _repository;

  Future<Result<AuthSession>> call() async {
    final tokenResult = await _identityProvider.getIdToken();

    return switch (tokenResult) {
      Success(:final data) => _repository.googleLogin(idToken: data),
      ResultFailure(:final failure) => ResultFailure(failure),
    };
  }
}
