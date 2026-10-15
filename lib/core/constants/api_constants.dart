abstract final class ApiConstants {
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8080',
  );

  static const login = '/api/v1/auth/login';
  static const googleLogin = '/api/v1/auth/google-login';
  static const registerVisitor = '/api/v1/auth/register-visitor';
  static const verifyEmail = '/api/v1/auth/verify-email';
  static const resendVerification = '/api/v1/auth/verification/resend';
  static const forgotPassword = '/api/v1/auth/forgot-password';
  static const verifyResetOtp = '/api/v1/auth/verify-reset-otp';
  static const resetPassword = '/api/v1/auth/reset-password';
  static const refresh = '/api/v1/auth/refresh';
  static const logout = '/api/v1/auth/logout';
  static const changePassword = '/api/v1/accounts/me/change-password';
  static const acceptInvitation = '/api/v1/auth/accept-invitation';
  static const resendInvitation = '/api/v1/auth/invitation/resend';
  static const poiCategories = '/api/v1/poi-categories';
  static const buildings = '/api/v1/buildings';
  static String buildingCurrentMap(String buildingId) =>
      '/api/v1/buildings/$buildingId/maps/current';
  static const preferences = '/api/v1/accounts/me/preferences';
  static const accountMe = '/api/v1/accounts/me';
  static const accountAvatar = '/api/v1/accounts/me/avatar';
  static const personalizationOptions = '/api/v1/personalization/options';
}
