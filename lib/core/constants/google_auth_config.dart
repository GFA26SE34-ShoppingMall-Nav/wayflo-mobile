abstract final class GoogleAuthConfig {
  static const serverClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '958190160719-ocg17mk0qbrb2u7277lg0q0k143cr8nu.apps.googleusercontent.com',
  );
}
