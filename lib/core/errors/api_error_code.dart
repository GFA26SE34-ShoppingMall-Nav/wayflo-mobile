enum ApiErrorCode {
  validationFailed(
    'VALIDATION_FAILED',
    'Dữ liệu không hợp lệ. Vui lòng kiểm tra lại.',
  ),
  unauthenticated('UNAUTHENTICATED', 'Vui lòng đăng nhập để tiếp tục.'),
  forbidden('FORBIDDEN', 'Bạn không có quyền thực hiện thao tác này.'),
  resourceNotFound('RESOURCE_NOT_FOUND', 'Không tìm thấy dữ liệu yêu cầu.'),
  businessRuleViolation(
    'BUSINESS_RULE_VIOLATION',
    'Không thể thực hiện thao tác này.',
  ),
  quotaExceeded('QUOTA_EXCEEDED', 'Bạn đã vượt quá giới hạn cho phép.'),
  upstreamUnavailable(
    'UPSTREAM_UNAVAILABLE',
    'Dịch vụ đang tạm thời gián đoạn. Vui lòng thử lại sau.',
  ),
  invalidCredentials(
    'INVALID_CREDENTIALS',
    'Email hoặc mật khẩu không chính xác.',
  ),
  emailNotVerified(
    'EMAIL_NOT_VERIFIED',
    'Email chưa được xác thực. Vui lòng kiểm tra email của bạn.',
  ),
  accountNotActive('ACCOUNT_NOT_ACTIVE', 'Tài khoản chưa được kích hoạt.'),
  accountLocked(
    'ACCOUNT_LOCKED',
    'Tài khoản đã bị khóa. Vui lòng thử lại sau.',
  ),
  emailAlreadyRegistered(
    'EMAIL_ALREADY_REGISTERED',
    'Email này đã được đăng ký.',
  ),
  tokenInvalid('TOKEN_INVALID', 'Phiên đăng nhập không hợp lệ.'),
  tokenExpired('TOKEN_EXPIRED', 'Phiên đăng nhập đã hết hạn.'),
  tokenReused('TOKEN_REUSED', 'Liên kết hoặc mã xác thực đã được sử dụng.'),
  passwordPolicyViolation(
    'PASSWORD_POLICY_VIOLATION',
    'Mật khẩu chưa đáp ứng yêu cầu bảo mật.',
  ),
  rateLimited('RATE_LIMITED', 'Bạn thao tác quá nhanh. Vui lòng thử lại sau.');

  const ApiErrorCode(this.value, this.userMessage);

  final String value;
  final String userMessage;

  static ApiErrorCode? fromValue(String? value) {
    if (value == null) return null;

    for (final code in ApiErrorCode.values) {
      if (code.value == value.toUpperCase().trim()) return code;
    }
    return null;
  }
}
