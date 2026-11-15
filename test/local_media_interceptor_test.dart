import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/network/local_media_interceptor.dart';

void main() {
  test('seed images follow Wi-Fi host throughout nested API data', () {
    final source = {
      'images': ['http://localhost:8080/local-seed-media/mall.png'],
      'poi': {'imageUrl': 'http://127.0.0.1:8080/local-seed-media/cafe.png'},
    };
    final result =
        resolveLocalMedia(source, Uri.parse('http://192.168.1.29:8080')) as Map;
    expect(result['images'], [
      'http://192.168.1.29:8080/local-seed-media/mall.png',
    ]);
    expect(
      (result['poi'] as Map)['imageUrl'],
      'http://192.168.1.29:8080/local-seed-media/cafe.png',
    );
    expect((source['images'] as List).first, contains('localhost'));
  });
  test('external and non-seed links remain unchanged', () {
    final links = [
      'https://res.cloudinary.com/image.png',
      'http://localhost:8080/api/v1/auth',
      'http://localhost:5000/local-seed-media/image.png',
      'https://maps.google.com/',
      'http://localhost.evil.test:8080/local-seed-media/a.png',
    ];
    expect(
      resolveLocalMedia(links, Uri.parse('http://192.168.1.29:8080')),
      links,
    );
  });
  test('USB and emulator builds keep working, scalar values remain intact', () {
    const image = 'http://localhost:8080/local-seed-media/a.png';
    expect(resolveLocalMedia(image, Uri.parse('http://localhost:8080')), image);
    expect(
      resolveLocalMedia(image, Uri.parse('https://api.example.test')),
      'https://api.example.test/local-seed-media/a.png',
    );
    expect(
      resolveLocalMedia(image, Uri.parse('http://10.0.2.2:8080')),
      'http://10.0.2.2:8080/local-seed-media/a.png',
    );
    expect(resolveLocalMedia(42, Uri.parse('http://localhost:8080')), 42);
    expect(resolveLocalMedia(null, Uri.parse('http://localhost:8080')), isNull);
  });
}
