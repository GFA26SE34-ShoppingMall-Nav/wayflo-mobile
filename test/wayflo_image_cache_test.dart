import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/painting.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:wayflo_mobile/core/network/wayflo_image_cache.dart';

Future<void> resolve(ImageProvider provider) async {
  final done = Completer<void>();
  final stream = provider.resolve(ImageConfiguration.empty);
  late ImageStreamListener listener;
  listener = ImageStreamListener(
    (image, _) {
      image.dispose();
      stream.removeListener(listener);
      done.complete();
    },
    onError: (Object error, StackTrace? stack) {
      stream.removeListener(listener);
      done.completeError(error, stack);
    },
  );
  stream.addListener(listener);
  await done.future.timeout(const Duration(seconds: 5));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('only transforms unsigned public versioned images', () {
    const url = 'https://res.cloudinary.com/demo/image/upload/v123/photo.jpg';
    expect(
      WayFloImageCache.displayUrl(url, width: 240),
      contains('f_auto,q_auto,c_limit,w_320/v123'),
    );
    for (final other in [
      '$url?signature=keep',
      url.replaceFirst('/v123', '/s--signed--/v123'),
      url.replaceFirst('/upload/', '/private/'),
      url.replaceFirst('/v123', '/c_fill/v123'),
      'https://example.com/photo.png',
    ]) {
      expect(WayFloImageCache.displayUrl(other), other);
    }
  });

  test(
    'one download across decode sizes, reopening cache, offline reuse; retry after HTTP failure',
    () async {
      final overrides = HttpOverrides.current;
      HttpOverrides.global = null;
      final dir = await Directory.systemTemp.createTemp(
        'wayflo-image-cache-test-',
      );
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (_) async => dir.path);
      final recorder = ui.PictureRecorder();
      ui.Canvas(
        recorder,
      ).drawColor(const ui.Color(0xFF0066F5), ui.BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(4, 4);
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.png,
      ))!.buffer.asUint8List();
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      var requests = 0;
      var fail = true;
      server.listen((request) async {
        requests++;
        request.response.headers.contentType = ContentType('image', 'png');
        request.response.headers.set('cache-control', 'max-age=86400');
        if (request.uri.path == '/retry.png' && fail) {
          request.response.statusCode = 503;
        } else {
          request.response.add(bytes);
        }
        await request.response.close();
      });
      CacheManager openCache() => CacheManager(
        Config(
          'audit',
          repo: JsonCacheInfoRepository(path: '${dir.path}/metadata.json'),
          fileService: WayFloImageFileService(),
        ),
      );
      var cache = openCache();
      final url = 'http://127.0.0.1:${server.port}/photo.png';
      try {
        for (final width in [900, 1000, 1600, 900]) {
          await resolve(
            ResizeImage(
              CachedNetworkImageProvider(url, cacheManager: cache),
              width: width,
            ),
          );
        }
        expect(requests, 1);
        PaintingBinding.instance.imageCache.clear();
        await cache.dispose();
        cache = openCache();
        expect((await cache.getSingleFile(url)).existsSync(), isTrue);
        expect(requests, 1);
        WayFloImageCache.testManager = cache;
        await resolve(WayFloImageCache.provider(url, width: 320));
        expect(requests, 1);
        await WayFloImageCache.evict(url);
        await resolve(WayFloImageCache.provider(url, width: 320));
        expect(requests, 2);
        final retry = url.replaceFirst('photo.png', 'retry.png');
        await expectLater(cache.getSingleFile(retry), throwsA(anything));
        fail = false;
        expect((await cache.getSingleFile(retry)).existsSync(), isTrue);
        expect(requests, 4);
        await server.close(force: true);
        expect((await cache.getSingleFile(url)).existsSync(), isTrue);
        expect(requests, 4);
      } finally {
        await server.close(force: true);
        await cache.dispose();
        WayFloImageCache.testManager = null;
        PaintingBinding.instance.imageCache.clear();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
        image.dispose();
        picture.dispose();
        HttpOverrides.global = overrides;
        if (dir.path.startsWith(Directory.systemTemp.path)) {
          await dir.delete(recursive: true);
        }
      }
    },
  );

  test('header timeout completes rather than waiting indefinitely', () async {
    final overrides = HttpOverrides.current;
    HttpOverrides.global = null;
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((_) {});
    try {
      await expectLater(
        WayFloImageFileService(
          timeout: const Duration(milliseconds: 100),
        ).get('http://127.0.0.1:${server.port}/hang'),
        throwsA(anything),
      );
    } finally {
      await server.close(force: true);
      HttpOverrides.global = overrides;
    }
  });

  test(
    'a stalled response body is cancelled within the download deadline',
    () async {
      final overrides = HttpOverrides.current;
      HttpOverrides.global = null;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      server.listen((request) async {
        request.response.headers.contentType = ContentType('image', 'png');
        request.response.add([1]);
        await request.response.flush();
      });
      try {
        final response = await WayFloImageFileService(
          timeout: const Duration(milliseconds: 200),
        ).get('http://127.0.0.1:${server.port}/stalled.png');
        final elapsed = Stopwatch()..start();
        await expectLater(response.content.drain<void>(), throwsA(anything));
        expect(elapsed.elapsedMilliseconds, lessThan(1500));
      } finally {
        await server.close(force: true);
        HttpOverrides.global = overrides;
      }
    },
  );
}
