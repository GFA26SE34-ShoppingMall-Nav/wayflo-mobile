import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:dio/dio.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// One byte cache shared by thumbnails, galleries and full-screen decoding.
/// Server cache headers govern freshness; inactive files are retired after 14 days.
class WayFloImageCache {
  /// Only unsigned, versioned public Cloudinary uploads are transformed.
  /// Existing transformations, signed URLs and other hosts are left intact.
  static String displayUrl(String url, {int width = 900}) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host != 'res.cloudinary.com' || uri.hasQuery) {
      return url;
    }
    final parts = uri.pathSegments;
    final upload = parts.indexOf('upload');
    if (upload < 1 ||
        upload + 1 >= parts.length ||
        parts[upload - 1] != 'image' ||
        !RegExp(r'^v\d+$').hasMatch(parts[upload + 1])) {
      return url;
    }
    final size = width <= 320
        ? 320
        : width <= 960
        ? 960
        : 1600;
    return uri
        .replace(
          path:
              '/${[...parts.take(upload + 1), 'f_auto,q_auto,c_limit,w_$size', ...parts.skip(upload + 1)].join('/')}',
        )
        .toString();
  }

  @visibleForTesting
  static BaseCacheManager? testManager;
  static BaseCacheManager get manager => testManager ?? _manager;
  static final _manager = _DiagnosticImageCache(
    Config(
      'wayflo-public-images-v1',
      stalePeriod: const Duration(days: 14),
      maxNrOfCacheObjects: 120,
      fileService: WayFloImageFileService(),
    ),
  );

  static ImageProvider provider(String url, {int? width}) =>
      ResizeImage.resizeIfNeeded(
        width,
        null,
        CachedNetworkImageProvider(
          displayUrl(url, width: width ?? 900),
          cacheManager: manager,
        ),
      );

  static Future<void> evict(String url) async {
    // ResizeImage has its own RAM key; evicting only the inner provider leaves
    // an old avatar visible when the server replaces bytes at the same URL.
    for (final width in [128, 144, 160, 240, 320, 640, 900, 1000, 1600]) {
      await provider(url, width: width).evict();
    }
    for (final variant in {
      url,
      for (final width in [320, 960, 1600]) displayUrl(url, width: width),
    }) {
      await CachedNetworkImage.evictFromCache(variant, cacheManager: manager);
    }
  }
}

class _DiagnosticImageCache extends CacheManager {
  _DiagnosticImageCache(super.config);
  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) async* {
    final watch = Stopwatch()..start();
    try {
      await for (final event in super.getFileStream(
        url,
        key: key,
        headers: headers,
        withProgress: withProgress,
      )) {
        if (kDebugMode && event is FileInfo) {
          debugPrint(
            '[ImageLoad] source=${event.source.name} host=${Uri.tryParse(url)?.host} ms=${watch.elapsedMilliseconds}',
          );
        }
        yield event;
      }
    } catch (error) {
      if (kDebugMode) {
        debugPrint(
          '[ImageLoad] failed=${error.runtimeType} host=${Uri.tryParse(url)?.host} ms=${watch.elapsedMilliseconds}',
        );
      }
      rethrow;
    }
  }
}

/// Public media only: no account token, no API interceptors, no automatic retry.
class WayFloImageFileService extends FileService {
  WayFloImageFileService({Dio? dio, this.timeout = const Duration(seconds: 12)})
    : _dio = dio ?? Dio() {
    concurrentFetches = 4;
  }
  final Dio _dio;
  final Duration timeout;

  @override
  Future<FileServiceResponse> get(
    String url, {
    Map<String, String>? headers,
  }) async {
    final started = Stopwatch()..start();
    final cancel = CancelToken();
    final response = await _dio
        .get<ResponseBody>(
          url,
          cancelToken: cancel,
          options: Options(
            headers: headers,
            responseType: ResponseType.stream,
            sendTimeout: timeout,
            receiveTimeout: timeout,
            validateStatus: (status) => status != null,
          ),
        )
        .timeout(
          timeout,
          onTimeout: () {
            cancel.cancel('Image headers timed out');
            throw TimeoutException('Image headers timed out', timeout);
          },
        );
    final remaining = timeout - started.elapsed;
    return _ImageResponse(
      response,
      cancel,
      remaining > Duration.zero ? remaining : const Duration(milliseconds: 1),
    );
  }
}

class _ImageResponse implements FileServiceResponse {
  _ImageResponse(this.response, this.cancel, this.timeout);
  final Response<ResponseBody> response;
  final CancelToken cancel;
  final Duration timeout;
  final DateTime received = DateTime.now();
  @override
  Stream<List<int>> get content async* {
    final deadline = Timer(
      timeout,
      () => cancel.cancel('Image body timed out'),
    );
    try {
      yield* response.data!.stream;
    } finally {
      deadline.cancel();
    }
  }

  @override
  int? get contentLength =>
      int.tryParse(response.headers.value('content-length') ?? '');
  @override
  int get statusCode => response.statusCode!;
  @override
  String? get eTag => response.headers.value('etag');
  @override
  DateTime get validTill {
    final control = response.headers.value('cache-control') ?? '';
    if (control.contains('no-cache') || control.contains('no-store')) {
      return received;
    }
    final seconds = int.tryParse(
      RegExp(r'max-age=(\d+)').firstMatch(control)?.group(1) ?? '',
    );
    return received.add(Duration(seconds: seconds ?? 86400));
  }

  @override
  String get fileExtension =>
      switch ((response.headers.value('content-type') ?? '').split(';').first) {
        'image/png' => '.png',
        'image/webp' => '.webp',
        'image/gif' => '.gif',
        _ => '.jpg',
      };
}
