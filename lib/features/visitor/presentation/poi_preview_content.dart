import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_profile.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import '../../building/data/models/building_review.dart';
import '../../building/presentation/widgets/building_photo_gallery.dart';
import '../../building/presentation/widgets/building_reviews_section.dart';
import '../../building/presentation/widgets/store_catalog_backdrop.dart';

/// Local UI fixtures, never submitted as customer feedback or persisted to BE.
class PoiPreviewContent {
  const PoiPreviewContent(this.category);
  final String category;
  bool get isCafe =>
      RegExp('cà phê|coffee|cafe', caseSensitive: false).hasMatch(category);
  List<BuildingPhoto> get photos => [
    if (isCafe)
      const BuildingPhoto(
        'assets/images/poi-cafe-interior-v2.png',
        isMock: true,
      ),
    if (isCafe)
      const BuildingPhoto('assets/images/poi-iced-coffee-v2.png', isMock: true),
    BuildingPhoto(
      'assets/images/sky_glass/${isCafe ? 'coffee' : _image}.png',
      isMock: true,
    ),
    if (!isCafe)
      const BuildingPhoto(
        'assets/backgrounds/entry/atrium-light-landscape.png',
        isMock: true,
      ),
  ];
  String get _image {
    if (category.contains('Ăn') || category.contains('ẩm thực')) return 'food';
    if (category.contains('Thời trang')) return 'fashion';
    if (category.contains('Sức khỏe')) return 'wellness';
    if (category.contains('Giải trí')) return 'cinema';
    return 'mall';
  }

  String get description => isCafe
      ? 'Không gian cà phê ấm cúng, phù hợp gặp gỡ và làm việc. Bạn có thể nghỉ chân, trò chuyện cùng bạn bè sau khi mua sắm.'
      : 'Gợi ý trải nghiệm: khám phá sản phẩm, dịch vụ và những điểm dừng chân trong tòa nhà. Thông tin chi tiết sẽ được cập nhật từ cửa hàng.';

  List<BuildingReview> get reviews => [
    BuildingReview(
      name: 'Minh Anh',
      initials: 'MA',
      dateLabel: '2 ngày trước',
      stars: 5,
      comment: isCafe
          ? 'Không gian yên tĩnh, cà phê thơm. Nhân viên thân thiện.'
          : 'Không gian dễ tìm, dịch vụ thân thiện. Một điểm dừng chân đáng ghé khi đến tòa nhà.',
      photos: isCafe ? [photos[1], photos[0]] : photos,
    ),
    BuildingReview(
      name: 'Thu Nguyễn',
      initials: 'TN',
      dateLabel: '5 ngày trước',
      stars: 4,
      comment:
          'Không gian sáng và gọn gàng. Cuối tuần hơi đông, nên ghé sớm để có trải nghiệm thoải mái hơn.',
      photos: [photos.first],
    ),
  ];
}

