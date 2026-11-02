import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

abstract final class BuildingContentShelf {
  static const double gap = 12;
  static const double mediaHeight = 124;
  static const double baseHeight = 292;
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(16));

  static double cardWidth(double availableWidth) =>
      (availableWidth * .76).clamp(216.0, 292.0);

  static double height(BuildContext context) {
    final scaledBody = MediaQuery.textScalerOf(context).scale(15);
    return baseHeight + (scaledBody - 15).clamp(0.0, 28.0) * 4;
  }

  static ShapeBorder get cardShape => const RoundedRectangleBorder(
    borderRadius: cardRadius,
    side: BorderSide(color: WfDashColors.cardBorder),
  );
}

class BuildingShelfHeader extends StatelessWidget {
  const BuildingShelfHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.onViewAll,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const MapText.cardTitle()),
            if (subtitle case final value?) ...[
              const SizedBox(height: 3),
              Text(
                value,
                style: const MapText.body(color: WfDashColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
      if (onViewAll != null) ...[
        const SizedBox(width: 12),
        TextButton(onPressed: onViewAll, child: const Text('Xem tất cả')),
      ],
    ],
  );
}

class BuildingShelfCard extends StatelessWidget {
  const BuildingShelfCard({
    super.key,
    required this.onTap,
    required this.media,
    required this.content,
  });

  final VoidCallback onTap;
  final Widget media;
  final Widget content;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: BuildingContentShelf.cardShape,
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: BuildingContentShelf.mediaHeight, child: media),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: content,
            ),
          ),
        ],
      ),
    ),
  );
}
