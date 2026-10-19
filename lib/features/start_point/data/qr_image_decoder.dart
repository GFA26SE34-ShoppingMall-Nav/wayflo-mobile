import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:zxing2/qrcode.dart';

Future<String?> decodeQrFromImage(Uint8List bytes) => compute(_decode, bytes);

const _maxSide = 1600;

String? _decode(Uint8List bytes) {
  var image = img.decodeImage(bytes);
  if (image == null) return null;
  if (image.width > _maxSide || image.height > _maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: _maxSide)
        : img.copyResize(image, height: _maxSide);
  }
  final pixels = image
      .convert(numChannels: 4)
      .getBytes(order: img.ChannelOrder.abgr)
      .buffer
      .asInt32List();
  final source = RGBLuminanceSource(image.width, image.height, pixels);
  for (final binarizer in <Binarizer Function(LuminanceSource)>[
    HybridBinarizer.new,
    GlobalHistogramBinarizer.new,
  ]) {
    try {
      final result = QRCodeReader().decode(
        BinaryBitmap(binarizer(source)),
        hints: DecodeHints()..put(DecodeHintType.tryHarder),
      );
      return result.text;
    } catch (_) {}
  }
  return null;
}
