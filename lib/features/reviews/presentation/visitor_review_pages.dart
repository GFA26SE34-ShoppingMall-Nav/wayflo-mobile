import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/reviews/presentation/review_reply.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart'
    show AppImageThumbnail;
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/reviews/data/review_source.dart';

String? _reviewRestrictionReason(Map<String, dynamic> summary) {
  final reason = summary['myReviewHiddenReason']?.toString().trim();
  if (reason?.isNotEmpty == true) return reason;
  final review = summary['myReview'];
  if (review is Map && review['status'] == 'HIDDEN') {
    final legacyReason = review['hiddenReason']?.toString().trim();
    return legacyReason?.isNotEmpty == true
        ? legacyReason
        : 'Đánh giá đã bị quản trị viên gỡ.';
  }
  return null;
}

Future<void> _showReviewRestriction(
  BuildContext context,
  String reason,
) => showDialog<void>(
  context: context,
  builder: (dialogContext) => Dialog(
    backgroundColor: WayFloTokens.bgPrimary,
    surfaceTintColor: WayFloTokens.transparent,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(WayFloTokens.radiusSheetValue),
      ),
    ),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Chưa thể đánh giá',
                    textAlign: TextAlign.center,
                    style: WayFloTypography.headline,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Bạn không thể đánh giá tại đây vì bài trước đã vi phạm quy tắc cộng đồng.',
                    textAlign: TextAlign.center,
                    style: WayFloTypography.body,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Lý do: $reason',
                    textAlign: TextAlign.center,
                    style: WayFloTypography.caption.copyWith(
                      color: WayFloTokens.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1, color: WayFloTokens.separatorOpaque),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: WayFloTokens.brandBlue,
                minimumSize: const Size(44, 48),
                textStyle: WayFloTypography.headline,
              ),
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Đã hiểu'),
            ),
          ),
        ],
      ),
    ),
  ),
);

/// Check access on the current screen before opening the composer.
Future<bool?> openVisitorReviewComposer(
  BuildContext context, {
  required String buildingId,
  String? poiId,
  required String placeName,
  required int initialRating,
  String? placeImageUrl,
  ReviewSource? source,
}) async {
  final reviews = source ?? AppDependencies.reviews;
  final navigator = Navigator.of(context, rootNavigator: true);
  final loadingRoute = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(
        child: Material(
          color: WayFloTokens.bgPrimary,
          borderRadius: WayFloTokens.radiusCard,
          child: Padding(
            padding: EdgeInsets.all(20),
            child: WayFloActivityIndicator(radius: 12),
          ),
        ),
      ),
    ),
  );
  navigator.push(loadingRoute);
  Map<String, dynamic> summary;
  try {
    summary = poiId == null
        ? await reviews.buildingSummary(buildingId)
        : await reviews.poiSummary(buildingId, poiId);
  } catch (_) {
    if (loadingRoute.isActive) navigator.removeRoute(loadingRoute);
    if (context.mounted) {
      AppTopNotification.showError(
        context,
        'Chưa kiểm tra được quyền đánh giá. Vui lòng thử lại.',
      );
    }
    return false;
  }
  if (loadingRoute.isActive) navigator.removeRoute(loadingRoute);
  if (!context.mounted) return false;
  final reason = _reviewRestrictionReason(summary);
  if (reason != null) {
    await _showReviewRestriction(context, reason);
    return false;
  }
  return Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => VisitorReviewComposerPage(
        buildingId: buildingId,
        poiId: poiId,
        placeName: placeName,
        initialRating: initialRating,
        placeImageUrl: placeImageUrl,
        source: reviews,
        initialSummary: summary,
      ),
    ),
  );
}

class VisitorReviewComposerPage extends StatefulWidget {
  const VisitorReviewComposerPage({
    super.key,
    required this.buildingId,
    this.poiId,
    required this.placeName,
    required this.initialRating,
    this.source,
    this.photoPicker,
    this.cameraPicker,
    this.placeImageUrl,
    this.initialSummary,
  });

  final Map<String, dynamic>? initialSummary;
  final String buildingId, placeName;
  final String? poiId;
  final int initialRating;
  final ReviewSource? source;
  final Future<List<XFile>> Function()? photoPicker;
  final Future<XFile?> Function()? cameraPicker;
  final String? placeImageUrl;

  @override
  State<VisitorReviewComposerPage> createState() =>
      _VisitorReviewComposerPageState();
}

class _VisitorReviewComposerPageState extends State<VisitorReviewComposerPage> {
  late int _rating = widget.initialRating.clamp(1, 5);
  final _comment = TextEditingController();
  bool _loadingExisting = true;
  bool _sending = false;
  String? _existingReviewId;
  String? _existingError;
  String? _hiddenReason;
  List<String>? _keepPhotoIds;
  final _photos = <Uint8List>[];
  List<String> _existingPhotoUrls = [];
  bool _picking = false;
  String? _photoError;

