import 'package:dio/dio.dart';

/// Local seed images must follow the active API host, not the phone's loopback.
/// Only the backend's seed-media path is eligible; external links stay intact.
class LocalMediaInterceptor extends Interceptor {
  LocalMediaInterceptor(String apiBaseUrl) : _api = Uri.parse(apiBaseUrl);
  final Uri _api;

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    response.data = resolveLocalMedia(response.data, _api);
    handler.next(response);
  }
}

Object? resolveLocalMedia(Object? data, Uri api) {
  if (data is String) {
    final uri = Uri.tryParse(data);
    if (uri == null ||
        uri.scheme != 'http' ||
        !const ['localhost', '127.0.0.1'].contains(uri.host) ||
        uri.port != 8080 ||
        uri.userInfo.isNotEmpty ||
        !uri.path.startsWith('/local-seed-media/')) {
      return data;
    }
    return uri
        .replace(scheme: api.scheme, host: api.host, port: api.port)
        .toString();
  }
  if (data is List) {
    return data.map((value) => resolveLocalMedia(value, api)).toList();
  }
  if (data is Map<String, dynamic>) {
    return data.map(
      (key, value) => MapEntry(key, resolveLocalMedia(value, api)),
    );
  }
  return data;
}
