sealed class Failure {
  const Failure(this.message);

  final String message;
}

final class NetworkFailure extends Failure {
  const NetworkFailure() : super('Vui lòng kiểm tra kết nối Internet.');
}

final class ServerFailure extends Failure {
  const ServerFailure([super.message = 'Không thể kết nối máy chủ.']);
}

final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure() : super('Phiên đăng nhập đã hết hạn.');
}

final class CacheFailure extends Failure {
  const CacheFailure() : super('Không thể tải dữ liệu trên thiết bị.');
}

final class UnknownFailure extends Failure {
  const UnknownFailure() : super('Đã xảy ra lỗi. Vui lòng thử lại.');
}