  ReviewSource get _source => widget.source ?? AppDependencies.reviews;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    setState(() {
      _loadingExisting = true;
      _existingError = null;
    });
    try {
      final poiId = widget.poiId;
      final summary =
          widget.initialSummary ??
          (poiId == null
              ? await _source.buildingSummary(widget.buildingId)
              : await _source.poiSummary(widget.buildingId, poiId));
      if (!mounted) return;
      final raw = summary['myReview'];
      final hiddenReason = _reviewRestrictionReason(summary);
      if (hiddenReason != null) {
        _hiddenReason = hiddenReason;
        await _showReviewRestriction(context, hiddenReason);
        if (mounted) Navigator.of(context).pop(false);
        return;
      }
      if (raw is Map) {
        final review = Map<String, dynamic>.from(raw);
        _existingReviewId = review['reviewId']?.toString();
        _rating = (review['rating'] as num?)?.toInt().clamp(1, 5) ?? _rating;
        _comment.text = review['content']?.toString() ?? '';
        final photos = review['photos'];
        _existingPhotoUrls = photos is List
            ? [
                for (final photo in photos)
                  if (photo is Map && photo['url'] != null)
                    photo['url'].toString(),
              ]
            : [];
        _keepPhotoIds = photos is List
            ? [
                for (final photo in photos)
                  if (photo is Map && photo['photoId'] != null)
                    photo['photoId'].toString(),
              ]
            : const [];
      }
    } catch (_) {
      if (mounted) {
        _existingError =
            'Chưa kiểm tra được đánh giá của bạn. Vui lòng thử lại trước khi gửi.';
      }
    } finally {
      if (mounted) setState(() => _loadingExisting = false);
    }
  }

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_hiddenReason != null) return;
    if (_sending || _picking || _loadingExisting || _existingError != null) {
      return;
    }
    setState(() => _sending = true);
    try {
      final input = ReviewWriteInput(
        rating: _rating,
        content: _comment.text.trim().isEmpty ? null : _comment.text.trim(),
        keepPhotoIds: _keepPhotoIds,
        photos: List.unmodifiable(_photos),
      );
      final existingId = _existingReviewId;
      if (existingId == null || existingId.isEmpty) {
        final poiId = widget.poiId;
        if (poiId == null) {
          await _source.createBuilding(widget.buildingId, input);
        } else {
          await _source.createPoi(widget.buildingId, poiId, input);
        }
      } else {
        await _source.update(existingId, input);
      }
      if (!mounted) return;
      AppTopNotification.showSuccess(
        context,
        existingId == null
            ? 'Đã gửi đánh giá. Cảm ơn bạn!'
            : 'Đã cập nhật đánh giá.',
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      if (error is AppException && error.details?['code'] == 'REVIEW_HIDDEN') {
        final reason = error.details?['reason']?.toString().trim();
        FocusScope.of(context).unfocus();
        setState(
          () => _hiddenReason = reason?.isNotEmpty == true
              ? reason
              : 'Đánh giá đã bị quản trị viên gỡ.',
        );
        await _showReviewRestriction(context, _hiddenReason!);
        if (mounted) Navigator.of(context).pop(false);
      } else {
        AppTopNotification.showError(
          context,
          'Chưa gửi được đánh giá. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _choosePhotoSource() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Chụp ảnh'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn từ thư viện'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (mounted && source != null) await _addPhotos(source);
  }

  Future<void> _addPhotos(ImageSource source) async {
    if (_picking || _sending || _loadingExisting || _existingError != null) {
      return;
    }
    final capacity = 3 - (_keepPhotoIds?.length ?? 0) - _photos.length;
    setState(() {
      _picking = true;
      _photoError = null;
    });
    try {
      final List<XFile> picked;
      if (source == ImageSource.camera) {
        final photo =
            await (widget.cameraPicker?.call() ??
                ImagePicker().pickImage(
                  source: ImageSource.camera,
                  maxWidth: 1600,
                  maxHeight: 1600,
                  imageQuality: 85,
                ));
        picked = photo == null ? [] : [photo];
      } else {
        picked =
            await (widget.photoPicker?.call() ??
                ImagePicker().pickMultiImage(
                  maxWidth: 1600,
                  maxHeight: 1600,
                  imageQuality: 85,
                ));
      }
      final accepted = <Uint8List>[];
      String? warning;
      for (final file in picked) {
        if (accepted.length >= capacity) {
          warning = 'Mỗi đánh giá tối đa 3 ảnh.';
          break;
        }
        if (await file.length() > 5 * 1024 * 1024) {
          warning = 'Mỗi ảnh không được vượt quá 5 MB.';
          continue;
        }
        final bytes = await file.readAsBytes();
        if (bytes.isEmpty ||
            bytes.length > 5 * 1024 * 1024 ||
            reviewPhotoExtension(bytes) == null) {
          warning = 'Chọn ảnh JPG, PNG hoặc WebP không quá 5 MB.';
          continue;
        }
        accepted.add(bytes);
      }
      if (mounted) {
        setState(() {
          _photos.addAll(accepted);
          _photoError = warning;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _photoError = source == ImageSource.camera
              ? 'Không mở được máy ảnh. Kiểm tra quyền truy cập rồi thử lại.'
              : 'Không mở được thư viện ảnh. Kiểm tra quyền truy cập rồi thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  String get _ratingLabel => const [
    'Rất không hài lòng',
    'Không hài lòng',
    'Bình thường',
    'Hài lòng',
    'Tuyệt vời!',
  ][_rating - 1];

  @override
  Widget build(BuildContext context) => ContinuousPageScaffold(
    backgroundColor: WayFloTokens.transparent,
    appBar: AppBar(
      backgroundColor: WayFloTokens.transparent,
      foregroundColor: WayFloTokens.brandBlue,
      scrolledUnderElevation: 0,
      centerTitle: false,
      title: Text(
        _hiddenReason == null ? 'Viết đánh giá' : 'Đánh giá đã bị gỡ',
        style: WayFloTypography.title1,
      ),
      toolbarHeight: 68,
      titleSpacing: WayFloTokens.space8,
      leading: AppBackButton(
        tooltip: 'Quay lại',
        onPressed: _sending || _picking
            ? null
            : () => Navigator.of(context).pop(false),
        enabled: !_sending && !_picking,
      ),
    ),
    bottomNavigationBar: _hiddenReason != null
        ? null
        : SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DecoratedBox(
                  decoration: const BoxDecoration(
                    borderRadius: WayFloTokens.radiusButton,
                    boxShadow: WayFloTokens.shadowSoft,
                  ),
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      backgroundColor: WayFloTokens.actionBlue,
                      foregroundColor: WayFloTokens.bgPrimary,
                      textStyle: WayFloTypography.headline,
                      shape: const RoundedRectangleBorder(
                        borderRadius: WayFloTokens.radiusButton,
                      ),
                    ),
                    onPressed:
                        _sending ||
                            _picking ||
                            _loadingExisting ||
                            _existingError != null
                        ? null
                        : _submit,
                    child: _sending
                        ? const SizedBox.square(
                            dimension: 18,
                            child: WayFloActivityIndicator(radius: 8),
                          )
                        : Text(
                            _existingReviewId == null
                                ? 'Gửi đánh giá'
                                : 'Cập nhật đánh giá',
                          ),
                  ),
                ),
                const SizedBox(height: WayFloTokens.space4),
                TextButton(
                  onPressed: _sending || _picking
                      ? null
                      : () => Navigator.of(context).pop(false),
                  style: TextButton.styleFrom(
                    foregroundColor: WayFloTokens.textPrimary,
                    minimumSize: const Size.fromHeight(
                      WayFloTokens.minimumTouchTarget,
                    ),
                    textStyle: WayFloTypography.headline,
                  ),
                  child: const Text('Để sau'),
                ),
              ],
            ),
          ),
    body: _hiddenReason != null
        ? const SizedBox.shrink()
        : SafeArea(
            top: false,
            bottom: false,
            child: ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: WayFloTokens.radiusControl,
                      child: SizedBox.square(
                        dimension:
                            WayFloTokens.controlHeight + WayFloTokens.space8,
                        child: widget.placeImageUrl == null
                            ? _placeImageFallback
                            : WayFloNetworkImage(
                                widget.placeImageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _placeImageFallback,
                              ),
                      ),
                    ),
                    const SizedBox(width: WayFloTokens.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.placeName,
                            style: WayFloTypography.headline,
                          ),
                          const SizedBox(height: WayFloTokens.space4),
                          Text(
                            widget.poiId == null
                                ? 'Đánh giá tòa nhà'
                                : 'Đánh giá địa điểm',
                            style: WayFloTypography.body.copyWith(
                              color: WayFloTokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: WayFloTokens.space32),
                if (_loadingExisting)
                  const WayFloLoading(label: 'Đang tải đánh giá…'),
                const Text(
                  'Trải nghiệm của bạn thế nào?',
                  style: WayFloTypography.headline,
                ),
                const SizedBox(height: WayFloTokens.space12),
                Semantics(
                  label: 'Đã chọn $_rating sao',
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var value = 1; value <= 5; value++)
                        SizedBox(
                          width: WayFloTokens.minimumTouchTarget,
                          height: WayFloTokens.controlHeight,
                          child: IconButton(
                            tooltip: '$value sao',
                            padding: EdgeInsets.zero,
                            onPressed: _sending || _picking || _loadingExisting
                                ? null
                                : () => setState(() => _rating = value),
                            icon: Icon(
                              value <= _rating
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              size: 32,
                              color: WayFloTokens.ratingStar,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: WayFloTokens.space4),
                Text(
                  '$_rating sao · $_ratingLabel',
                  textAlign: TextAlign.center,
                  style: WayFloTypography.body.copyWith(
                    color: WayFloTokens.textSecondary,
                  ),
                ),
                const SizedBox(height: WayFloTokens.space28),
                if (_existingError != null) ...[
                  Text(
                    _existingError!,
                    style: WayFloTypography.footnote.copyWith(
                      color: WayFloTokens.destructive,
                    ),
                  ),
                  TextButton(
                    onPressed: _loadExisting,
                    child: const Text('Thử lại'),
                  ),
                ],
                const Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: WayFloTokens.space8,
                  runSpacing: WayFloTokens.space4,
                  children: [
                    Text('Nhận xét', style: WayFloTypography.headline),
                    Text('Không bắt buộc', style: WayFloTypography.caption),
                  ],
                ),
                const SizedBox(height: WayFloTokens.space12),
                TextField(
                  controller: _comment,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  enabled: !_sending && !_loadingExisting,
                  minLines: 5,
                  maxLines: 8,
                  maxLength: 1000,
                  style: WayFloTypography.body,
                  decoration: InputDecoration(
                    hintText: 'Chia sẻ về không gian, tiện ích và dịch vụ…',
                    filled: true,
                    fillColor: WayFloTokens.glassSurface,
                    hintStyle: WayFloTypography.body.copyWith(
                      color: WayFloTokens.textSecondary,
                    ),
                    counterStyle: WayFloTypography.caption,
                    contentPadding: EdgeInsets.all(WayFloTokens.space16),
                    border: OutlineInputBorder(
                      borderRadius: WayFloTokens.radiusControl,
                      borderSide: BorderSide(color: WayFloTokens.separator),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: WayFloTokens.radiusControl,
                      borderSide: BorderSide(color: WayFloTokens.separator),
                    ),
                  ),
                ),
                const SizedBox(height: WayFloTokens.space20),
                const Text('Ảnh trải nghiệm', style: WayFloTypography.headline),
                const SizedBox(height: WayFloTokens.space12),
                TextButton.icon(
                  key: const ValueKey('add-review-photos'),
                  onPressed:
                      _picking ||
                          _sending ||
                          _loadingExisting ||
                          _existingError != null
                      ? null
                      : _choosePhotoSource,
                  icon: const Icon(Icons.add_a_photo_outlined),
                  label: Text(_picking ? 'Đang chọn…' : 'Thêm ảnh'),
                  style: TextButton.styleFrom(
                    minimumSize: const Size.fromHeight(
                      WayFloTokens.minimumTouchTarget,
                    ),
                    backgroundColor: WayFloTokens.accentOverlay,
                    foregroundColor: WayFloTokens.actionBlue,
                    textStyle: WayFloTypography.headline,
                    side: const BorderSide(color: WayFloTokens.brandBlue),
                    shape: const RoundedRectangleBorder(
                      borderRadius: WayFloTokens.radiusControl,
                    ),
                  ),
                ),
                if (_photoError != null) ...[
                  const SizedBox(height: WayFloTokens.space8),
                  Text(
                    _photoError!,
                    style: WayFloTypography.footnote.copyWith(
                      color: WayFloTokens.destructive,
                    ),
                  ),
                ],
                if (_existingPhotoUrls.isNotEmpty || _photos.isNotEmpty) ...[
                  const SizedBox(height: WayFloTokens.space12),
                  Wrap(
                    spacing: WayFloTokens.space8,
                    runSpacing: WayFloTokens.space8,
                    children: [
                      for (final url in _existingPhotoUrls)
                        ClipRRect(
                          borderRadius: WayFloTokens.radiusControl,
                          child: WayFloNetworkImage(
                            url,
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const SizedBox(
                              width: 72,
                              height: 72,
                              child: Icon(Icons.image_outlined),
                            ),
                          ),
                        ),
                      for (var i = 0; i < _photos.length; i++)
                        SizedBox(
                          width: 80,
                          height: 80,
                          child: Stack(
                            children: [
                              Positioned(
                                left: 0,
                                top: 0,
                                child: ClipRRect(
                                  borderRadius: WayFloTokens.radiusControl,
                                  child: Image.memory(
                                    _photos[i],
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const SizedBox(
                                      width: 72,
                                      height: 72,
                                      child: Icon(Icons.broken_image_outlined),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 0,
                                right: 0,
                                child: IconButton.filled(
                                  tooltip: 'Bỏ ảnh ${i + 1}',
                                  style: IconButton.styleFrom(
                                    backgroundColor: WayFloTokens.bgElevated,
                                    foregroundColor: WayFloTokens.textSecondary,
                                    minimumSize: const Size(28, 28),
                                    padding: const EdgeInsets.all(4),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  iconSize: 18,
                                  onPressed: _sending || _picking
                                      ? null
                                      : () =>
                                            setState(() => _photos.removeAt(i)),
                                  icon: const Icon(Icons.close),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
  );

  Widget get _placeImageFallback => ColoredBox(
    color: WayFloTokens.bgTint,
    child: Icon(
      widget.poiId == null
          ? Icons.apartment_rounded
          : Icons.storefront_outlined,
      color: WayFloTokens.brandBlue,
    ),
  );
}

class VisitorMyReviewsPage extends StatefulWidget {
  const VisitorMyReviewsPage({super.key, this.source});

  final ReviewSource? source;

  @override
  State<VisitorMyReviewsPage> createState() => _VisitorMyReviewsPageState();
}

class _VisitorMyReviewsPageState extends State<VisitorMyReviewsPage> {
  bool _loading = true, _loadingMore = false, _hasMore = false;
  int _page = 0, _request = 0;
  String? _moreError;
  String? _error;
  String? _buildingId;
  List<Map<String, dynamic>> _items = const [];

  ReviewSource get _source => widget.source ?? AppDependencies.reviews;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _loadingMore = false;
      _moreError = null;
      _error = null;
    });
    try {
      final items = await _source.mine(size: 20);
      if (mounted && request == _request) {
        setState(() {
          _items = items;
          if (!items.any(
            (item) => item['buildingId']?.toString() == _buildingId,
          )) {
            _buildingId = null;
          }
          _page = 0;
          _hasMore = items.length == 20;
          _moreError = null;
        });
      }
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _error = 'Chưa tải được đánh giá của bạn.');
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    final request = _request, page = _page + 1;
    setState(() {
      _loadingMore = true;
      _moreError = null;
    });
    try {
      final items = await _source.mine(page: page, size: 20);
      if (!mounted || request != _request) return;
      setState(() {
        final ids = _items.map((e) => e['reviewId']).toSet();
        _items = [..._items, ...items.where((e) => ids.add(e['reviewId']))];
        _page = page;
        _hasMore = items.length == 20;
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _moreError = 'Chưa tải được đánh giá tiếp theo.');
      }
    } finally {
      if (mounted && request == _request) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final buildings = <String, String>{
      for (final item in _items)
        if (item['buildingId']?.toString().isNotEmpty == true &&
            item['buildingName']?.toString().trim().isNotEmpty == true)
          item['buildingId'].toString(): item['buildingName'].toString(),
    };
    final visible = _buildingId == null
        ? _items
        : _items
              .where((item) => item['buildingId']?.toString() == _buildingId)
              .toList();

    return _MyReviewPage(
      title: 'Đánh giá của tôi',
      child: WayFloRefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            if (!_loading && _error == null && _items.isNotEmpty) ...[
              if (buildings.length > 1) ...[
                WayFloFilterDropdown<String>(
                  key: const ValueKey('my-review-building-filter'),
                  semanticLabel: 'Lọc theo tòa nhà',
                  value: buildings.containsKey(_buildingId) ? _buildingId! : '',
                  items: {'': 'Tất cả tòa nhà', ...buildings},
                  onChanged: buildings.isEmpty
                      ? null
                      : (value) => setState(
                          () => _buildingId = value == '' ? null : value,
                        ),
                ),
                const SizedBox(height: WayFloTokens.space20),
              ],
              Text(
                '${visible.length} đánh giá${_hasMore ? ' đã tải' : ''}',
                style: WayFloTypography.subheadline,
              ),
              const SizedBox(height: WayFloTokens.space16),
            ],
            if (_loading)
              const Center(child: WayFloLoading(label: 'Đang tải đánh giá…'))
            else if (_error != null)
              _ReviewState(
                icon: Icons.cloud_off_outlined,
                title: 'Không thể tải đánh giá',
                message: _error!,
                onRetry: _load,
              )
            else if (_items.isEmpty)
              const _ReviewState(
                icon: Icons.star_border_rounded,
                title: 'Bạn chưa có đánh giá nào',
                message:
                    'Sau khi ghé một tòa nhà hoặc cửa hàng, đánh giá của bạn sẽ xuất hiện tại đây.',
              )
            else
              for (final review in visible)
                _ReviewListCard(
                  review: review,
                  onTap: () async {
                    final changed = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => VisitorReviewDetailPage(
                          reviewId: review['reviewId']?.toString() ?? '',
                          source: _source,
                          initialReview: review,
                          onUpdated: (updated) {
                            if (!mounted) return;
                            setState(() {
                              _items = [
                                for (final item in _items)
                                  item['reviewId'] == updated['reviewId']
                                      ? updated
                                      : item,
                              ];
                            });
                          },
                        ),
                      ),
                    );
                    if (changed == true && mounted) await _load();
                  },
                ),
            if (_loadingMore)
              const Center(child: WayFloLoading(label: 'Đang tải đánh giá…')),
            if (_moreError != null)
              _ReviewState(
                icon: Icons.cloud_off_outlined,
                title: 'Chưa tải thêm được',
                message: _moreError!,
                onRetry: _loadMore,
              ),
            if (!_loading &&
                _error == null &&
                _hasMore &&
                !_loadingMore &&
                _moreError == null)
              TextButton(
                onPressed: _loadMore,
                child: const Text('Xem thêm đánh giá'),
              ),
          ],
        ),
      ),
    );
  }
}

class VisitorReviewDetailPage extends StatefulWidget {
  const VisitorReviewDetailPage({
    super.key,
    required this.reviewId,
    this.source,
    this.focusReply = false,
    this.initialReview,
    this.onUpdated,
  });

  final String reviewId;
  final bool focusReply;
  final ReviewSource? source;
  final Map<String, dynamic>? initialReview;
  final ValueChanged<Map<String, dynamic>>? onUpdated;

  @override
  State<VisitorReviewDetailPage> createState() =>
      _VisitorReviewDetailPageState();
}

class _VisitorReviewDetailPageState extends State<VisitorReviewDetailPage> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _review;
  bool _deleting = false;
  final _replyKey = GlobalKey();
  bool _focusedReply = false;

  ReviewSource get _source => widget.source ?? AppDependencies.reviews;

  @override
  void initState() {
    super.initState();
    _review = widget.initialReview;
    _load();
  }

  Future<void> _load() async {
    if (widget.reviewId.isEmpty) {
      setState(() {
        _loading = false;
        _error = 'Thông báo chưa có mã đánh giá.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final review = await _source.detail(widget.reviewId);
      if (mounted) setState(() => _review = review);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Chưa tải được chi tiết đánh giá.');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        if (widget.focusReply && !_focusedReply && _review?['reply'] is Map) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final replyContext = _replyKey.currentContext;
            if (mounted && replyContext != null) {
              _focusedReply = true;
              Scrollable.ensureVisible(replyContext, alignment: 0.1);
            }
          });
        }
      }
    }
  }

  Future<void> _edit() async {
    final review = _review;
    if (review == null) return;
    final buildingId = review['buildingId']?.toString() ?? '';
    final poiId = review['poiId']?.toString() ?? '';
    if (buildingId.isEmpty || poiId.isEmpty) return;
    final changed = await openVisitorReviewComposer(
      context,
      buildingId: buildingId,
      poiId: poiId,
      placeName: _target(review),
      initialRating: (review['rating'] as num?)?.toInt() ?? 5,
      source: _source,
    );
    if (changed == true && mounted) {
      await _load();
      final updated = _review;
      if (mounted && _error == null && updated != null) {
        widget.onUpdated?.call(updated);
      }
    }
  }

  Future<void> _delete() async {
    if (_deleting || widget.reviewId.isEmpty) return;
    final confirmed = await confirmVisitorAction(
      context,
      title: 'Xóa đánh giá?',
      message: 'Bạn không thể khôi phục đánh giá đã xóa.',
      confirmLabel: 'Xóa đánh giá',
      cancelLabel: 'Hủy',
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await _source.delete(widget.reviewId);
      if (!mounted) return;
      AppTopNotification.showSuccess(context, 'Đã xóa đánh giá.');
      Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Chưa xóa được đánh giá. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final review = _review;
    final canManage =
        review != null &&
        review['mine'] != false &&
        review['status'] != 'HIDDEN' &&
        review['poiId']?.toString().isNotEmpty == true;
    return _MyReviewPage(
      title: 'Chi tiết đánh giá',
      action: canManage
          ? PopupMenuButton<String>(
              tooltip: 'Tùy chọn đánh giá',
              enabled: !_deleting && !_loading && _error == null,
              padding: EdgeInsets.zero,
              icon: const _ReviewMenuGlass(),
              onSelected: (action) => action == 'edit' ? _edit() : _delete(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Sửa đánh giá')),
                PopupMenuItem(value: 'delete', child: Text('Xóa đánh giá')),
              ],
            )
          : null,
      child: WayFloRefreshIndicator(
        onRefresh: _load,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_loading && review == null)
                const Center(child: WayFloLoading(label: 'Đang tải đánh giá…')),
              if (_error != null)
                _ReviewState(
                  icon: Icons.error_outline,
                  title: review == null
                      ? 'Không thể mở đánh giá'
                      : 'Chưa cập nhật được đánh giá',
                  message: _error!,
                  onRetry: _load,
                ),
              if (review != null) ...[
                _ReviewTarget(review: review),
                const SizedBox(height: WayFloTokens.space20),
                _ReviewGlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        review['mine'] == false
                            ? 'Nội dung đánh giá'
                            : 'Đánh giá của bạn',
                        style: WayFloTypography.title2,
                      ),
                      const SizedBox(height: WayFloTokens.space12),
                      _ReviewRating(review: review),
                      _ReviewContent(review: review, photoSize: 112),
                    ],
                  ),
                ),
                if (review['status'] == 'HIDDEN') ...[
                  const SizedBox(height: WayFloTokens.space16),
                  _ReviewModerationCard(review: review),
                ],
                const SizedBox(height: WayFloTokens.space24),
                Text(
                  'Phản hồi',
                  key: _replyKey,
                  style: WayFloTypography.title2,
                ),
                const SizedBox(height: WayFloTokens.space12),
                if (review['reply'] case final Map reply)
                  _ReviewGlassCard(
                    child: _ReplyCard(reply: reply, review: review),
                  )
                else if (!_loading && _error == null)
                  const _ReviewGlassCard(child: _ReviewReplyStatus()),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewGlassCard extends StatelessWidget {
  const _ReviewGlassCard({required this.child, this.onTap, this.semanticLabel});
  final Widget child;
  final VoidCallback? onTap;
  final String? semanticLabel;
  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    label: semanticLabel,
    child: LiquidGlassSurface(
      borderRadius: WayFloTokens.radiusCard,
      tint: WayFloTokens.bgPrimary,
      blurSigma: 12,
      boxShadow: WayFloTokens.shadowControl,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: WayFloTokens.radiusCard,
          child: Padding(
            padding: const EdgeInsets.all(WayFloTokens.space16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class _ReviewMenuGlass extends StatelessWidget {
  const _ReviewMenuGlass();
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: WayFloTokens.minimumTouchTarget,
    child: LiquidGlassSurface(
      borderRadius: BorderRadius.circular(WayFloTokens.minimumTouchTarget / 2),
      tint: WayFloTokens.glassTint,
      boxShadow: WayFloTokens.shadowControl,
      child: const Icon(
        Icons.more_vert_rounded,
        size: 24,
        color: WayFloTokens.brandBlue,
      ),
    ),
  );
}

class _MyReviewPage extends StatelessWidget {
  const _MyReviewPage({required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => ContinuousPageBackground(
    child: Scaffold(
      backgroundColor: WayFloTokens.transparent,
      appBar: WayFloAppBar(
        backgroundColor: WayFloTokens.transparent,
        actions: [
          if (action != null)
            Padding(
              padding: const EdgeInsets.only(right: WayFloTokens.space16),
              child: action!,
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Text(title, style: WayFloTypography.title1),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    ),
  );
}

class _ReviewListCard extends StatelessWidget {
  const _ReviewListCard({required this.review, required this.onTap});
  final Map<String, dynamic> review;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: WayFloTokens.space16),
    child: _ReviewGlassCard(
      onTap: onTap,
      semanticLabel: 'Xem chi tiết đánh giá tại ${_target(review)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: _ReviewTarget(review: review)),
              const Icon(
                Icons.chevron_right_rounded,
                color: WayFloTokens.brandBlue,
              ),
            ],
          ),
          const SizedBox(height: WayFloTokens.space12),
          _ReviewRating(review: review),
          _ReviewContent(review: review, photoSize: 88, compact: true),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: WayFloTokens.space12),
            child: Divider(height: 1, color: WayFloTokens.borderSubtle),
          ),
          Wrap(
            spacing: WayFloTokens.space16,
            runSpacing: WayFloTokens.space8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (review['status'] == 'HIDDEN')
                Text(
                  'Đã bị gỡ',
                  style: WayFloTypography.subheadline.copyWith(
                    color: WayFloTokens.destructive,
                  ),
                ),
              _ReviewReplyStatus(replied: review['reply'] is Map),
            ],
          ),
        ],
      ),
    ),
  );
}

class _ReviewReplyStatus extends StatelessWidget {
  const _ReviewReplyStatus({this.replied = false});
  final bool replied;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(
        Icons.chat_bubble_outline_rounded,
        size: 20,
        color: WayFloTokens.brandBlue,
      ),
      const SizedBox(width: WayFloTokens.space12),
      Flexible(
        child: Text(
          replied ? 'Đã phản hồi' : 'Chưa có phản hồi',
          style: WayFloTypography.subheadline,
        ),
      ),
    ],
  );
}

class _ReviewRating extends StatelessWidget {
  const _ReviewRating({required this.review});
  final Map<String, dynamic> review;

  @override
  Widget build(BuildContext context) => Wrap(
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: WayFloTokens.space12,
    runSpacing: WayFloTokens.space8,
    children: [
      _Stars(value: (review['rating'] as num?)?.toInt() ?? 0),
      _ReviewDate(value: review['createdAt'], separated: true),
    ],
  );
}

class _ReviewModerationCard extends StatelessWidget {
  const _ReviewModerationCard({required this.review});
  final Map<String, dynamic> review;

  @override
  Widget build(BuildContext context) {
    final reason = review['hiddenReason']?.toString().trim();
    return _ReviewGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Đã bị gỡ',
            style: WayFloTypography.subheadline.copyWith(
              color: WayFloTokens.destructive,
            ),
          ),
          const SizedBox(height: WayFloTokens.space8),
          const Text('Lý do gỡ đánh giá', style: WayFloTypography.headline),
          const SizedBox(height: WayFloTokens.space8),
          Text(
            reason?.isNotEmpty == true
                ? reason!
                : 'Đánh giá đã bị quản trị viên gỡ.',
            style: WayFloTypography.body.copyWith(
              color: WayFloTokens.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewTarget extends StatelessWidget {
  const _ReviewTarget({required this.review});
  final Map<String, dynamic> review;

  @override
  Widget build(BuildContext context) {
    final isPoi =
        review['target'] == 'POI' ||
        review['poiId']?.toString().isNotEmpty == true ||
        review['poiName']?.toString().isNotEmpty == true;
    final logo = review[isPoi ? 'poiLogoUrl' : 'buildingLogoUrl']
        ?.toString()
        .trim();
    final fallback = Icon(
      isPoi ? Icons.storefront_outlined : Icons.apartment_rounded,
      color: WayFloTokens.brandBlue,
      size: 28,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          key: ValueKey(isPoi ? 'review-poi-logo' : 'review-building-logo'),
          width: 52,
          height: 52,
          padding: const EdgeInsets.all(WayFloTokens.space4),
          decoration: BoxDecoration(
            color: WayFloTokens.bgPrimary,
            borderRadius: WayFloTokens.radiusControl,
            border: Border.all(color: WayFloTokens.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: logo == null || logo.isEmpty
              ? fallback
              : WayFloNetworkImage(
                  logo,
                  isLogo: true,
                  cacheWidth: 156,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => fallback,
                ),
        ),
        const SizedBox(width: WayFloTokens.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_target(review), style: WayFloTypography.title2),
              const SizedBox(height: WayFloTokens.space4),
              Text(
                isPoi ? 'Địa điểm' : 'Đánh giá tòa nhà',
                style: WayFloTypography.subheadline,
              ),
              if (isPoi &&
                  review['buildingName']?.toString().isNotEmpty == true)
                Text(
                  review['buildingName'].toString(),
                  style: WayFloTypography.caption,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewDate extends StatelessWidget {
  const _ReviewDate({required this.value, this.separated = false});
  final Object? value;
  final bool separated;

  @override
  Widget build(BuildContext context) {
    final label = _date(value);
    if (label.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: separated
          ? const BoxDecoration(
              border: Border(left: BorderSide(color: WayFloTokens.separator)),
            )
          : null,
      padding: separated
          ? const EdgeInsets.only(left: WayFloTokens.space12)
          : null,
      child: Text(label, style: WayFloTypography.subheadline),
    );
  }
}

class _ReviewContent extends StatelessWidget {
  const _ReviewContent({
    required this.review,
    required this.photoSize,
    this.compact = false,
  });

  final Map<String, dynamic> review;
  final double photoSize;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final content = review['content']?.toString().trim() ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (content.isNotEmpty) ...[
          const SizedBox(height: WayFloTokens.space8),
          Text(
            content,
            maxLines: compact ? 2 : null,
            overflow: compact ? TextOverflow.ellipsis : null,
            style: WayFloTypography.body,
          ),
        ],
        _PhotoStrip(photos: review['photos'], size: photoSize),
      ],
    );
  }
}

class _ReplyCard extends StatefulWidget {
  const _ReplyCard({required this.reply, required this.review});
  final Map reply;
  final Map<String, dynamic> review;

  @override
  State<_ReplyCard> createState() => _ReplyCardState();
}

class _ReplyCardState extends State<_ReplyCard> {
  late final Future<String?> _logo = _loadLogo();

  Future<String?> _loadLogo() async {
    final review = widget.review;
    final logoKey = widget.reply['by'] == 'MALL'
        ? 'buildingLogoUrl'
        : widget.reply['by'] == 'STORE'
        ? 'poiLogoUrl'
        : null;
    final apiLogo = logoKey == null ? null : review[logoKey]?.toString().trim();
    if (apiLogo != null && apiLogo.isNotEmpty) return apiLogo;
    if (widget.reply['by'] == 'MALL') {
      final id = review['buildingId']?.toString();
      if (id == null || id.isEmpty) return null;
      try {
        return (await AppDependencies.buildingRemoteDataSource.getBuilding(
          id,
        )).logoUrl;
      } catch (_) {
        return null;
      }
    }
    if (widget.reply['by'] != 'STORE') return null;
    final poiId = review['poiId']?.toString();
    final buildingId = review['buildingId']?.toString();
    if (poiId == null ||
        poiId.isEmpty ||
        buildingId == null ||
        buildingId.isEmpty) {
      return null;
    }
    try {
      final source = VisitorPoiSource(AppDependencies.dioClient.dio);
      final poi = await source.detail(
        VisitorPoi(
          id: poiId,
          name: review['poiName']?.toString() ?? '',
          buildingId: buildingId,
        ),
      );
      return await source.logoFor(poi);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reply = widget.reply;
    final review = widget.review;
    final mall = reply['by'] == 'MALL';
    final store = reply['by'] == 'STORE';
    final name = mall
        ? review['buildingName']
        : store
        ? review['poiName']
        : null;
    return FutureBuilder<String?>(
      future: _logo,
      builder: (context, snapshot) => ReviewReply(
        logoUrl: snapshot.data,
        title: mall
            ? 'Ban quản lý'
            : store
            ? 'Cửa hàng'
            : 'Phản hồi chính thức',
        placeName: name?.toString(),
        isStore: store,
        content: reply['content']?.toString() ?? '',
        dateLabel: _date(reply['updatedAt'] ?? reply['repliedAt']),
        toEarlierVersion: reply['toEarlierVersion'] == true,
      ),
    );
  }
}

class _ReviewState extends StatelessWidget {
  const _ReviewState({
    required this.icon,
    required this.title,
    required this.message,
    this.onRetry,
  });
  final IconData icon;
  final String title, message;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => VisitorFlowCard(
    child: Column(
      children: [
        Icon(icon, size: 42, color: WayFloTokens.brandBlue),
        const SizedBox(height: 12),
        Text(title, style: WayFloTypography.title3),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: WayFloTypography.body,
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: const Text('Thử lại')),
        ],
      ],
    ),
  );
}

class _Stars extends StatelessWidget {
  const _Stars({required this.value});
  final int value;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= 5; i++)
        Icon(
          i <= value ? Icons.star_rounded : Icons.star_border_rounded,
          color: WayFloTokens.ratingStar,
          size: 22,
        ),
    ],
  );
}

class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({required this.photos, required this.size});
  final Object? photos;
  final double size;

  @override
  Widget build(BuildContext context) {
    final urls = [
      if (photos case final List items)
        for (final raw in items.whereType<Map>())
          if (raw['url']?.toString().trim().isNotEmpty == true)
            raw['url'].toString(),
    ];
    if (urls.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: WayFloTokens.space12),
      child: SizedBox(
        height: size,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: urls.length,
          separatorBuilder: (_, _) =>
              const SizedBox(width: WayFloTokens.space8),
          itemBuilder: (_, index) => AppImageThumbnail(
            url: urls[index],
            width: size,
            height: size,
            radius: WayFloTokens.radiusControlValue,
            icon: Icons.broken_image_outlined,
          ),
        ),
      ),
    );
  }
}

String _target(Map<String, dynamic> review) =>
    review['poiName']?.toString() ??
    review['buildingName']?.toString() ??
    'Địa điểm WayFlo';

String _date(Object? value) {
  final date = DateTime.tryParse(value?.toString() ?? '')?.toLocal();
  if (date == null) return '';
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}
