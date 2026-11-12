import 'package:wayflo_mobile/core/errors/route_notice.dart';

sealed class AppException implements Exception {
  const AppException(this.message, [String? code, this.details]) : _code = code;

  final String message;
  final String? _code;
  String? get code => _code;
  final Map<Object?, Object?>? details;
}

final class NetworkException extends AppException {
  const NetworkException() : super('Không thể kết nối mạng. Vui lòng thử lại.');
}

final class ServerException extends AppException {
  const ServerException([
    super.message = 'Máy chủ đang gặp sự cố.',
    super.code,
    super.details,
  ]);
}

final class UnauthorizedException extends AppException {
  const UnauthorizedException([
    super.message = 'Phiên đăng nhập đã hết hạn.',
    super.code,
    super.details,
  ]);
}

final class InvalidCredentialsException extends AppException {
  const InvalidCredentialsException([
    super.message = 'Email hoặc mật khẩu không chính xác.',
    super.code,
    super.details,
  ]);
}

final class RateLimitedException extends AppException {
  const RateLimitedException({
    required this.retryAfterSeconds,
    this.reason,
    String? code,
    Map<Object?, Object?>? details,
    String message = 'Bạn thao tác quá nhanh. Vui lòng thử lại sau.',
  }) : super(message, code, details);

  final int retryAfterSeconds;
  final String? reason;
}

final class CacheException extends AppException {
  const CacheException() : super('Không thể đọc dữ liệu đã lưu trên thiết bị.');
}

/// An indoor route that could not be made; [code] is the backend's reason.
base class RouteException extends AppException {
  const RouteException(this.code, super.message);

  @override
  final String code;
}

/// No route because of temporary blocks: the place is closed (`DESTINATION_BLOCKED`) or every way there is
/// (`ROUTE_BLOCKED`). [notices] say what is closed, why and until when.
final class RouteBlockedException extends RouteException {
  const RouteBlockedException(
    super.code,
    super.message, {
    this.notices = const [],
  });

  final List<RouteNotice> notices;
}
