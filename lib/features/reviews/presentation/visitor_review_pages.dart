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
  });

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
      final summary = poiId == null
          ? await _source.buildingSummary(widget.buildingId)
          : await _source.poiSummary(widget.buildingId, poiId);
      if (!mounted) return;
      final raw = summary['myReview'];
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
    } catch (_) {
      if (mounted) {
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

  Widget _poiComposer(BuildContext context) => Scaffold(
    backgroundColor: WayFloTokens.bgTint,
    appBar: AppBar(
      title: const Text('Viết đánh giá', style: WayFloTypography.headline),
      centerTitle: true,
      backgroundColor: WayFloTokens.bgTint,
      elevation: 0,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: WayFloTokens.borderSubtle),
      ),
    ),
    bottomNavigationBar: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      child: FilledButton(
        onPressed:
            _sending || _picking || _loadingExisting || _existingError != null
            ? null
            : _submit,
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          backgroundColor: WayFloTokens.actionBlue,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _sending
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Text(
                _existingReviewId == null
                    ? 'Đăng đánh giá'
                    : 'Cập nhật đánh giá',
                style: WayFloTypography.headline.copyWith(
                  color: WayFloTokens.bgElevated,
                ),
              ),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox.square(
                dimension: 64,
                child: widget.placeImageUrl == null
                    ? const ColoredBox(
                        color: WayFloTokens.bgTint,
                        child: Icon(
                          Icons.storefront_outlined,
                          color: WayFloTokens.actionBlue,
                        ),
                      )
                    : Image.network(
                        widget.placeImageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.storefront_outlined),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(widget.placeName, style: WayFloTypography.title3),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Semantics(
          label: 'Đã chọn $_rating sao',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var value = 1; value <= 5; value++)
                Expanded(
                  child: IconButton(
                    tooltip: '$value sao',
                    onPressed: _sending || _loadingExisting
                        ? null
                        : () => setState(() => _rating = value),
                    icon: Icon(
                      value <= _rating
                          ? Icons.star_rounded
                          : Icons.star_border_rounded,
                      size: 40,
                      color: WayFloTokens.warning,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        if (_loadingExisting) const LinearProgressIndicator(),
        if (_existingError != null)
          TextButton(onPressed: _loadExisting, child: Text(_existingError!)),
        TextField(
          controller: _comment,
          enabled: !_sending && !_loadingExisting,
          maxLength: 1000,
          minLines: 9,
          maxLines: 12,
          decoration: InputDecoration(
            hintText: 'Chia sẻ trải nghiệm của bạn...',
            alignLabelWithHint: true,
            filled: true,
            fillColor: WayFloTokens.bgTint,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(17),
              borderSide: const BorderSide(color: WayFloTokens.separatorOpaque),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(17),
              borderSide: const BorderSide(color: WayFloTokens.separatorOpaque),
            ),
          ),
        ),
        const SizedBox(height: 18),
        TextButton.icon(
          onPressed: _picking || _loadingExisting ? null : _choosePhotoSource,
          icon: const Icon(Icons.image_outlined),
          label: const Text('Thêm ảnh (tùy chọn)'),
          style: TextButton.styleFrom(
            backgroundColor: WayFloTokens.bgTint,
            minimumSize: const Size.fromHeight(48),
            foregroundColor: WayFloTokens.actionBlue,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        if (_photoError != null)
          Text(
            _photoError!,
            style: WayFloTypography.footnote.copyWith(
              color: WayFloTokens.destructive,
            ),
          ),
        if (_existingPhotoUrls.isNotEmpty || _photos.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final url in _existingPhotoUrls)
                  Image.network(url, width: 72, height: 72, fit: BoxFit.cover),
                for (final bytes in _photos)
                  Image.memory(bytes, width: 72, height: 72, fit: BoxFit.cover),
              ],
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => widget.poiId != null
      ? _poiComposer(context)
      : Scaffold(
          backgroundColor: WayFloTokens.bgPrimary,
          appBar: AppBar(
            backgroundColor: WayFloTokens.bgPrimary,
            foregroundColor: WayFloTokens.brandBlue,
            scrolledUnderElevation: 0,
            centerTitle: false,
            title: const Text(
              'Viết đánh giá',
              style: WayFloTypography.headline,
            ),
          ),
          bottomNavigationBar: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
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
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          _existingReviewId == null
                              ? 'Gửi đánh giá'
                              : 'Cập nhật đánh giá',
                        ),
                ),
                TextButton(
                  onPressed: _sending || _picking
                      ? null
                      : () => Navigator.of(context).pop(false),
                  style: TextButton.styleFrom(
                    foregroundColor: WayFloTokens.brandBlue,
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
          body: SafeArea(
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
                        dimension: WayFloTokens.controlHeight,
                        child: widget.placeImageUrl == null
                            ? _buildingImageFallback
                            : Image.network(
                                widget.placeImageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _buildingImageFallback,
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
                          const Text(
                            'Đánh giá tòa nhà',
                            style: WayFloTypography.footnote,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: WayFloTokens.space32),
                if (_loadingExisting) const LinearProgressIndicator(),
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
                              color: WayFloTokens.warning,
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
                  style: WayFloTypography.subheadline,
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
                    Text('Không bắt buộc', style: WayFloTypography.subheadline),
                  ],
                ),
                const SizedBox(height: WayFloTokens.space12),
                TextField(
                  controller: _comment,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  enabled: !_sending && !_loadingExisting,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: 1000,
                  style: WayFloTypography.body,
                  decoration: const InputDecoration(
                    hintText: 'Chia sẻ về không gian, tiện ích và dịch vụ…',
                    filled: false,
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
                    backgroundColor: WayFloTokens.bgTint,
                    foregroundColor: WayFloTokens.actionBlue,
                    textStyle: WayFloTypography.headline,
                    shape: const StadiumBorder(),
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
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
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
                                  borderRadius: BorderRadius.circular(8),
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

  static const _buildingImageFallback = ColoredBox(
    color: WayFloTokens.bgTint,
    child: Icon(Icons.apartment_rounded, color: WayFloTokens.brandBlue),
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
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            if (!_loading && _error == null && _items.isNotEmpty) ...[
              Material(
                color: WayFloTokens.bgSecondary,
                borderRadius: WayFloTokens.radiusControl,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: WayFloTokens.space12,
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      key: const ValueKey('my-review-building-filter'),
                      value: buildings.containsKey(_buildingId)
                          ? _buildingId
                          : '',
                      isExpanded: true,
                      menuMaxHeight: 300,
                      icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      onChanged: buildings.isEmpty
                          ? null
                          : (value) => setState(
                              () => _buildingId = value == '' ? null : value,
                            ),
                      items: [
                        const DropdownMenuItem(
                          value: '',
                          child: Text('Tất cả tòa nhà'),
                        ),
                        for (final entry in buildings.entries)
                          DropdownMenuItem(
                            value: entry.key,
                            child: Text(
                              entry.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: WayFloTokens.space20),
              Text(
                '${visible.length} đánh giá${_hasMore ? ' đã tải' : ''}',
                style: WayFloTypography.subheadline,
              ),
              const SizedBox(height: WayFloTokens.space8),
            ],
            if (_loading)
              const Center(child: CircularProgressIndicator())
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
              const Center(child: CircularProgressIndicator.adaptive()),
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
    this.initialReview,
    this.onUpdated,
  });

  final String reviewId;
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
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit() async {
    final review = _review;
    if (review == null) return;
    final buildingId = review['buildingId']?.toString() ?? '';
    final poiId = review['poiId']?.toString() ?? '';
    if (buildingId.isEmpty || poiId.isEmpty) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => VisitorReviewComposerPage(
          buildingId: buildingId,
          poiId: poiId,
          placeName: _target(review),
          initialRating: (review['rating'] as num?)?.toInt() ?? 5,
          source: _source,
        ),
      ),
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
        review['poiId']?.toString().isNotEmpty == true;
    return _MyReviewPage(
      title: 'Chi tiết đánh giá',
      action: canManage
          ? PopupMenuButton<String>(
              tooltip: 'Tùy chọn đánh giá',
              enabled: !_deleting && !_loading && _error == null,
              onSelected: (action) => action == 'edit' ? _edit() : _delete(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'edit', child: Text('Sửa đánh giá')),
                PopupMenuItem(value: 'delete', child: Text('Xóa đánh giá')),
              ],
            )
          : null,
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            if (_loading && review == null)
              const Center(child: CircularProgressIndicator.adaptive()),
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
              const _ReviewSectionDivider(),
              Text(
                review['mine'] == false
                    ? 'Nội dung đánh giá'
                    : 'Đánh giá của bạn',
                style: WayFloTypography.title2,
              ),
              const SizedBox(height: WayFloTokens.space8),
              _ReviewDate(value: review['createdAt']),
              const SizedBox(height: WayFloTokens.space4),
              _Stars(value: (review['rating'] as num?)?.toInt() ?? 0),
              _ReviewContent(review: review, photoSize: 124),
              const _ReviewSectionDivider(),
              Text('Phản hồi', style: WayFloTypography.title2),
              const SizedBox(height: WayFloTokens.space16),
              if (review['reply'] case final Map reply)
                _ReplyCard(reply: reply, review: review)
              else if (!_loading && _error == null)
                const Text(
                  'Chưa có phản hồi',
                  style: WayFloTypography.subheadline,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MyReviewPage extends StatelessWidget {
  const _MyReviewPage({required this.title, required this.child, this.action});

  final String title;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: WayFloTokens.bgPrimary,
    appBar: AppBar(
      backgroundColor: WayFloTokens.bgPrimary,
      foregroundColor: WayFloTokens.actionBlue,
      scrolledUnderElevation: 0,
      leading: Navigator.canPop(context)
          ? IconButton(
              onPressed: () => Navigator.maybePop(context),
              tooltip: 'Quay lại',
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
            )
          : null,
      actions: [?action],
    ),
    body: SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Text(title, style: WayFloTypography.largeTitle),
          ),
          Expanded(child: child),
        ],
      ),
    ),
  );
}

class _ReviewListCard extends StatelessWidget {
  const _ReviewListCard({required this.review, required this.onTap});
  final Map<String, dynamic> review;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Material(
        color: WayFloTokens.bgPrimary,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: WayFloTokens.space16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: _ReviewTarget(review: review)),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: WayFloTokens.textSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: WayFloTokens.space4),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: WayFloTokens.space12,
                  children: [
                    _Stars(value: (review['rating'] as num?)?.toInt() ?? 0),
                    if (_date(review['createdAt']).isNotEmpty)
                      _ReviewDate(value: review['createdAt'], separated: true),
                  ],
                ),
                _ReviewContent(review: review, photoSize: 100, compact: true),
              ],
            ),
          ),
        ),
      ),
      const Divider(height: 1, color: WayFloTokens.borderSubtle),
    ],
  );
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: WayFloTokens.space8,
          runSpacing: WayFloTokens.space4,
          children: [
            Text(_target(review), style: WayFloTypography.title2),
            _ReviewBadge(isPoi ? 'Địa điểm' : 'Đánh giá tòa nhà'),
          ],
        ),
        if (isPoi && review['buildingName']?.toString().isNotEmpty == true)
          Text(
            review['buildingName'].toString(),
            style: WayFloTypography.subheadline,
          ),
      ],
    );
  }
}

