import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

const skyGlassControlSize = 56.0;
const skyGlassPillRadius = BorderRadius.all(Radius.circular(999));

BoxDecoration skyGlassControlSurface({
  bool selected = false,
  bool circular = false,
}) => BoxDecoration(
  color: selected ? WayFloTokens.selectedFill : WayFloTokens.glassTint,
  shape: circular ? BoxShape.circle : BoxShape.rectangle,
  borderRadius: circular ? null : skyGlassPillRadius,
  boxShadow: const [
    BoxShadow(
      color: WayFloTokens.shadowAccent,
      blurRadius: 14,
      spreadRadius: 1,
    ),
    BoxShadow(
      color: WayFloTokens.shadowFloating,
      blurRadius: 8,
      offset: Offset(0, 4),
    ),
  ],
);
