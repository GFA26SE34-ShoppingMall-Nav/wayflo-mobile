import 'package:wayflo_mobile/core/utils/result.dart';
import 'package:wayflo_mobile/features/authentication/domain/entities/auth_session.dart';
import 'package:wayflo_mobile/features/authentication/domain/entities/pending_registration.dart';

abstract interface class AuthRepository {
  Future<Result<AuthSession>> login({
    required String email,
    required String password,
  });

  Future<Result<AuthSession>> googleLogin({required String idToken});

  Future<Result<PendingRegistration>> registerVisitor({
    required String email,
    required String password,
    required String fullName,
    String? phone,
    String? dateOfBirth,
    String? gender,
    String? routeMode,
    String? visitorId,
  });

  Future<Result<AuthSession>> verifyEmail({
    required String email,
    required String token,
  });

  Future<Result<void>> resendVerification({required String email});

  Future<Result<void>> forgotPassword({required String email});

  Future<Result<void>> verifyResetOtp({
    required String email,
    required String token,
  });

  Future<Result<void>> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  });

  /// Calls POST /api/v1/auth/logout (sends refreshToken), then clears local
  /// tokens regardless of the server response so the user is always signed out.
  Future<Result<void>> logout();
}
