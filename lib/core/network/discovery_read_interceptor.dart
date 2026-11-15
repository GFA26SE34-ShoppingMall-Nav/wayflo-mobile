import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

/// Short-lived, account-scoped discovery reads only. Never caches writes,
/// searches (which create history), reviews, credentials, or failed responses.
class DiscoveryReadInterceptor extends Interceptor {
  DiscoveryReadInterceptor({this.ttl = const Duration(minutes: 2)});
  final Duration ttl;
  final _cache = <String, (DateTime, Response)>{};
  final _pending = <String, Completer<Response?>>{};
  int _sequence = 0;
  int _epoch = 0;

  bool _eligible(RequestOptions r) =>
      r.method == 'GET' &&
      (r.path == '/api/v1/buildings' ||
          r.path == '/api/v1/poi-categories' ||
          r.path == '/api/v1/accounts/me/recent-searches' ||
          RegExp(r'^/api/v1/buildings/[^/]+/events/live$').hasMatch(r.path));

  String _key(RequestOptions r) => jsonEncode([
    _epoch,
    r.baseUrl,
    r.path,
    {
      for (final k in (r.queryParameters.keys.toList()..sort()))
        k: r.queryParameters[k],
    },
    r.headers['Authorization'] ?? r.headers['authorization'],
  ]);

  void invalidate() {
    _epoch++;
    _cache.clear();
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Auth retries can reuse RequestOptions before our onError runs. Release
    // the original read instead of making that retry wait on itself.
    final retryKey = options.extra.remove('discoveryKey') as String?;
    if (retryKey != null) _pending.remove(retryKey)?.complete(null);
    options.extra['discoveryStarted'] = Stopwatch()..start();
    options.extra['discoverySequence'] = ++_sequence;
    if (options.method != 'GET') invalidate();
    if (!_eligible(options) || options.extra['refreshDiscovery'] == true) {
      handler.next(options);
      return;
    }
    final key = _key(options);
    final cached = _cache[key];
    if (cached != null && DateTime.now().difference(cached.$1) < ttl) {
      if (!kReleaseMode) debugPrint('[API cache] ${options.path}');
      handler.resolve(_copy(cached.$2, options));
      return;
    }
    final pending = _pending[key];
    if (pending != null) {
      final response = await pending.future;
      if (options.cancelToken?.isCancelled == true) {
        handler.reject(options.cancelToken!.cancelError!);
      } else if (response != null) {
        handler.resolve(_copy(response, options));
      } else {
        handler.next(options);
      }
      return;
    }
    options.extra['discoveryKey'] = key;
    _pending[key] = Completer<Response?>();
    handler.next(options);
  }

  Response _copy(Response r, RequestOptions options) => Response(
    requestOptions: options,
    data: jsonDecode(jsonEncode(r.data)),
    statusCode: r.statusCode,
    headers: r.headers,
  );

  void _log(RequestOptions r, Object? status) {
    if (!kReleaseMode) {
      final watch = r.extra['discoveryStarted'] as Stopwatch?;
      debugPrint(
        '[API #${r.extra['discoverySequence']}] ${r.method} ${r.path} '
        '${watch?.elapsedMilliseconds ?? 0}ms status=$status',
      );
    }
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    _log(response.requestOptions, response.statusCode);
    final key = response.requestOptions.extra['discoveryKey'] as String?;
    if (key != null) {
      final ok =
          response.statusCode == 200 &&
          !(response.data is Map && response.data['success'] == false);
      if (ok) {
        if (_cache.length >= 64) _cache.remove(_cache.keys.first);
        _cache[key] = (
          DateTime.now(),
          _copy(response, response.requestOptions),
        );
      }
      _pending.remove(key)?.complete(ok ? response : null);
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    _log(err.requestOptions, err.response?.statusCode ?? err.type.name);
    final key = err.requestOptions.extra['discoveryKey'] as String?;
    if (key != null) _pending.remove(key)?.complete(null);
    handler.next(err);
  }
}
