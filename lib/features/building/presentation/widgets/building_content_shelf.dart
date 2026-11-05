import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';

abstract final class BuildingContentShelf {
  static const double gap = 12;
  static const double immersiveHeight = 184;
  static double immersiveWidth(double availableWidth) =>
      (availableWidth * .48).clamp(150.0, 210.0);
  static const double mediaHeight = 148;
  static const double baseHeight = 316;
  static const BorderRadius cardRadius = WayFloTokens.radiusCard;

  static double cardWidth(double availableWidth) =>
      (availableWidth * .82).clamp(248.0, 304.0);

  static double height(BuildContext context) {
    final scaledBody = MediaQuery.textScalerOf(context).scale(15);
    return baseHeight + (scaledBody - 15).clamp(0.0, 28.0) * 4;
  }

  static ShapeBorder get cardShape => const RoundedRectangleBorder(
    borderRadius: cardRadius,
    side: BorderSide(color: WayFloTokens.borderSubtle),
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
  Widget build(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(14) > 18
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: WayFloTypography.title3Size,
                fontWeight: WayFloTypography.extraBold,
                color: WayFloTokens.ink,
              ),
            ),
            if (subtitle?.isNotEmpty == true)
              Text(
                subtitle!,
                style: const TextStyle(
                  fontSize: WayFloTypography.footnoteSize,
                  color: WayFloTokens.textMuted,
                ),
              ),
            if (onViewAll != null)
              TextButton(onPressed: onViewAll, child: const Text('Xem tất cả')),
          ],
        )
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: WayFloTypography.title3Size,
                      fontWeight: WayFloTypography.extraBold,
                      color: WayFloTokens.ink,
                    ),
                  ),
                  if (subtitle?.isNotEmpty == true) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: WayFloTypography.footnoteSize,
                        color: WayFloTokens.textMuted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onViewAll != null)
              TextButton(onPressed: onViewAll, child: const Text('Xem tất cả')),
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
    color: Theme.of(context).colorScheme.surface,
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
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: content,
            ),
          ),
        ],
      ),
    ),
  );
}

class BuildingShelfSkeleton extends StatelessWidget {
  const BuildingShelfSkeleton({super.key});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => SizedBox(
      height: BuildingContentShelf.height(context),
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        scrollDirection: Axis.horizontal,
        itemCount: 2,
        separatorBuilder: (_, _) =>
            const SizedBox(width: BuildingContentShelf.gap),
        itemBuilder: (context, index) => WayFloSkeleton(
          width: BuildingContentShelf.cardWidth(constraints.maxWidth),
          height: BuildingContentShelf.height(context),
          borderRadius: BuildingContentShelf.cardRadius,
        ),
      ),
    ),
  );
}
