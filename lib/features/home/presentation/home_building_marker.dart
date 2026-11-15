import 'package:wayflo_mobile/core/network/wayflo_image_cache.dart';
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

const buildingMarkerWidth = 36.0;
const buildingMarkerHeight = 44.0;

// Selected buildings also lose their name label when zooming out.
bool showBuildingMarkerLabel(double zoom) => zoom >= 14;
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
  ui.Image? logo,
  String fallbackName = '',
}) async {
  final width = label == null ? buildingMarkerWidth : buildingMarkerLabelWidth;
  const height = buildingMarkerHeight;
  const bodyHeight = 36.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(pixelRatio);
  final shape = RRect.fromRectAndRadius(
    Rect.fromLTWH(1, 1, width - 2, bodyHeight - 2),
    Radius.circular(count != null || rank != null ? bodyHeight / 2 : 12),
  );
  var silhouette = Path()..addRRect(shape);
  if (count == null && rank == null) {
    final tip = Path()
      ..moveTo(width / 2 - 6, 33)
      ..lineTo(width / 2, 42)
      ..lineTo(width / 2 + 6, 33)
      ..close();
    silhouette = Path.combine(PathOperation.union, silhouette, tip);
  }
  canvas.drawShadow(silhouette, WayFloTokens.shadowFloating, 2, true);
  canvas.drawPath(
    silhouette,
    Paint()..color = selected ? WayFloTokens.brandBlue : WayFloTokens.bgPrimary,
  );
  canvas.drawPath(
    silhouette,
    Paint()
      ..color = WayFloTokens.brandBlue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5,
  );
  canvas.save();
  canvas.clipRRect(shape);
  final color = selected ? WayFloTokens.textInverse : WayFloTokens.brandBlue;
  if (rank != null || count != null) {
    final text = TextPainter(
      text: TextSpan(
        text: rank?.toString() ?? (count! > 99 ? '99+' : '$count'),
        style: WayFloTypography.caption.copyWith(
          fontFamily: 'Geist',
          color: color,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: width - 4);
    text.paint(
      canvas,
      Offset((width - text.width) / 2, (bodyHeight - text.height) / 2),
    );
    text.dispose();
  } else {
    final x = label == null ? width / 2 : 20.0;
    final logoRect = Rect.fromCenter(
      center: Offset(x, bodyHeight / 2),
      width: 26,
      height: 26,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(logoRect, const Radius.circular(8)),
      Paint()..color = WayFloTokens.bgPrimary,
    );
    if (logo != null) {
      canvas.save();
      canvas.clipRRect(
        RRect.fromRectAndRadius(logoRect, const Radius.circular(8)),
      );
      paintImage(
        canvas: canvas,
        rect: logoRect.deflate(2),
        image: logo,
        fit: BoxFit.contain,
      );
      canvas.restore();
    } else {
      final initial = TextPainter(
        text: TextSpan(
          text: fallbackName.trim().isEmpty
              ? '?'
              : fallbackName.trim().characters.first.toUpperCase(),
          style: WayFloTypography.headline.copyWith(
            fontFamily: 'Geist',
            color: WayFloTokens.brandBlue,
            height: 1,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 22);
      initial.paint(
        canvas,
        Offset(x - initial.width / 2, (bodyHeight - initial.height) / 2),
      );
      initial.dispose();
    }
    if (label != null) {
      final text = TextPainter(
        text: TextSpan(
          text: label,
          style: WayFloTypography.caption.copyWith(
            // Canvas text has no inherited app font; use the bundled face.
            fontFamily: 'Geist',
            height: 1,
            color: selected
                ? WayFloTokens.textInverse
                : WayFloTokens.textPrimary,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: width - 52);
      text.paint(canvas, Offset(40, (bodyHeight - text.height) / 2));
      text.dispose();
    }
  }

  canvas.restore();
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

/// Uses Flutter's shared image cache; slow or broken artwork never blocks the map.
Future<ui.Image?> loadBuildingMarkerLogo(String url) async {
  final stream = WayFloImageCache.provider(url, width: 128).resolve(ImageConfiguration.empty);
  final ready = Completer<ui.Image?>();
  late ImageStreamListener listener;
  listener = ImageStreamListener(
    (info, _) {
      if (!ready.isCompleted) ready.complete(info.image.clone());
      info.dispose();
    },
    onError: (Object error, StackTrace? stack) {
      if (!ready.isCompleted) ready.complete(null);
    },
  );
  stream.addListener(listener);
  try {
    return await ready.future.timeout(
      const Duration(seconds: 8),
      onTimeout: () => null,
    );
  } finally {
    stream.removeListener(listener);
  }
}
