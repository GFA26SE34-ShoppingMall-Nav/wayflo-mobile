import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';
import 'package:wayflo_mobile/features/authentication/data/datasources/auth_remote_data_source.dart';

/// Password changes revoke refresh tokens. Obtain a fresh session rather than
/// reusing a token whose claims still require a password change.
class StaffPasswordSession {
  const StaffPasswordSession(this.auth, this.tokens);
  final AuthRemoteDataSource auth;
  final TokenStorage tokens;

  Future<void> authenticate({
    required String email,
    required String password,
  }) async {
    final session = (await auth.login(
      email: email,
      password: password,
    )).toEntity();
    if (session.user.role != 'BUILDING_STAFF' ||
        session.user.mustChangePassword ||
        session.user.email.trim().toLowerCase() != email.trim().toLowerCase() ||
        session.accessToken.isEmpty ||
        session.refreshToken.isEmpty) {
      throw const ServerException(
        'Chưa nhận được phiên nhân viên hợp lệ. Vui lòng thử lại.',
      );
    }
    await tokens.saveTokens(
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
    );
  }
}
