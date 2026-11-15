import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/domain/entities/pending_registration.dart';
import 'package:wayflo_mobile/features/authentication/domain/repositories/auth_repository.dart';

class RegisterVisitorUseCase {
  const RegisterVisitorUseCase(this._repository);

  final AuthRepository _repository;

  Future<Result<PendingRegistration>> call({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String? dateOfBirth,
    String? gender,
    String? routeMode,
    String? visitorId,
  }) {
    return _repository.registerVisitor(
      email: email,
      password: password,
      fullName: fullName,
      phone: phone,
      dateOfBirth: dateOfBirth,
      gender: gender,
      routeMode: routeMode,
      visitorId: visitorId,
    );
  }
}
