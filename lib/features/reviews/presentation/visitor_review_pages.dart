import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:image_picker/image_picker.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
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
    backgroundColor: const Color(0xFFF8FAFF),
    appBar: AppBar(
      title: const Text(
        'Viết đánh giá',
        style: TextStyle(color: Color(0xFF17245C), fontWeight: FontWeight.w800),
      ),
      centerTitle: true,
      backgroundColor: const Color(0xFFF8FAFF),
      elevation: 0,
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: Color(0xFFD9E2F6)),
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
          backgroundColor: const Color(0xFF075FFF),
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
                style: const TextStyle(fontWeight: FontWeight.w700),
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
                        color: Color(0xFFE4EFFC),
                        child: Icon(
                          Icons.storefront_outlined,
                          color: Color(0xFF075FFF),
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
              child: Text(
                widget.placeName,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF17245C),
                ),
              ),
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
                      color: const Color(0xFFFFAD00),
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
            fillColor: const Color(0xFFF8FAFF),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(17),
              borderSide: const BorderSide(color: Color(0xFFC9D8FF)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(17),
              borderSide: const BorderSide(color: Color(0xFFC9D8FF)),
            ),
          ),
        ),
        const SizedBox(height: 18),
        TextButton.icon(
          onPressed: _picking || _loadingExisting ? null : _choosePhotoSource,
          icon: const Icon(Icons.image_outlined),
          label: const Text('Thêm ảnh (tùy chọn)'),
          style: TextButton.styleFrom(
            backgroundColor: const Color(0xFFE4F4FF),
            minimumSize: const Size.fromHeight(48),
            foregroundColor: const Color(0xFF075FFF),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ),
        if (_photoError != null)
          Text(_photoError!, style: const TextStyle(color: Colors.red)),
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
      : VisitorFlowPage(
          title: 'Viết đánh giá',
          bottom: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilledButton(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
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
                  child: const Text('Để sau'),
                ),
              ],
            ),
          ),
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF3FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: widget.placeImageUrl == null
                          ? Icon(
                              widget.poiId == null
                                  ? Icons.apartment_rounded
                                  : Icons.storefront_outlined,
                              size: 23,
                              color: WfDashColors.primary,
                            )
                          : Image.network(
                              widget.placeImageUrl!,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => const Icon(
                                Icons.apartment_rounded,
                                color: WfDashColors.primary,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.placeName,
                          style: const WfDashTextStyle.cardTitle(),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.poiId == null
                              ? 'Đánh giá tòa nhà'
                              : 'Đánh giá địa điểm',
                          style: const WfDashTextStyle.caption(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              if (_loadingExisting) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(),
              ],
              const SizedBox(height: 6),
              const Text(
                'Trải nghiệm của bạn thế nào?',
                style: WfDashTextStyle.cardTitle(),
              ),
              const SizedBox(height: 8),
              Semantics(
                label: 'Đã chọn $_rating sao',
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var value = 1; value <= 5; value++)
                      SizedBox(
                        width: 44,
                        height: 48,
                        child: IconButton(
                          tooltip: '$value sao',
                          onPressed: _sending || _picking || _loadingExisting
                              ? null
                              : () => setState(() => _rating = value),
                          icon: Icon(
                            value <= _rating
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            size: 36,
                            color: const Color(0xFFFFA800),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$_rating sao · $_ratingLabel',
                style: const WfDashTextStyle.caption(
                  color: WfDashColors.textSecondary,
                ),
              ),
              const SizedBox(height: 20),
              if (_existingError != null) ...[
                Text(
                  _existingError!,
                  style: const TextStyle(color: Colors.red),
                ),
                TextButton(
                  onPressed: _loadExisting,
                  child: const Text('Thử lại'),
                ),
              ],
              VisitorFlowCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        Text('Nhận xét', style: WfDashTextStyle.button()),
                        Text(
                          'Không bắt buộc',
                          style: WfDashTextStyle.caption(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _comment,
                      onTapOutside: (_) =>
                          FocusManager.instance.primaryFocus?.unfocus(),
                      enabled: !_sending && !_loadingExisting,
                      minLines: 3,
                      maxLines: 5,
                      maxLength: 1000,
                      decoration: const InputDecoration(
                        hintText: 'Chia sẻ về không gian, tiện ích và dịch vụ…',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const Divider(height: 24),
                    const Text(
                      'Ảnh trải nghiệm',
                      style: WfDashTextStyle.button(),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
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
                                        child: Icon(
                                          Icons.broken_image_outlined,
                                        ),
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
                                      backgroundColor: Colors.white,
                                      foregroundColor:
                                          WfDashColors.textSecondary,
                                      minimumSize: const Size(28, 28),
                                      padding: const EdgeInsets.all(4),
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    iconSize: 18,
                                    onPressed: _sending || _picking
                                        ? null
                                        : () => setState(
                                            () => _photos.removeAt(i),
                                          ),
                                    icon: const Icon(Icons.close),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        SizedBox(
                          width: 80,
                          height:
                              MediaQuery.textScalerOf(context).scale(12) > 16
                              ? 104
                              : 80,
                          child: OutlinedButton(
                            key: const ValueKey('add-review-photos'),
                            onPressed:
                                _picking ||
                                    _sending ||
                                    _loadingExisting ||
                                    _existingError != null
                                ? null
                                : _choosePhotoSource,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.all(4),
                              foregroundColor: WfDashColors.primary,
                              side: const BorderSide(color: Color(0xFFBBD5FF)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.add_a_photo_outlined,
                                  size: 24,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _picking ? 'Đang chọn…' : 'Thêm ảnh',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_photoError != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        _photoError!,
                        style: const WfDashTextStyle.caption(
                          color: WfDashColors.danger,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
            ],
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
      _error = null;
    });
    try {
      final items = await _source.mine(size: 20);
      if (mounted && request == _request) {
        setState(() {
          _items = items;
          _page = 0;
          _hasMore = items.length == 20;
          _moreError = null;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Chưa tải được đánh giá của bạn.');
    } finally {
      if (mounted) setState(() => _loading = false);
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
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) => VisitorFlowPage(
    title: 'Đánh giá của tôi',
    child: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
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
            for (final review in _items) ...[
              _ReviewListCard(
                review: review,
                onTap: () async {
                  final changed = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => VisitorReviewDetailPage(
                        reviewId: review['reviewId']?.toString() ?? '',
                        source: _source,
                        initialReview: review,
                      ),
                    ),
                  );
                  if (changed == true) await _load();
                },
              ),
              const SizedBox(height: 12),
            ],
          if (_loadingMore)
            const Center(child: CircularProgressIndicator.adaptive()),
          if (_moreError != null)
            _ReviewState(
              icon: Icons.cloud_off_outlined,
              title: 'Chưa tải thêm được',
              message: _moreError!,
              onRetry: _loadMore,
            ),
          if (_hasMore && !_loadingMore && _moreError == null)
            TextButton(
              onPressed: _loadMore,
              child: const Text('Xem thêm đánh giá'),
            ),
        ],
      ),
    ),
  );
}

class VisitorReviewDetailPage extends StatefulWidget {
  const VisitorReviewDetailPage({
    super.key,
    required this.reviewId,
    this.source,
    this.initialReview,
  });

  final String reviewId;
  final ReviewSource? source;
  final Map<String, dynamic>? initialReview;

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
      if (mounted && _review == null) {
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
    if (changed == true) await _load();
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
  Widget build(BuildContext context) => VisitorFlowPage(
    title: 'Chi tiết đánh giá',
    child: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          if (_loading && _review == null)
            const Center(child: CircularProgressIndicator())
          else if (_error != null && _review == null)
            _ReviewState(
              icon: Icons.error_outline,
              title: 'Không thể mở đánh giá',
              message: _error!,
              onRetry: _load,
            )
          else if (_review case final review?) ...[
            _TargetCard(review: review),
            const SizedBox(height: 16),
            VisitorFlowCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _Avatar(review: review),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _author(review),
                              style: const WfDashTextStyle.button(),
                            ),
                            const SizedBox(height: 4),
                            Text(_date(review), style: WfDashType.caption),
                          ],
                        ),
                      ),
                      if (review['visited'] == true)
                        const _StatusLabel(
                          icon: Icons.check_circle_outline,
                          text: 'Đã đến',
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _Stars(value: (review['rating'] as num?)?.toInt() ?? 0),
                  if (review['content']?.toString().trim().isNotEmpty ==
                      true) ...[
                    const SizedBox(height: 14),
                    Text(review['content'].toString(), style: WfDashType.body),
                  ],
                  if (review['status']?.toString() == 'HIDDEN') ...[
                    const SizedBox(height: 14),
                    Text(
                      'Đánh giá đã bị ẩn${review['hiddenReason'] == null ? '' : ': ${review['hiddenReason']}'}.',
                      style: WfDashType.caption.copyWith(
                        color: WfDashColors.danger,
                      ),
                    ),
                  ],
                  _PhotoStrip(photos: review['photos']),
                ],
              ),
            ),
            if (review['poiId']?.toString().isNotEmpty == true) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _deleting ? null : _edit,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Sửa đánh giá'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _deleting ? null : _delete,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: WfDashColors.danger,
                      ),
                      icon: const Icon(Icons.delete_outline),
                      label: Text(_deleting ? 'Đang xóa…' : 'Xóa đánh giá'),
                    ),
                  ),
                ],
              ),
            ],
            if (review['reply'] is Map) ...[
              const ReferenceSection('Phản hồi chính thức'),
              _ReplyCard(
                reply: Map<String, dynamic>.from(review['reply'] as Map),
              ),
            ],
          ],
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
  Widget build(BuildContext context) => VisitorFlowCard(
    padding: EdgeInsets.zero,
    child: ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.all(16),
      leading: const CircleAvatar(
        backgroundColor: WfDashColors.tint100,
        child: Icon(Icons.star_outline, color: WfDashColors.primary),
      ),
      title: Text(_target(review), style: const WfDashTextStyle.button()),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          _Stars(value: (review['rating'] as num?)?.toInt() ?? 0, size: 17),
          const SizedBox(height: 6),
          Text(
            review['content']?.toString().trim().isEmpty == false
                ? review['content'].toString()
                : 'Không có nội dung',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (review['reply'] is Map) ...[
            const SizedBox(height: 8),
            const Text('Đã có phản hồi', style: WfDashType.caption),
          ],
        ],
      ),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