class PoiDetailGallery extends StatelessWidget {
  const PoiDetailGallery({super.key, required this.photos});
  final List<BuildingPhoto> photos;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SizedBox(
        height: (MediaQuery.sizeOf(context).width * .49).clamp(155, 225),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 7, child: _tile(context, 0)),
                  if (photos.length > 1) ...[
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 3,
                      child: photos.length > 2
                          ? Column(
                              children: [
                                Expanded(child: _tile(context, 1)),
                                const SizedBox(height: 6),
                                Expanded(child: _tile(context, 2)),
                              ],
                            )
                          : _tile(context, 1),
                    ),
                  ],
                ],
              ),
              Positioned(
                left: 8,
                bottom: 8,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: WayFloTokens.mediaShadow,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      photos.any((p) => p.isMock)
                          ? 'Ảnh minh họa'
                          : '${photos.length} ảnh',
                      style: const TextStyle(
                        fontSize: WayFloTypography.smallLabelSize,
                        color: WayFloTokens.bgPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _tile(BuildContext context, int index) => Semantics(
    button: true,
    label: 'Xem ảnh địa điểm ${index + 1}',
    child: InkWell(
      onTap: () => openBuildingPhotos(
        context,
        photos,
        initialIndex: index,
        title: 'Ảnh địa điểm',
      ),
      child: SizedBox.expand(child: BuildingPhotoImage(photo: photos[index])),
    ),
  );
}

class PoiPreviewReviews extends StatelessWidget {
  const PoiPreviewReviews({
    super.key,
    required this.content,
    required this.name,
  });
  final PoiPreviewContent content;
  final String name;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LayoutBuilder(
        builder: (context, box) {
          final children = <Widget>[
            const Text(
              'Đánh giá khách hàng',
              style: TextStyle(
                fontSize: WayFloTypography.bodySize,
                fontWeight: WayFloTypography.bold,
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => ContinuousPageScaffold(
                    appBar: AppBar(title: const Text('Đánh giá khách hàng')),
                    body: StoreCatalogBackdrop(
                      child: SafeArea(
                        child: ListView(
                          padding: const EdgeInsets.all(20),
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: WayFloTypography.title3Size,
                                fontWeight: WayFloTypography.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Nội dung minh họa · Chưa phải đánh giá thật',
                            ),
                            const SizedBox(height: 24),
                            for (final review in content.reviews) ...[
                              PoiReviewTile(review: review),
                              const Divider(height: 40),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              child: const Text('Xem tất cả'),
            ),
          ];
          return MediaQuery.textScalerOf(context).scale(14) > 20 ||
                  box.maxWidth < 310
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: children,
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: children,
                );
        },
      ),
      const Text(
        'Nội dung đánh giá minh họa',
        style: TextStyle(
          fontSize: WayFloTypography.captionSize,
          color: WayFloTokens.textMuted,
        ),
      ),
      const SizedBox(height: 16),
      PoiReviewTile(review: content.reviews.first),
    ],
  );
}

class PoiReviewTile extends StatelessWidget {
  const PoiReviewTile({super.key, required this.review});
  final BuildingReview review;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DashProfileAvatar(
            url: review.avatarUrl,
            initials: review.initials,
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  review.name,
                  style: const TextStyle(
                    fontSize: WayFloTypography.subheadlineSize,
                    fontWeight: WayFloTypography.semibold,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${review.stars},0',
                      style: const TextStyle(
                        fontSize: WayFloTypography.captionSize,
                      ),
                    ),
                    BuildingRatingStars(
                      rating: review.stars.toDouble(),
                      size: 14,
                    ),
                    Text(
                      '· ${review.dateLabel}',
                      style: const TextStyle(
                        fontSize: WayFloTypography.captionSize,
                        color: WayFloTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Text(
        review.comment,
        style: const TextStyle(
          fontSize: WayFloTypography.compactBodySize,
          height: 1.5,
        ),
      ),
      if (review.photos.isNotEmpty) ...[
        const SizedBox(height: 12),
        SizedBox(
          height: 100,
          child: Row(
            children: [
              for (var i = 0; i < review.photos.length && i < 2; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'Xem ảnh ${i + 1} trong đánh giá của ${review.name}',
                    child: InkWell(
                      onTap: () => openBuildingPhotos(
                        context,
                        review.photos,
                        initialIndex: i,
                        title: 'Ảnh đánh giá minh họa',
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox.expand(
                          child: BuildingPhotoImage(
                            photo: review.photos[i],
                            decodeWidth: 500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ],
  );
}

class PoiDetailRating extends StatelessWidget {
  const PoiDetailRating({super.key, this.rating, this.count});
  final double? rating;
  final int? count;
  @override
  Widget build(BuildContext context) {
    final real = rating != null && rating! >= 0 && rating! <= 5;
    final value = real ? rating! : 4.5;
    return Wrap(
      spacing: 6,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          value.toStringAsFixed(1).replaceAll('.', ','),
          style: const TextStyle(
            fontSize: WayFloTypography.compactBodySize,
            fontWeight: WayFloTypography.semibold,
          ),
        ),
        BuildingRatingStars(rating: value, size: 14),
        Text(
          real
              ? (count == null ? '' : '($count đánh giá)')
              : '(2 đánh giá) · Minh họa',
          style: const TextStyle(
            fontSize: WayFloTypography.smallLabelSize,
            color: WayFloTokens.textMuted,
          ),
        ),
      ],
    );
  }
}