class _ReviewBadge extends StatelessWidget {
  const _ReviewBadge(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: WayFloTokens.bgTint,
      borderRadius: WayFloTokens.radiusControl,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(
        label,
        style: WayFloTypography.footnote.copyWith(
          color: WayFloTokens.actionBlue,
        ),
      ),
    ),
  );
}

class _ReviewSectionDivider extends StatelessWidget {
  const _ReviewSectionDivider();

  @override
  Widget build(BuildContext context) => const Divider(
    height: WayFloTokens.space40,
    color: WayFloTokens.borderSubtle,
  );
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
          const SizedBox(height: WayFloTokens.space4),
          Text(
            content,
            maxLines: compact ? 2 : null,
            overflow: compact ? TextOverflow.ellipsis : null,
            style: WayFloTypography.body,
          ),
        ],
        if (review['status'] == 'HIDDEN')
          Padding(
            padding: const EdgeInsets.only(top: WayFloTokens.space8),
            child: Text(
              'Đánh giá đã bị ẩn${review['hiddenReason'] == null ? '' : ': ${review['hiddenReason']}'}',
              style: WayFloTypography.footnote.copyWith(
                color: WayFloTokens.destructive,
              ),
            ),
          ),
        _PhotoStrip(photos: review['photos'], size: photoSize),
      ],
    );
  }
}