class _TargetCard extends StatelessWidget {
  const _TargetCard({required this.review});
  final Map<String, dynamic> review;
  @override
  Widget build(BuildContext context) => VisitorFlowCard(
    child: Row(
      children: [
        const CircleAvatar(
          backgroundColor: WfDashColors.tint100,
          child: Icon(Icons.storefront_outlined, color: WfDashColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_target(review), style: const WfDashTextStyle.button()),
              const SizedBox(height: 4),
              Text(
                review['poiName'] == null
                    ? 'Đánh giá tòa nhà'
                    : review['buildingName']?.toString() ?? '',
                style: WfDashType.caption,
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ReplyCard extends StatelessWidget {
  const _ReplyCard({required this.reply});
  final Map<String, dynamic> reply;
  @override
  Widget build(BuildContext context) => VisitorFlowCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.storefront_outlined, color: WfDashColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                reply['by']?.toString() == 'MALL'
                    ? 'Phản hồi từ ban quản lý'
                    : 'Phản hồi từ cửa hàng',
                style: const WfDashTextStyle.button(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(reply['content']?.toString() ?? '', style: WfDashType.body),
        if (reply['toEarlierVersion'] == true) ...[
          const SizedBox(height: 10),
          const Text(
            'Phản hồi này dành cho phiên bản đánh giá trước.',
            style: WfDashType.caption,
          ),
        ],
      ],
    ),
  );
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
        Icon(icon, size: 42, color: WfDashColors.primary),
        const SizedBox(height: 12),
        Text(title, style: const WfDashTextStyle.cardTitle()),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center, style: WfDashType.body),
        if (onRetry != null) ...[
          const SizedBox(height: 12),
          TextButton(onPressed: onRetry, child: const Text('Thử lại')),
        ],
      ],
    ),
  );
}

