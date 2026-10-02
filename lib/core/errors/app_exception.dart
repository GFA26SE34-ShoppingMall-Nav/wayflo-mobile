sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;
}

final class NetworkException extends AppException {
  const NetworkException() : super('Không thể kết nối mạng. Vui lòng thử lại.');
}

final class ServerException extends AppException {
  const ServerException([super.message = 'Máy chủ đang gặp sự cố.']);
}

final class UnauthorizedException extends AppException {
  const UnauthorizedException() : super('Phiên đăng nhập đã hết hạn.');
}

final class CacheException extends AppException {
  const CacheException() : super('Không thể đọc dữ liệu đã lưu trên thiết bị.');
}
