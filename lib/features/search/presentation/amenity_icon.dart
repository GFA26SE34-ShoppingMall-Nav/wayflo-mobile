import 'package:flutter/material.dart';

/// The icon of an amenity kind (RESTROOM, ELEVATOR...), in lists, sheets and
/// the assistant's cards.
IconData amenityIcon(String? kind) => switch (kind) {
  'RESTROOM' => Icons.wc_rounded,
  'ACCESSIBLE_RESTROOM' => Icons.accessible_rounded,
  'BABY_CARE' => Icons.baby_changing_station_rounded,
  'INFO_DESK' => Icons.info_outline_rounded,
  'ELEVATOR' => Icons.elevator_rounded,
  'ESCALATOR' => Icons.escalator_rounded,
  'STAIRS' => Icons.stairs_rounded,
  'ATM' => Icons.atm_rounded,
  _ => Icons.place_rounded,
};

IconData utilityIcon(String kind) =>
    kind == 'KIOSK' ? Icons.touch_app_rounded : amenityIcon(kind);
