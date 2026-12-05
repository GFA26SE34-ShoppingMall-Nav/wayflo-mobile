import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/features/search/presentation/amenity_icon.dart';

final _icons = <String, Future<String>>{};

/// Render the very same Material glyph used in the Flutter list, once per kind.
/// The WebView does not approximate or maintain another set of utility symbols.
Future<String> utilityPinIconPng(
  String kind,
) => _icons.putIfAbsent(kind, () async {
  final icon = utilityIcon(kind);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final text = TextPainter(
    text: TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        fontSize: 80,
        height: 1,
        color: WayFloTokens.brandBlue,
      ),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  text.paint(canvas, Offset((96 - text.width) / 2, (96 - text.height) / 2));
  text.dispose();
  final picture = recorder.endRecording();
  final image = await picture.toImage(96, 96);
  picture.dispose();
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return 'data:image/png;base64,${base64Encode(bytes!.buffer.asUint8List())}';
  } finally {
    image.dispose();
  }
});