class _ReplyCard extends StatelessWidget {
  const _ReplyCard({required this.reply, required this.review});
  final Map reply;
  final Map<String, dynamic> review;

  @override
  Widget build(BuildContext context) {
    final mall = reply['by'] == 'MALL';
    final store = reply['by'] == 'STORE';
    final name = mall
        ? review['buildingName']
        : store
        ? review['poiName']
        : null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: WayFloTokens.minimumTouchTarget,
          height: WayFloTokens.minimumTouchTarget,
          decoration: const BoxDecoration(
            color: WayFloTokens.bgTint,
            borderRadius: WayFloTokens.radiusControl,
          ),
          child: Icon(
            mall
                ? Icons.apartment_outlined
                : store
                ? Icons.storefront_outlined
                : Icons.chat_bubble_outline,
            color: WayFloTokens.brandBlue,
          ),
        ),
        const SizedBox(width: WayFloTokens.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: WayFloTokens.space8,
                runSpacing: WayFloTokens.space4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    name?.toString() ?? 'Phản hồi chính thức',
                    style: WayFloTypography.headline,
                  ),
                  if (mall || store)
                    _ReviewBadge(mall ? 'Ban quản lý' : 'Cửa hàng'),
                ],
              ),
              const SizedBox(height: WayFloTokens.space4),
              _ReviewDate(value: reply['repliedAt']),
              const SizedBox(height: WayFloTokens.space8),
              Text(
                reply['content']?.toString() ?? '',
                style: WayFloTypography.body,
              ),
              if (reply['toEarlierVersion'] == true)
                const Padding(
                  padding: EdgeInsets.only(top: WayFloTokens.space8),
                  child: Text(
                    'Phản hồi này dành cho phiên bản đánh giá trước.',
                    style: WayFloTypography.footnote,
                  ),
                ),
            ],
          ),
        ),
      ],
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
          color: WayFloTokens.warning,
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
