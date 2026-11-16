import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';

class ReviewReply extends StatelessWidget {
  const ReviewReply({
    super.key,
    required this.title,
    required this.content,
    required this.dateLabel,
    this.placeName,
    this.logoUrl,
    this.isStore = false,
    this.toEarlierVersion = false,
  });

  final String title, content, dateLabel;
  final String? placeName, logoUrl;
  final bool isStore, toEarlierVersion;

  Widget get _fallbackIcon => Icon(
    isStore ? Icons.storefront_outlined : Icons.apartment_rounded,
    size: 20,
    color: WayFloTokens.brandBlue,
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 8),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        border: Border(left: BorderSide(color: WayFloTokens.borderSubtle)),
      ),
      child: Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: WayFloTokens.accentOverlay,
                        shape: BoxShape.circle,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: logoUrl?.trim().isNotEmpty == true
                          ? WayFloNetworkImage(
                              logoUrl!.trim(),
                              width: 36,
                              height: 36,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => _fallbackIcon,
                            )
                          : _fallbackIcon,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: WayFloTypography.headline),
                        if (placeName?.trim().isNotEmpty == true)
                          Text(placeName!, style: WayFloTypography.caption),
                        if (dateLabel.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            dateLabel,
                            style: WayFloTypography.caption.copyWith(
                              color: WayFloTokens.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(content, style: WayFloTypography.body),
              if (toEarlierVersion) ...[
                const SizedBox(height: 8),
                Text(
                  'Phản hồi này dành cho phiên bản đánh giá trước.',
                  style: WayFloTypography.caption.copyWith(
                    color: WayFloTokens.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