class _Stars extends StatelessWidget {
  const _Stars({required this.value, this.size = 22});
  final int value;
  final double size;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= 5; i++)
        Icon(
          i <= value ? Icons.star_rounded : Icons.star_border_rounded,
          color: const Color(0xFFFFB020),
          size: size,
        ),
    ],
  );
}

class _StatusLabel extends StatelessWidget {
  const _StatusLabel({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: const Color(0xFF159A61)),
      const SizedBox(width: 4),
      Text(
        text,
        style: WfDashType.caption.copyWith(color: const Color(0xFF159A61)),
      ),
    ],
  );
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.review});
  final Map<String, dynamic> review;
  @override
  Widget build(BuildContext context) {
    final author = review['author'] is Map
        ? Map<String, dynamic>.from(review['author'] as Map)
        : const <String, dynamic>{};
    final url = author['avatarUrl']?.toString();
    return CircleAvatar(
      backgroundColor: WfDashColors.tint100,
      backgroundImage: url != null && url.isNotEmpty ? NetworkImage(url) : null,
      child: url == null || url.isEmpty
          ? Text(_author(review).characters.firstOrNull?.toUpperCase() ?? 'W')
          : null,
    );
  }
}

class _PhotoStrip extends StatelessWidget {
  const _PhotoStrip({required this.photos});
  final Object? photos;
  @override
  Widget build(BuildContext context) {
    final urls = <String>[
      if (photos is List)
        for (final raw in photos as List)
          if (raw is Map && raw['url']?.toString().isNotEmpty == true)
            raw['url'].toString(),
    ];
    if (urls.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SizedBox(
        height: 88,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: urls.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (_, index) => ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              urls[index],
              width: 96,
              height: 88,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox(
                width: 96,
                child: ColoredBox(color: WfDashColors.tint100),
              ),
            ),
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

String _author(Map<String, dynamic> review) {
  final author = review['author'];
  return author is Map && author['displayName'] != null
      ? author['displayName'].toString()
      : 'Khách WayFlo';
}

String _date(Map<String, dynamic> review) {
  final value = DateTime.tryParse(review['createdAt']?.toString() ?? '');
  if (value == null) return '';
  final date = value.toLocal();
  return '${date.day}/${date.month}/${date.year}';
}
