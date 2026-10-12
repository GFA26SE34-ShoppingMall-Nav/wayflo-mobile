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
    final rawAccount = json['account'];

    if (rawAccount is! Map) {
      throw const FormatException('Auth response is missing account data');
    }

    final account = Map<String, dynamic>.from(rawAccount);

    return AuthSessionModel(
      accessToken: json['accessToken']?.toString() ?? '',
      refreshToken: json['refreshToken']?.toString() ?? '',
      account: account,
    );
  }

  AuthSession toEntity() {
    return AuthSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
      user: AuthenticatedUser(
        accountId: account['accountId']?.toString() ?? '',
        email: account['email']?.toString() ?? '',
        fullName: account['fullName']?.toString() ?? '',
        role: account['role']?.toString() ?? '',
        accountStatus: account['accountStatus']?.toString() ?? '',
        buildingId: account['buildingId']?.toString(),
      ),
    );
  }
}
