import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:wayflo_mobile/features/reviews/presentation/review_report_sheet.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_profile.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
import '../../data/models/building_review.dart';
import 'building_photo_gallery.dart';

const _ink = WayFloTokens.ink,
    _muted = WayFloTokens.textMuted,
    _blue = WayFloTokens.actionBlue;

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
              color: WayFloTokens.warning,
            ),
        ],
      ),
    ),
  );
}

Future<void> _openReviews(
  BuildContext context,
  String buildingName,
  BuildingReviewCollection reviews, {
  String? myReviewId,
  VoidCallback? onEditMyReview,
  VoidCallback? onDeleteMyReview,
  VoidCallback? onWriteReview,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(
    builder: (_) => _BuildingReviewsPage(
      buildingName: buildingName,
      reviews: reviews,
      myReviewId: myReviewId,
      onEditMyReview: onEditMyReview,
      onDeleteMyReview: onDeleteMyReview,
      onWriteReview: onWriteReview,
    ),
  ),
);

class BuildingRatingSummary extends StatelessWidget {
  const BuildingRatingSummary({
    super.key,
    required this.buildingName,
    required this.reviews,
    this.openOnTap = true,
    this.padding = const EdgeInsets.symmetric(vertical: 14),
  });
  final String buildingName;
  final BuildingReviewCollection reviews;
  final bool openOnTap;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: reviews.items.isEmpty || !openOnTap
        ? null
        : () => _openReviews(context, buildingName, reviews),
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: padding,
      child: reviews.items.isEmpty
          ? const Text(
              'Chưa có đánh giá',
              style: TextStyle(
                fontSize: WayFloTypography.compactBodySize,
                color: _muted,
              ),
            )
          : Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  reviews.average.toStringAsFixed(1).replaceAll('.', ','),
                  style: const TextStyle(
                    fontSize: WayFloTypography.bodySize,
                    fontWeight: WayFloTypography.bold,
                    color: _ink,
                  ),
                ),
                BuildingRatingStars(rating: reviews.average),
                Text(
                  '(${reviews.count} đánh giá${reviews.isMock ? ' minh họa' : ''})',
                  style: const TextStyle(
                    fontSize: WayFloTypography.footnoteSize,
                    color: _muted,
                  ),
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
    this.myReviewId,
    this.onEditMyReview,
    this.onDeleteMyReview,
    this.onWriteReview,
    this.hasOwnReview = false,
    this.minimalPreview = false,
    this.previewLimit = 1,
    this.centeredPrompt = false,
    this.emptyMessage = 'Chưa có đánh giá cho tòa nhà này.',
    this.onRate,
    this.reviewPromptImageUrl,
    this.reviewPromptInitials = 'WF',
    this.reviewPromptTitle = 'Đánh giá tòa nhà này',
    this.poiStyle = false,
    this.externalRating,
    this.externalReviewCount,
  });
  final String buildingName;
  final BuildingReviewCollection reviews;
  final String? myReviewId;
  final VoidCallback? onEditMyReview;
  final VoidCallback? onDeleteMyReview;
  final VoidCallback? onWriteReview;
  final bool hasOwnReview;
  final bool minimalPreview;
  final int previewLimit;
  final bool centeredPrompt;
  final String emptyMessage;
  final ValueChanged<int>? onRate;
  final String? reviewPromptImageUrl;
  final String reviewPromptInitials;
  final String reviewPromptTitle;
  final bool poiStyle;
  final double? externalRating;
  final int? externalReviewCount;

  Future<void> _showAllReviews(BuildContext context) => _openReviews(
    context,
    buildingName,
    reviews,
    myReviewId: myReviewId,
    onEditMyReview: onEditMyReview,
    onDeleteMyReview: onDeleteMyReview,
    onWriteReview: onWriteReview,
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      LayoutBuilder(
        builder: (context, box) {
          if (poiStyle && reviews.items.isEmpty) {
            return const Text(
              'Đánh giá khách hàng',
              style: WayFloTypography.headline,
            );
          }
          final heading = Text(
            'Đánh giá khách hàng',
            style: poiStyle
                ? WayFloTypography.headline
                : const TextStyle(
                    fontSize: WayFloTypography.bodySize,
                    fontWeight: WayFloTypography.bold,
                    color: _ink,
                  ),
          );
          final action = TextButton(
            key: const ValueKey('all-building-reviews'),
            onPressed: () => _showAllReviews(context),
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
      if (reviews.items.isNotEmpty) ...[
        _BuildingRatingOverview(
          reviews: reviews,
          compact: true,
          showCounts: true,
        ),
        const SizedBox(height: 8),
      ],
      if (reviews.items.isEmpty && externalRating != null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                externalRating!.toStringAsFixed(1).replaceAll('.', ','),
                style: const TextStyle(
                  fontSize: WayFloTypography.title1Size,
                  fontWeight: WayFloTypography.extraBold,
                  color: _ink,
                ),
              ),
              BuildingRatingStars(rating: externalRating!, size: 20),
              if (externalReviewCount != null)
                Text(
                  '· $externalReviewCount đánh giá trên Google',
                  style: const TextStyle(color: _muted),
                ),
            ],
          ),
        ),
      if (onRate != null) ...[
        Container(
          key: const ValueKey('write-building-review'),
          width: double.infinity,
          margin: const EdgeInsets.only(top: 18, bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: centeredPrompt
                ? WayFloTokens.transparent
                : poiStyle
                ? WayFloTokens.mapCanvas
                : WayFloTokens.selectedFill,
            borderRadius: poiStyle
                ? WayFloTokens.radiusCard
                : BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (centeredPrompt) ...[
                Center(
                  child: DashProfileAvatar(
                    url: reviewPromptImageUrl,
                    initials: reviewPromptInitials,
                    size: 48,
                  ),
                ),
                const SizedBox(height: WayFloTokens.space16),
                Center(
                  child: Text(
                    reviewPromptTitle,
                    textAlign: TextAlign.center,
                    style: WayFloTypography.title3,
                  ),
                ),
                const SizedBox(height: WayFloTokens.space8),
                const Center(
                  child: Text(
                    'Chọn số sao để viết đánh giá',
                    textAlign: TextAlign.center,
                    style: WayFloTypography.subheadline,
                  ),
                ),
                const SizedBox(height: WayFloTokens.space20),
                Row(
                  children: [
                    for (var rating = 1; rating <= 5; rating++)
                      Expanded(
                        child: IconButton(
                          tooltip: '$rating sao',
                          onPressed: () => onRate!(rating),
                          icon: const Icon(
                            Icons.star_border_rounded,
                            size: 32,
                            color: WayFloTokens.textSecondary,
                          ),
                        ),
                      ),
                  ],
                ),
              ] else ...[
                if (poiStyle)
                  Row(
                    children: [
                      DashProfileAvatar(
                        url: reviewPromptImageUrl,
                        initials: reviewPromptInitials,
                        size: 36,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              reviewPromptTitle,
                              style: WayFloTypography.headline,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Chọn số sao để viết đánh giá',
                              style: WayFloTypography.subheadline.copyWith(
                                color: WayFloTokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  Text(
                    reviewPromptTitle,
                    style: const TextStyle(
                      fontSize: WayFloTypography.cardTitleSize,
                      fontWeight: WayFloTypography.extraBold,
                      color: WayFloTokens.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Chọn số sao để viết đánh giá',
                    style: TextStyle(color: WayFloTokens.ink),
                  ),
                ],
                if (hasOwnReview && onWriteReview != null)
                  TextButton(
                    onPressed: onWriteReview,
                    child: const Text('Sửa đánh giá của bạn'),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (!poiStyle) ...[
                      DashProfileAvatar(
                        url: reviewPromptImageUrl,
                        initials: reviewPromptInitials,
                        size: 36,
                      ),
                      const SizedBox(width: 8),
                    ],
                    for (var rating = 1; rating <= 5; rating++)
                      Expanded(
                        child: IconButton(
                          tooltip: '$rating sao',
                          onPressed: () => onRate!(rating),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(minHeight: 44),
                          icon: Icon(
                            Icons.star_border_rounded,
                            size: 28,
                            color: poiStyle
                                ? WayFloTokens.brandBlue
                                : WayFloTokens.textMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ] else if (onWriteReview != null) ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('write-building-review'),
              onPressed: onWriteReview,
              icon: const Icon(Icons.edit_outlined, size: 20),
              label: Text(
                hasOwnReview ? 'Sửa đánh giá của bạn' : 'Viết đánh giá',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: _blue,
                minimumSize: const Size(0, 48),
                side: const BorderSide(color: WayFloTokens.lightAccent),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
      ],
      if (reviews.isMock)
        const Padding(
          padding: EdgeInsets.only(bottom: 14),
          child: Text(
            'Nội dung minh họa · Chưa phải đánh giá thật',
            style: TextStyle(
              fontSize: WayFloTypography.captionSize,
              color: _muted,
            ),
          ),
        ),
      if (reviews.items.isEmpty && externalRating == null)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Text(
            emptyMessage,
            textAlign: centeredPrompt ? TextAlign.center : TextAlign.start,
            style: const TextStyle(color: _muted),
          ),
        ),
      for (final (index, review)
          in reviews.items.take(previewLimit).indexed) ...[
        if (index > 0)
          const Divider(height: 24, color: WayFloTokens.borderSubtle),
        BuildingReviewTile(
          review: review,
          showReply: !minimalPreview,
          maxCommentLines: minimalPreview ? 1 : null,
          isMine: review.id == myReviewId,
          onEdit: review.id == myReviewId ? onEditMyReview : null,
          onDelete: review.id == myReviewId ? onDeleteMyReview : null,
        ),
      ],
      if (previewLimit > 1 &&
          (reviews.items.length > previewLimit || reviews.loadNext != null))
        Center(
          child: TextButton(
            onPressed: () => _showAllReviews(context),
            style: TextButton.styleFrom(
              foregroundColor: _blue,
              minimumSize: const Size(48, 48),
            ),
            child: const Text('Xem thêm'),
          ),
        ),
    ],
  );
}

class _BuildingRatingOverview extends StatelessWidget {
  const _BuildingRatingOverview({
    required this.reviews,
    this.compact = false,
    this.showCounts = true,
  });

  final BuildingReviewCollection reviews;
  final bool compact;
  final bool showCounts;

  @override
  Widget build(BuildContext context) {
    final counts = <int, int>{
      for (var star = 1; star <= 5; star++)
        star: reviews.items.where((review) => review.stars == star).length,
    };
    final loadedCount = reviews.items.length;
    final visibleStars = const [5, 4, 3, 2, 1];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: WayFloTokens.bgTint,
        border: Border.all(color: WayFloTokens.selectedFill),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 92,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reviews.average.toStringAsFixed(1).replaceAll('.', ','),
                  style: const TextStyle(
                    color: _ink,
                    fontSize: WayFloTypography.displayLargeSize,
                    height: 1,
                    fontWeight: WayFloTypography.extraBold,
                  ),
                ),
                const SizedBox(height: 8),
                BuildingRatingStars(rating: reviews.average, size: 17),
                const SizedBox(height: 6),
                Text(
                  '${reviews.count} đánh giá',
                  style: const TextStyle(
                    color: _muted,
                    fontSize: WayFloTypography.captionSize,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              children: [
                for (final star in visibleStars)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 38,
                          child: Text(
                            '$star sao',
                            style: const TextStyle(
                              color: _muted,
                              fontSize: WayFloTypography.captionSize,
                            ),
                          ),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                              minHeight: 7,
                              value: loadedCount == 0
                                  ? 0
                                  : counts[star]! / loadedCount,
                              color: _blue,
                              backgroundColor: WayFloTokens.selectedFill,
                            ),
                          ),
                        ),
                        if (showCounts) ...[
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 18,
                            child: Text(
                              '${counts[star]}',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                color: _muted,
                                fontSize: WayFloTypography.captionSize,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class BuildingReviewTile extends StatelessWidget {
  const BuildingReviewTile({
    super.key,
    required this.review,
    this.isMine = false,
    this.onEdit,
    this.onDelete,
    this.showReply = true,
    this.maxCommentLines,
  });
  final BuildingReview review;
  final bool isMine;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool showReply;
  final int? maxCommentLines;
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
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      review.name,
                      style: const TextStyle(
                        fontSize: WayFloTypography.subheadlineSize,
                        fontWeight: WayFloTypography.semibold,
                        color: _ink,
                      ),
                    ),
                    if (isMine)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: WayFloTokens.selectedFill,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Đánh giá của bạn',
                          style: TextStyle(
                            color: _blue,
                            fontSize: WayFloTypography.smallLabelSize,
                            fontWeight: WayFloTypography.semibold,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                if (review.poiId != null) ...[
                  Text(
                    'Trải nghiệm tại ${review.poiName?.trim().isNotEmpty == true ? review.poiName : 'Địa điểm không còn khả dụng'}',
                    style: const TextStyle(
                      fontSize: WayFloTypography.footnoteSize,
                      color: _blue,
                      fontWeight: WayFloTypography.medium,
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  review.dateLabel,
                  style: const TextStyle(
                    fontSize: WayFloTypography.captionSize,
                    color: _muted,
                  ),
                ),
                const SizedBox(height: 4),
                BuildingRatingStars(rating: review.stars.toDouble()),
              ],
            ),
          ),
          if ((isMine && (onEdit != null || onDelete != null)) ||
              (!isMine && review.id?.isNotEmpty == true))
            PopupMenuButton<_ReviewAction>(
              key: const ValueKey('my-review-menu'),
              tooltip: isMine
                  ? 'Tùy chọn đánh giá của bạn'
                  : 'Tùy chọn đánh giá',
              onSelected: (action) {
                if (action == _ReviewAction.edit) onEdit?.call();
                if (action == _ReviewAction.delete) onDelete?.call();
                if (action == _ReviewAction.report && review.id != null) {
                  showVisitorReviewReportSheet(context, reviewId: review.id!);
                }
              },
              itemBuilder: (context) => [
                if (!isMine && review.id?.isNotEmpty == true)
                  const PopupMenuItem(
                    value: _ReviewAction.report,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.flag_outlined, color: _blue),
                      title: Text('Báo cáo đánh giá'),
                    ),
                  ),
                if (onEdit != null)
                  const PopupMenuItem(
                    value: _ReviewAction.edit,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.edit_outlined, color: _blue),
                      title: Text('Sửa đánh giá'),
                    ),
                  ),
                if (onDelete != null)
                  const PopupMenuItem(
                    value: _ReviewAction.delete,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.delete_outline,
                        color: WayFloTokens.destructive,
                      ),
                      title: Text(
                        'Xóa đánh giá',
                        style: TextStyle(color: WayFloTokens.destructive),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
      const SizedBox(height: 10),
      Text(
        review.comment,
        maxLines: maxCommentLines,
        overflow: maxCommentLines == null ? null : TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: WayFloTypography.compactBodySize,
          height: 1.5,
          color: _ink,
        ),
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
      if (showReply && review.replyContent?.trim().isNotEmpty == true) ...[
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: WayFloTokens.bgSecondary,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                review.replyBy == 'STORE'
                    ? 'Phản hồi từ cửa hàng'
                    : 'Phản hồi từ ban quản lý',
                style: const TextStyle(
                  fontSize: WayFloTypography.footnoteSize,
                  fontWeight: WayFloTypography.semibold,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                review.replyContent!,
                style: const TextStyle(
                  fontSize: WayFloTypography.compactBodySize,
                  height: 1.5,
                  color: _ink,
                ),
              ),
              if (review.replyDateLabel?.isNotEmpty == true)
                Text(
                  review.replyDateLabel!,
                  style: const TextStyle(
                    fontSize: WayFloTypography.captionSize,
                    color: _muted,
                  ),
                ),
              if (review.replyToEarlierVersion)
                const Text(
                  'Phản hồi cho phiên bản đánh giá trước khi chỉnh sửa.',
                  style: TextStyle(
                    fontSize: WayFloTypography.captionSize,
                    color: _muted,
                  ),
                ),
            ],
          ),
        ),
      ],
    ],
  );
}

enum _ReviewAction { edit, delete, report }

class _BuildingReviewsPage extends StatefulWidget {
  const _BuildingReviewsPage({
    required this.buildingName,
    required this.reviews,
    this.myReviewId,
    this.onEditMyReview,
    this.onDeleteMyReview,
    this.onWriteReview,
  });
  final String buildingName;
  final BuildingReviewCollection reviews;
  final String? myReviewId;
  final VoidCallback? onEditMyReview;
  final VoidCallback? onDeleteMyReview;
  final VoidCallback? onWriteReview;
  @override
  State<_BuildingReviewsPage> createState() => _BuildingReviewsPageState();
}

class _BuildingReviewsPageState extends State<_BuildingReviewsPage> {
  late BuildingReviewCollection reviews = widget.reviews;
  String get buildingName => widget.buildingName;
  String? get myReviewId => widget.myReviewId;
  VoidCallback? get onEditMyReview => widget.onEditMyReview;
  VoidCallback? get onDeleteMyReview => widget.onDeleteMyReview;
  VoidCallback? get onWriteReview => widget.onWriteReview;
  int? _ratingFilter;
  bool _loadingMore = false;
  String? _loadError;

  Future<void> _loadMore() async {
    final loader = reviews.loadNext;
    if (loader == null || _loadingMore) return;
    setState(() {
      _loadingMore = true;
      _loadError = null;
    });
    try {
      final next = await loader();
      if (!mounted) return;
      final ids = reviews.items.map((r) => r.id).whereType<String>().toSet();
      setState(
        () => reviews = BuildingReviewCollection(
          items: [
            ...reviews.items,
            ...next.items.where((r) => r.id == null || ids.add(r.id!)),
          ],
          isMock: false,
          totalCount: next.totalCount ?? reviews.totalCount,
          ratingAverage: next.ratingAverage ?? reviews.ratingAverage,
          loadNext: next.loadNext,
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(
          () => _loadError = 'Không thể tải thêm đánh giá. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) => DashVisitorTheme(
    child: VisitorFlowScaffold(
      appBar: MapFlowAppBar(
        titleStyle: WayFloTypography.title1,
        title: 'Đánh giá khách hàng',
        subtitle: buildingName,
        height: MapFlowAppBar.heightFor(context),
        backLabel: 'Quay lại chi tiết tòa nhà',
        onBack: () => Navigator.pop(context),
      ),
      body: ColoredBox(
        color: WayFloTokens.transparent,
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _BuildingRatingOverview(reviews: reviews),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Tất cả'),
                    selected: _ratingFilter == null,
                    onSelected: (_) => setState(() => _ratingFilter = null),
                  ),
                  for (var star = 5; star >= 1; star--)
                    ChoiceChip(
                      label: Text('$star sao'),
                      selected: _ratingFilter == star,
                      onSelected: (_) => setState(() => _ratingFilter = star),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (reviews.isMock)
                const Padding(
                  padding: EdgeInsets.only(bottom: 20),
                  child: Text(
                    'Nội dung minh họa · Chưa phải đánh giá thật',
                    style: TextStyle(
                      fontSize: WayFloTypography.footnoteSize,
                      color: _muted,
                    ),
                  ),
                ),
              if (reviews.items.isEmpty)
                const Text('Chưa có đánh giá cho tòa nhà này.'),
              for (var index = 0; index < reviews.items.length; index++) ...[
                if (_ratingFilter == null ||
                    reviews.items[index].stars == _ratingFilter)
                  VisitorFlowCard(
                    child: BuildingReviewTile(
                      review: reviews.items[index],
                      isMine: reviews.items[index].id == myReviewId,
                      onEdit: reviews.items[index].id == myReviewId
                          ? onEditMyReview
                          : null,
                      onDelete: reviews.items[index].id == myReviewId
                          ? onDeleteMyReview
                          : null,
                    ),
                  ),
                const SizedBox(height: 12),
              ],
              if (_loadError != null)
                Text(
                  _loadError!,
                  style: const TextStyle(color: WayFloTokens.destructive),
                ),
              if (reviews.loadNext != null)
                TextButton(
                  onPressed: _loadingMore ? null : _loadMore,
                  child: Text(_loadingMore ? 'Đang tải…' : 'Xem thêm đánh giá'),
                ),
              if (onWriteReview != null) ...[
                const SizedBox(height: 8),
                FilledButton.icon(
                  onPressed: onWriteReview,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Viết đánh giá'),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
