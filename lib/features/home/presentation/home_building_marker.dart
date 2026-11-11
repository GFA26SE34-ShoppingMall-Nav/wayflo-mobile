import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

const buildingMarkerHeight = 36.0;
const buildingMarkerLabelWidth = 152.0;

String buildingMarkerName(String name, String? shortName) {
  final label = shortName?.trim();
  if (label != null && label.isNotEmpty) return label;
  return name.trim().replaceFirst(
    RegExp(
      r'^Vincom (?:Mega Mall|Center|Plaza)\s+(?=\S)',
      caseSensitive: false,
    ),
    'Vincom ',
  );
}

Future<Uint8List> drawBuildingMarker({
  required double pixelRatio,
  String? label,
  int? count,
  int? rank,
  bool selected = false,
}) async {
  final width = label == null ? buildingMarkerHeight : buildingMarkerLabelWidth;
  const height = buildingMarkerHeight;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(pixelRatio);
  final shape = RRect.fromRectAndRadius(
    Rect.fromLTWH(1, 1, width - 2, height - 2),
    const Radius.circular(height / 2),
  );
  canvas.drawRRect(
    shape,
    Paint()..color = selected ? WayFloTokens.brandBlue : WayFloTokens.bgPrimary,
  );
  canvas.drawRRect(
    shape,
    Paint()
      ..color = selected ? WayFloTokens.bgPrimary : WayFloTokens.borderSubtle
      ..style = PaintingStyle.stroke,
  );
  final color = selected ? WayFloTokens.textInverse : WayFloTokens.brandBlue;
  if (rank != null || count != null) {
    final text = TextPainter(
      text: TextSpan(
        text: rank?.toString() ?? (count! > 99 ? '99+' : '$count'),
        style: WayFloTypography.caption.copyWith(color: color),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width - 4);
    text.paint(
      canvas,
      Offset((width - text.width) / 2, (height - text.height) / 2),
    );
    text.dispose();
  } else {
    final x = label == null ? width / 2 : 18.0;
    canvas.drawArc(
      Rect.fromLTWH(x - 3.5, 9, 7, 10),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x - 7, 13, 14, 13),
        const Radius.circular(3),
      ),
      Paint()..color = color,
    );
    if (label != null) {
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: WayFloTypography.caption.copyWith(
            color: selected
                ? WayFloTokens.textInverse
                : WayFloTokens.textPrimary,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: width - 38);
      text.paint(canvas, Offset(30, (height - text.height) / 2));
      text.dispose();
    }
  }

  final picture = recorder.endRecording();
  final image = await picture.toImage(
    (width * pixelRatio).round(),
    (height * pixelRatio).round(),
  );
  try {
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    return png!.buffer.asUint8List(png.offsetInBytes, png.lengthInBytes);
  } finally {
    image.dispose();
    picture.dispose();
  }
}
