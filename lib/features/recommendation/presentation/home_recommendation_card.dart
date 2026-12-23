import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import '../data/recommendation_models.dart';

/// Equal visual weight for every recommendation; no brand-specific hero.
class HomeRecommendationCard extends StatelessWidget {
  const HomeRecommendationCard({
    super.key,
    required this.poi,
    required this.onTap,
    required this.imageHeight,
    required this.showReason,
  });
  final PoiRecommendation poi;
  final VoidCallback onTap;
  final double imageHeight;
  final bool showReason;

  // Use the same typography for the grid's height calculation and the card.
  static final titleStyle = WayFloTypography.headline.copyWith(inherit: false);
  static final detailStyle = WayFloTypography.footnote.copyWith(inherit: false);
  static const locationIconSize = 16.0;
  static final _floorLabel = RegExp(
    r'\b(Tầng)[ \u00A0]+(?=\S)',
    caseSensitive: false,
  );

  static bool validArtworkUrl(String? value) {
    final uri = Uri.tryParse(value?.trim() ?? '');
    return uri != null &&
        ['http', 'https'].contains(uri.scheme) &&
        uri.host.isNotEmpty;
  }

  // Some feeds repeat the logo in imageUrl; it is still a logo, not a cover.
  static bool hasPhoto(PoiRecommendation poi) =>
      validArtworkUrl(poi.imageUrl) &&
      poi.imageUrl!.trim() != poi.logoUrl?.trim();

  static String location(PoiRecommendation poi) {
    final subtitle = poi.subtitle.trim();
    final location = subtitle.isNotEmpty
        ? subtitle
        : [poi.buildingName, poi.floorName]
              .whereType<String>()
              .map((part) => part.trim())
              .where((part) => part.isNotEmpty)
              .join(' · ');
    // Leave a wrap opportunity before the floor, but keep its label and number together.
    return location.replaceAllMapped(
      _floorLabel,
      (match) => '${match[1]}\u00A0',
    );
  }

  static String reason(PoiRecommendation poi) =>
      poi.reason?.trim().isNotEmpty == true
      ? poi.reason!.trim()
      : 'Gợi ý khám phá thêm';

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      borderRadius: WayFloTokens.radiusCard,
      boxShadow: WfDashShadows.card,
    ),
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: WayFloTokens.radiusCard,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: SizedBox(
                height: imageHeight,
                child: _RecommendationArtwork(poi: poi),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(WayFloTokens.space12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    poi.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                  if (showReason) ...[
                    const SizedBox(height: WayFloTokens.space4),
                    Text(
                      reason(poi),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: detailStyle,
                    ),
                  ],
                  if (location(poi).isNotEmpty) ...[
                    const SizedBox(height: WayFloTokens.space8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.location_on_outlined,
                          size: locationIconSize,
                          color: WfDashColors.textSecondary,
                        ),
                        const SizedBox(width: WayFloTokens.space4),
                        Expanded(
                          child: Text(
                            location(poi),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: detailStyle,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _RecommendationArtwork extends StatelessWidget {
  const _RecommendationArtwork({required this.poi});
  final PoiRecommendation poi;

  @override
  Widget build(BuildContext context) {
    const placeholder = ColoredBox(
      color: WayFloTokens.bgTint,
      child: Center(
        child: Icon(
          Icons.storefront_outlined,
          color: WfDashColors.primary,
          size: WayFloTokens.space32,
        ),
      ),
    );
    Widget logo() => Center(
      child: Padding(
        padding: const EdgeInsets.all(WayFloTokens.space12),
        child: ClipRRect(
          borderRadius: WayFloTokens.radiusControl,
          child: SizedBox.square(
            dimension: 80,
            child: HomeRecommendationCard.validArtworkUrl(poi.logoUrl)
                ? WayFloNetworkImage(
                    poi.logoUrl!,
                    isLogo: true,
                    cacheWidth: 320,
                    loadingBuilder: (_, child, progress) =>
                        progress == null ? child : placeholder,
                    errorBuilder: (_, _, _) => placeholder,
                  )
                : placeholder,
          ),
        ),
      ),
    );
    return SizedBox.expand(
      key: const ValueKey('recommendation-artwork'),
      child: !HomeRecommendationCard.hasPhoto(poi)
          ? logo()
          : WayFloNetworkImage(
              poi.imageUrl!,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
              cacheWidth: 640,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : placeholder,
              errorBuilder: (_, _, _) => logo(),
            ),
    );
  }
}
