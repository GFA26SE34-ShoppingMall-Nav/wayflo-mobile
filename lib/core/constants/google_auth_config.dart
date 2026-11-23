abstract final class GoogleAuthConfig {
  static const serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '940511996406-4nv7tso6fn5f1s943k7q75eovnisadac.apps.googleusercontent.com',
  );
}
