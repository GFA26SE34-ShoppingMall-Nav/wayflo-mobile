import 'package:wayflo_mobile/features/authentication/domain/entities/authenticated_user.dart';

class AuthSession {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final AuthenticatedUser user;
}
