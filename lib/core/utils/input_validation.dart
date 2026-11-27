bool isVietnamMobilePhone(String value) =>
    RegExp(r'^0[35789][0-9]{8}$').hasMatch(value.trim());

String normalizeName(String value) =>
    value.replaceAll(RegExp(r'[\s\p{Zs}]+', unicode: true), ' ').trim();

bool isValidEmail(String value) {
  final email = value.trim();
  return email.length <= 254 &&
      RegExp(
        r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
      ).hasMatch(email);
}

/// Matches the normalized password sent by all authentication requests.
class PasswordValidation {
  PasswordValidation(String value) : value = value.trim();
  final String value;
  bool get length => value.length >= 8 && value.length <= 255;
  bool get mixedCase =>
      RegExp(r'[A-Z]').hasMatch(value) && RegExp(r'[a-z]').hasMatch(value);
  bool get numberOrSpecial =>
      RegExp(r'[0-9!@#$%^&*(),.?":{}|<>_\-+=/\\]').hasMatch(value);
  bool get noWhitespace => value.isNotEmpty && !RegExp(r'\s').hasMatch(value);
  bool get valid => length && mixedCase && numberOrSpecial && noWhitespace;

  String? error({
    bool strong = true,
    String requiredMessage = 'Vui lòng nhập mật khẩu',
  }) {
    if (value.isEmpty) return requiredMessage;
    if (!noWhitespace) return 'Mật khẩu không được chứa khoảng trắng';
    if (value.length > 255) return 'Mật khẩu tối đa 255 ký tự';
    if (!length || (strong && (!mixedCase || !numberOrSpecial))) {
      return strong
          ? 'Mật khẩu chưa đáp ứng các yêu cầu bên dưới.'
          : 'Mật khẩu phải có từ 8 đến 255 ký tự';
    }
    return null;
  }
}

String? confirmPasswordError(String? value, String password) {
  final confirm = (value ?? '').trim();
  if (confirm.isEmpty) return 'Vui lòng nhập lại mật khẩu';
  if (RegExp(r'\s').hasMatch(confirm)) {
    return 'Mật khẩu không được chứa khoảng trắng';
  }
  if (confirm != password.trim()) return 'Mật khẩu nhập lại không khớp.';
  return null;
}

/// Same name policy as the registration and profile APIs.
String? fullNameError(String? value) {
  final name = normalizeName(value ?? '');
  if (name.isEmpty) return 'Vui lòng nhập họ và tên';
  if (name.runes.length < 2 || name.runes.length > 50) {
    return 'Họ và tên phải có từ 2 đến 50 ký tự';
  }
  if (!RegExp(
    r"^\p{L}[\p{L}\p{M}]*(?:[ '’-]\p{L}[\p{L}\p{M}]*)*(?![\s\S])",
    unicode: true,
  ).hasMatch(name)) {
    return "Họ và tên không được chứa số hoặc ký tự đặc biệt, trừ dấu nháy (') và dấu nối (-).";
  }
  return null;
}
