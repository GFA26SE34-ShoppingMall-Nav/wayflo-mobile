import 'package:flutter/material.dart';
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
    required this.poiId,
    required this.placeName,
    required this.initialRating,
    this.source,
  });

  final String buildingId, poiId, placeName;
  final int initialRating;
  final ReviewSource? source;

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

  ReviewSource get _source => widget.source ?? AppDependencies.reviews;

  @override
  void initState() {
    super.initState();
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    try {
      final summary = await _source.poiSummary(widget.buildingId, widget.poiId);
      final raw = summary['myReview'];
      if (raw is Map) {
        final review = Map<String, dynamic>.from(raw);
        _existingReviewId = review['reviewId']?.toString();
        _rating = (review['rating'] as num?)?.toInt().clamp(1, 5) ?? _rating;
        _comment.text = review['content']?.toString() ?? '';
      }
    } catch (_) {
      // The submit endpoint remains usable when summary is unavailable.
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
    if (_sending) return;
    setState(() => _sending = true);
    try {
      final input = ReviewWriteInput(
        rating: _rating,
        content: _comment.text.trim().isEmpty ? null : _comment.text.trim(),
      );
      final existingId = _existingReviewId;
      if (existingId == null || existingId.isEmpty) {
        await _source.createPoi(widget.buildingId, widget.poiId, input);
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

  @override
  Widget build(BuildContext context) => DashVisitorPage(
    modern: true,
    background: 'app-soft-blue-portrait.png',
    title: 'Viết đánh giá',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        DashVisitorCard(
          child: Column(
            children: [
              Text(widget.placeName, style: WfDashType.cardTitle),
              if (_loadingExisting) ...[
                const SizedBox(height: 10),
                const LinearProgressIndicator(),
              ],
              const SizedBox(height: 6),
              const Text(
                'Trải nghiệm của bạn tại đây thế nào?',
                style: WfDashType.body,
              ),
              const SizedBox(height: 16),
              Semantics(
                label: 'Đã chọn $_rating sao',
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var value = 1; value <= 5; value++)
                      IconButton(
                        tooltip: '$value sao',
                        onPressed: _sending || _loadingExisting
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
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        DashVisitorCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Chia sẻ thêm', style: WfDashType.cardTitle),
              const SizedBox(height: 6),
              const Text(
                'Không bắt buộc. Hãy chia sẻ điều hữu ích cho người ghé sau.',
                style: WfDashType.caption,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _comment,
                enabled: !_sending && !_loadingExisting,
                minLines: 4,
                maxLines: 7,
                maxLength: 1000,
                decoration: const InputDecoration(
                  hintText: 'Không gian, dịch vụ hoặc trải nghiệm của bạn…',
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        FilledButton.icon(
          onPressed: _sending || _loadingExisting ? null : _submit,
          icon: _sending
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.send_outlined),
          label: Text(
            _sending
                ? 'Đang gửi…'
                : _existingReviewId == null
                ? 'Gửi đánh giá'
                : 'Cập nhật đánh giá',
          ),
        ),
        TextButton(
          onPressed: _sending ? null : () => Navigator.of(context).pop(false),
          child: const Text('Để sau'),
        ),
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
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = const [];

  ReviewSource get _source => widget.source ?? AppDependencies.reviews;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _source.mine(size: 50);
      if (mounted) setState(() => _items = items);
    } catch (_) {
      if (mounted) setState(() => _error = 'Chưa tải được đánh giá của bạn.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => DashVisitorPage(
    modern: true,
    background: 'app-soft-blue-portrait.png',
    title: 'Đánh giá của tôi',
    child: RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          const Text(
            'Xem lại những địa điểm bạn đã đánh giá và phản hồi từ cửa hàng.',
            style: WfDashType.body,
          ),
          const SizedBox(height: 18),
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Xóa đánh giá?'),
        content: const Text(
          'Đánh giá này sẽ bị xóa vĩnh viễn và không thể hoàn tác.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa đánh giá'),
          ),
        ],
      ),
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
  Widget build(BuildContext context) => DashVisitorPage(
    modern: true,
    background: 'app-soft-blue-portrait.png',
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
            DashVisitorCard(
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
  Widget build(BuildContext context) => DashVisitorCard(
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
  Widget build(BuildContext context) => DashVisitorCard(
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
  Widget build(BuildContext context) => DashVisitorCard(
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
  Widget build(BuildContext context) => DashVisitorCard(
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
