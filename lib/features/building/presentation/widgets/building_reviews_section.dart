import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
import 'package:wayflo_mobile/features/search/presentation/search_discovery_ui.dart';
import '../../data/models/building_review.dart';
import 'building_photo_gallery.dart';

const _ink = Color(0xFF14213D),
    _muted = Color(0xFF526481),
    _blue = Color(0xFF1460FF);

class BuildingRatingStars extends StatelessWidget {
  const BuildingRatingStars({super.key, required this.rating, this.size = 16});
  final double rating, size;
  @override
  Widget build(BuildContext context) => Semantics(
    label: '${rating.toStringAsFixed(1)} trên 5 sao',
    child: ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 5; i++)
            Icon(
              rating >= i + 1
                  ? Icons.star_rounded
                  : rating >= i + .5
                  ? Icons.star_half_rounded
                  : Icons.star_border_rounded,
              size: size,
              color: const Color(0xFFE79A18),
            ),
        ],
      ),
    ),
  );
}

Future<void> _openReviews(
  BuildContext context,
  String buildingName,
  BuildingReviewCollection reviews,
) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) =>
        _BuildingReviewsPage(buildingName: buildingName, reviews: reviews),
  ),
);

class BuildingRatingSummary extends StatelessWidget {
  const BuildingRatingSummary({
    super.key,
    required this.buildingName,
    required this.reviews,
    this.openOnTap = true,
  });
  final String buildingName;
  final BuildingReviewCollection reviews;
  final bool openOnTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: reviews.items.isEmpty || !openOnTap
        ? null
        : () => _openReviews(context, buildingName, reviews),
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: reviews.items.isEmpty
          ? const Text(
              'Chưa có đánh giá',
              style: TextStyle(fontSize: 14, color: _muted),
            )
          : Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  reviews.average.toStringAsFixed(1).replaceAll('.', ','),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
                BuildingRatingStars(rating: reviews.average),
                Text(
                  '(${reviews.items.length} đánh giá${reviews.isMock ? ' minh họa' : ''})',
                  style: const TextStyle(fontSize: 13, color: _muted),
                ),
              ],
            ),
    ),
  );
}

class BuildingReviewsSection extends StatelessWidget {
  const BuildingReviewsSection({
    super.key,
    required this.buildingName,
    required this.reviews,
  });
  final String buildingName;
  final BuildingReviewCollection reviews;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LayoutBuilder(
        builder: (context, box) {
          final heading = Text(
            'Đánh giá khách hàng',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: _ink,
            ),
          );
          final action = TextButton(
            key: const ValueKey('all-building-reviews'),
            onPressed: () => _openReviews(context, buildingName, reviews),
            style: TextButton.styleFrom(
              foregroundColor: _blue,
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 4),
            ),
            child: const Text('Xem tất cả'),
          );
          return box.maxWidth < 345 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [heading, action],
                )
              : Row(
                  children: [
                    Expanded(child: heading),
                    const SizedBox(width: 8),
                    action,
                  ],
                );
        },
      ),
      if (reviews.isMock)
        const Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: Text(
            'Nội dung minh họa · Chưa phải đánh giá thật',
            style: TextStyle(fontSize: 12, color: _muted),
          ),
        ),
      if (reviews.items.isEmpty)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 16),
          child: Text(
            'Chưa có đánh giá cho tòa nhà này.',
            style: TextStyle(color: _muted),
          ),
        )
      else
        BuildingReviewTile(review: reviews.items.first),
    ],
  );
}

class BuildingReviewTile extends StatelessWidget {
  const BuildingReviewTile({super.key, required this.review});
  final BuildingReview review;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Color(0xFFEAF1FF),
              shape: BoxShape.circle,
            ),
            child: Text(
              review.initials,
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: _muted,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  review.name,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  review.dateLabel,
                  style: const TextStyle(fontSize: 12, color: _muted),
                ),
                const SizedBox(height: 4),
                BuildingRatingStars(rating: review.stars.toDouble()),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Text(
        review.comment,
        style: const TextStyle(fontSize: 14, height: 1.5, color: _ink),
      ),
      if (review.photos.isNotEmpty) ...[
        const SizedBox(height: 12),
        SizedBox(
          height: 80,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: review.photos.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) => Semantics(
              button: true,
              label: 'Xem ảnh ${index + 1} trong đánh giá của ${review.name}',
              child: InkWell(
                onTap: () => openBuildingPhotos(
                  context,
                  review.photos,
                  initialIndex: index,
                  title: 'Ảnh trong đánh giá',
                ),
                borderRadius: BorderRadius.circular(8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 96,
                    child: BuildingPhotoImage(
                      photo: review.photos[index],
                      decodeWidth: 288,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );
}

class _BuildingReviewsPage extends StatelessWidget {
  const _BuildingReviewsPage({
    required this.buildingName,
    required this.reviews,
  });
  final String buildingName;
  final BuildingReviewCollection reviews;
  @override
  Widget build(BuildContext context) => MapExperienceTheme(
    child: Scaffold(
      appBar: MapFlowAppBar(
        title: 'Đánh giá khách hàng',
        subtitle: buildingName,
        height: MapFlowAppBar.heightFor(context),
        backLabel: 'Quay lại chi tiết tòa nhà',
        onBack: () => Navigator.pop(context),
      ),
      body: SearchDiscoveryBackground(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              BuildingRatingSummary(
                buildingName: buildingName,
                reviews: reviews,
                openOnTap: false,
              ),
              if (reviews.isMock)
                const Padding(
                  padding: EdgeInsets.only(bottom: 20),
                  child: Text(
                    'Nội dung minh họa · Chưa phải đánh giá thật',
                    style: TextStyle(fontSize: 13, color: _muted),
                  ),
                ),
              if (reviews.items.isEmpty)
                const Text('Chưa có đánh giá cho tòa nhà này.'),
              for (var index = 0; index < reviews.items.length; index++) ...[
                BuildingReviewTile(review: reviews.items[index]),
                if (index != reviews.items.length - 1)
                  const Divider(height: 40),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
