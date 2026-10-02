import 'package:wayflo_mobile/features/authentication/domain/entities/auth_session.dart';
import 'package:wayflo_mobile/features/authentication/domain/entities/authenticated_user.dart';

class AuthSessionModel {
  const AuthSessionModel({
    required this.accessToken,
    required this.refreshToken,
    required this.account,
  });

  final String accessToken;
  final String refreshToken;
  final Map<String, dynamic> account;

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) {
    final account = json['account'];

    if (account is! Map<String, dynamic>) {
      throw const FormatException('Auth response is missing account data');
    }

    return AuthSessionModel(
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      account: account,
    );
  }

  AuthSession toEntity() {
    return AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      user: AuthenticatedUser(
        accountId: account['accountId'] as String? ?? '',
        email: account['email'] as String? ?? '',
        fullName: account['fullName'] as String? ?? '',
        role: account['role'] as String? ?? '',
        accountStatus: account['accountStatus'] as String? ?? '',
      ),
    );
  }
}
