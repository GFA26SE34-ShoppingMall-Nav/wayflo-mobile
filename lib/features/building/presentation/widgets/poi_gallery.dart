import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/features/building/data/models/poi_metadata.dart';

class PoiGallery extends StatefulWidget {
  const PoiGallery({
    super.key,
    required this.images,
    this.height = 200,
    this.radius = WfDashRadius.base,
  });
  final List<String> images;
  final double height, radius;
  @override
  State<PoiGallery> createState() => _PoiGalleryState();
}

class _PoiGalleryState extends State<PoiGallery> {
  int _index = 0;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: widget.height,
    child: Stack(
      children: [
        if (widget.images.isEmpty)
          AppImageThumbnail(
            width: double.infinity,
            height: widget.height,
            radius: widget.radius,
          )
        else
          PageView.builder(
            itemCount: widget.images.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => AppImageThumbnail(
              url: widget.images[i],
              width: double.infinity,
              height: widget.height,
              radius: widget.radius,
            ),
          ),
        if (widget.images.length > 1)
          Positioned(
            right: 12,
            bottom: 28,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: WayFloTokens.mediaShadow,
                borderRadius: BorderRadius.circular(
                  DashVisitorScope.radius(context, 20),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                child: Text(
                  '${_index + 1}/${widget.images.length}',
                  style: WayFloTypography.body.copyWith(
                    color: WayFloTokens.bgPrimary,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class PoiMetadataLabel extends StatelessWidget {
  const PoiMetadataLabel({super.key, required this.metadata});
  final PoiMetadata metadata;
  @override
  Widget build(BuildContext context) {
    final labels = [
      if (metadata.brandName?.trim().isNotEmpty == true)
        metadata.brandName!.trim(),
      if (metadata.rating != null &&
          metadata.rating! >= 0 &&
          metadata.rating! <= 5)
        '★ ${metadata.rating!.toStringAsFixed(1)}${metadata.reviewCount == null ? '' : ' (${metadata.reviewCount} đánh giá)'}',
    ];
    return labels.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text.rich(
              TextSpan(
                children: [
                  for (final part
                      in labels.join(' · ').split('★').asMap().entries) ...[
                    if (part.key > 0)
                      const TextSpan(
                        text: '★',
                        style: TextStyle(color: WayFloTokens.ratingStar),
                      ),
                    TextSpan(text: part.value),
                  ],
                ],
              ),
            ),
          );
  }
}
