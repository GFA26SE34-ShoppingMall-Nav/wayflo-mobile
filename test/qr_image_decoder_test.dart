import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:wayflo_mobile/features/start_point/data/qr_image_decoder.dart';
import 'package:zxing2/qrcode.dart';

Uint8List _qrPng(String text, {int scale = 8}) {
  final matrix = Encoder.encode(text, ErrorCorrectionLevel.m).matrix!;
  const margin = 4;
  final size = (matrix.width + margin * 2) * scale;
  final image = img.Image(width: size, height: size);
  img.fill(image, color: img.ColorRgb8(255, 255, 255));
  for (var y = 0; y < matrix.height; y++) {
    for (var x = 0; x < matrix.width; x++) {
      if (matrix.get(x, y) != 1) continue;
      img.fillRect(
        image,
        x1: (x + margin) * scale,
        y1: (y + margin) * scale,
        x2: (x + margin + 1) * scale - 1,
        y2: (y + margin + 1) * scale - 1,
        color: img.ColorRgb8(0, 0, 0),
      );
    }
  }
  return Uint8List.fromList(img.encodePng(image));
}

void main() {
  test('reads the text of a QR picture', () async {
    final text = await decodeQrFromImage(
      _qrPng('https://wayflo.site/s/K7Q2M9XP'),
    );

    expect(text, 'https://wayflo.site/s/K7Q2M9XP');
  });

  test('reads a small QR picture too', () async {
    final text = await decodeQrFromImage(
      _qrPng('https://wayflo.site/s/K7Q2M9XP', scale: 3),
    );

    expect(text, 'https://wayflo.site/s/K7Q2M9XP');
  });

  test('a picture without a QR gives nothing', () async {
    final blank = img.Image(width: 200, height: 200);
    img.fill(blank, color: img.ColorRgb8(255, 255, 255));

    expect(
      await decodeQrFromImage(Uint8List.fromList(img.encodePng(blank))),
      isNull,
    );
  });

  test('bytes that are not a picture give nothing', () async {
    expect(await decodeQrFromImage(Uint8List.fromList([1, 2, 3])), isNull);
  });
}
