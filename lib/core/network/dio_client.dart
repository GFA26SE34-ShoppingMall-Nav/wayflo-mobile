import 'package:dio/dio.dart';
import 'local_media_interceptor.dart';
import 'discovery_read_interceptor.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import 'package:wayflo_mobile/core/network/interceptors/auth_interceptor.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';

class DioClient {
  DioClient(TokenStorage tokenStorage)
    : dio = Dio(
        BaseOptions(
          baseUrl: ApiConstants.baseUrl,
          connectTimeout: const Duration(seconds: 12),
          receiveTimeout: const Duration(seconds: 12),
          sendTimeout: const Duration(seconds: 12),
          responseType: ResponseType.json,
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      ) {
    // AuthInterceptor needs a reference to the same Dio instance so it can
    // call /refresh and retry the original request.
    dio.interceptors.add(AuthInterceptor(tokenStorage, dio));
    dio.interceptors.add(LocalMediaInterceptor(ApiConstants.baseUrl));
    dio.interceptors.add(DiscoveryReadInterceptor());
  }

  final Dio dio;
}
