enum ApiErrorCode {
  validationFailed(
    'VALIDATION_FAILED',
    'Dữ liệu không hợp lệ. Vui lòng kiểm tra lại.',
  ),
  unauthenticated('UNAUTHENTICATED', 'Vui lòng đăng nhập để tiếp tục.'),
  passwordChangeRequired(
    'PASSWORD_CHANGE_REQUIRED',
    'Vui lòng đổi mật khẩu trước khi tiếp tục.',
  ),
  phoneAlreadyRegistered(
    'PHONE_ALREADY_REGISTERED',
    'Số điện thoại này đã được đăng ký.',
  ),
  forbidden('FORBIDDEN', 'Bạn không có quyền thực hiện thao tác này.'),
  tenantSuspended(
    'TENANT_SUSPENDED',
    'Đơn vị quản lý đang tạm ngừng hoạt động.',
  ),
  resourceNotFound('RESOURCE_NOT_FOUND', 'Không tìm thấy dữ liệu yêu cầu.'),
  businessRuleViolation(
    'BUSINESS_RULE_VIOLATION',
    'Không thể thực hiện thao tác này.',
  ),
  quotaExceeded('QUOTA_EXCEEDED', 'Bạn đã vượt quá giới hạn cho phép.'),
  featureNotInPackage(
    'FEATURE_NOT_IN_PACKAGE',
    'Gói dịch vụ của tòa nhà chưa có tính năng này. Liên hệ quản lý.',
  ),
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
    'Email chưa được xác thực. Nhập mã 6 số WayFlo đã gửi qua email để kích hoạt.',
  ),
  accountNotActive(
    'ACCOUNT_NOT_ACTIVE',
    'Tài khoản chưa kích hoạt hoặc đã bị ngừng hoạt động. Vui lòng liên hệ hỗ trợ.',
  ),
  accountLocked(
    'ACCOUNT_LOCKED',
    'Tài khoản đã bị khóa. Vui lòng thử lại sau.',
  ),
  emailAlreadyRegistered(
    'EMAIL_ALREADY_REGISTERED',
    'Email này đã được đăng ký.',
  ),
  tokenInvalid(
    'TOKEN_INVALID',
    'Mã xác thực không đúng hoặc không còn hiệu lực.',
  ),
  tokenExpired(
    'TOKEN_EXPIRED',
    'Mã xác thực đã hết hạn. Vui lòng yêu cầu mã mới.',
  ),
  tokenReused('TOKEN_REUSED', 'Liên kết hoặc mã xác thực đã được sử dụng.'),
  passwordPolicyViolation(
    'PASSWORD_POLICY_VIOLATION',
    'Mật khẩu chưa đáp ứng yêu cầu bảo mật.',
  ),
  rateLimited('RATE_LIMITED', 'Bạn thao tác quá nhanh. Vui lòng thử lại sau.'),
  serverError('SERVER_ERROR', 'Máy chủ đang gặp sự cố. Vui lòng thử lại sau.');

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
