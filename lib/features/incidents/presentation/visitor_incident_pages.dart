import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/features/building/data/models/building_review.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_photo_gallery.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/sky_glass_control.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_source.dart';
import 'package:wayflo_mobile/features/reviews/data/review_source.dart';

String _text(Map<String, dynamic> data, String key) =>
    data[key]?.toString() ?? '';

String incidentStatusLabel(String status) => switch (status) {
  'SUBMITTED' => 'Chờ tiếp nhận',
  'IN_PROGRESS' => 'Đang xử lý',
  'RESOLVED' => 'Đã xử lý',
  'REJECTED' => 'Không tiếp nhận',
  'CANCELLED' => 'Đã hủy',
  _ => 'Chưa xác định',
};

String _category(String category) => switch (category) {
  'CLEANLINESS' => 'Vệ sinh',
  'FACILITY_BROKEN' => 'Thiết bị hỏng',
  'SAFETY' => 'An toàn',
  'MAP_WRONG' => 'Bản đồ sai',
  'LOST_AND_FOUND' => 'Đồ thất lạc',
  _ => 'Khác',
};

String _date(Object? raw) {
  final date = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
  if (date == null) return 'Chưa có thông tin';
  String pad(int value) => value.toString().padLeft(2, '0');
  return '${pad(date.day)}/${pad(date.month)}/${date.year} '
      '${pad(date.hour)}:${pad(date.minute)}';
}

String _error(Object error, String fallback) =>
    error is AppException ? error.message : fallback;

/// Only uses the /accounts/me endpoints; never requests staff-only report data.
class VisitorIncidentListPage extends StatefulWidget {
  const VisitorIncidentListPage({super.key, this.source, this.reviewSource});
  final IncidentSource? source;
  final ReviewSource? reviewSource;

  @override
  State<VisitorIncidentListPage> createState() =>
      _VisitorIncidentListPageState();
}

class _VisitorIncidentListPageState extends State<VisitorIncidentListPage> {
  static const _size = 20;
  IncidentSource get _source => widget.source ?? AppDependencies.incidents;
  final _reports = <Map<String, dynamic>>[];
  bool _reviewReports = false;
  int _selection = 0;
  bool _loading = false, _more = true;
  int _nextPage = 0;
  String? _incidentStatusFilter, _reviewStatusFilter;
  String? get _statusFilter =>
      _reviewReports ? _reviewStatusFilter : _incidentStatusFilter;
  set _statusFilter(String? value) {
    if (_reviewReports) {
      _reviewStatusFilter = value;
    } else {
      _incidentStatusFilter = value;
    }
  }

  String? _loadError;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    final selection = _selection;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    final page = reset ? 0 : _nextPage;
    try {
      final reports = _reviewReports
          ? await (widget.reviewSource ?? AppDependencies.reviews).myReports(
              page: page,
              size: _size,
            )
          : await _source.mine(page: page, size: _size);
      if (!mounted || selection != _selection) return;
      final idKey = _reviewReports ? 'reportId' : 'incidentReportId';
      setState(() {
        if (reset) _reports.clear();
        // Paging can overlap when a new report arrives while browsing.
        final ids = _reports.map((r) => _text(r, idKey)).toSet();
        _reports.addAll(reports.where((r) => ids.add(_text(r, idKey))));
        _nextPage = page + 1;
        _more = reports.length == _size;
      });
    } catch (error) {
      if (mounted && selection == _selection) {
        setState(() => _loadError = _error(error, 'Chưa tải được báo cáo.'));
      }
    } finally {
      if (mounted && selection == _selection) setState(() => _loading = false);
    }
  }

  void _selectReports(bool reviewReports) {
    if (_reviewReports == reviewReports) return;
    setState(() {
      _selection++;
      _reviewReports = reviewReports;
      _reports.clear();
      _nextPage = 0;
      _more = true;
      _loading = false;
    });
    _load(reset: true);
  }

  Future<void> _open(Map<String, dynamic> report) async {
    final id = _text(report, 'incidentReportId');
    if (id.isEmpty) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => VisitorIncidentDetailPage(
          reportId: id,
          source: _source,
          onChanged: (updated) {
            if (!mounted) return;
            setState(() {
              final index = _reports.indexWhere(
                (r) => _text(r, 'incidentReportId') == id,
              );
              if (index >= 0) _reports[index] = updated;
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _reports
        .where((r) => _statusFilter == null || r['status'] == _statusFilter)
        .toList();
    return ContinuousPageBackground(
      force: true,
      child: VisitorFlowScaffold(
        appBar: const WayFloAppBar(leading: AppBackButton()),
        body: SafeArea(
          top: false,
          child: WayFloRefreshIndicator(
            onRefresh: () => _load(reset: true),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              children: [
                const Text('Báo cáo của tôi', style: WayFloTypography.title1),
                const SizedBox(height: WayFloTokens.space12),
                Text(
                  'Theo dõi phản hồi và tiến trình xử lý',
                  style: WayFloTypography.body.copyWith(
                    color: WayFloTokens.textSecondary,
                  ),
                ),
                const SizedBox(height: WayFloTokens.space20),
                _reportTabs(),
                const SizedBox(height: WayFloTokens.space20),
                _reportToolbar(),
                const SizedBox(height: WayFloTokens.space12),
                if (!_loading && _loadError == null && visible.isEmpty)
                  _ReportEmptyState(
                    review: _reviewReports,
                    filtered: _statusFilter != null,
                    onClearFilter: () => setState(() => _statusFilter = null),
                  ),
                for (final report in visible) ...[
                  if (_reviewReports)
                    _ReviewReportCard(report: report)
                  else
                    _IncidentListCard(
                      report: report,
                      onTap: () => _open(report),
                    ),
                  const SizedBox(height: WayFloTokens.space12),
                ],
                if (_loadError != null) ...[
                  AppNotificationCard(
                    message: _loadError!,
                    type: AppNotificationType.error,
                  ),
                  TextButton(
                    onPressed: _loading
                        ? null
                        : () => _load(reset: _reports.isEmpty),
                    child: const Text('Thử lại'),
                  ),
                ] else if (_more && _reports.isNotEmpty && !_loading)
                  TextButton(
                    onPressed: _load,
                    child: const Text('Xem thêm báo cáo'),
                  ),
                if (_loading)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: WayFloLoading(label: 'Đang tải báo cáo…'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _reportTabs() => WayFloSegmentedControl<bool>(
    segments: const {false: 'Sự cố', true: 'Đánh giá'},
    selected: _reviewReports,
    onSelectionChanged: _selectReports,
  );

  Widget _reportToolbar() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      WayFloSegmentedControl<String>(
        key: ValueKey(_reviewReports),
        scrollable: true,
        segments: _reviewReports
            ? const {
                '': 'Tất cả',
                'PENDING': 'Chờ xử lý',
                'ACCEPTED': 'Đã gỡ đánh giá',
                'DISMISSED': 'Không chấp nhận',
              }
            : const {
                '': 'Tất cả',
                'SUBMITTED': 'Chờ tiếp nhận',
                'IN_PROGRESS': 'Đang xử lý',
                'RESOLVED': 'Đã xử lý',
                'REJECTED': 'Không tiếp nhận',
                'CANCELLED': 'Đã hủy',
              },
        segmentKeys: {
          for (final status in [
            '',
            'PENDING',
            'ACCEPTED',
            'DISMISSED',
            'SUBMITTED',
            'IN_PROGRESS',
            'RESOLVED',
            'REJECTED',
            'CANCELLED',
          ])
            status: ValueKey('report-status-$status'),
        },
        selected: _statusFilter ?? '',
        onSelectionChanged: (value) =>
            setState(() => _statusFilter = value.isEmpty ? null : value),
      ),
      const SizedBox(height: WayFloTokens.space20),
      const Text('Báo cáo gần đây', style: WayFloTypography.headline),
    ],
  );
}

class _ReportEmptyState extends StatelessWidget {
  const _ReportEmptyState({
    required this.review,
    required this.filtered,
    required this.onClearFilter,
  });
  final bool review, filtered;
  final VoidCallback onClearFilter;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 48),
    child: Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: const BoxDecoration(
            color: WayFloTokens.selectedFill,
            shape: BoxShape.circle,
          ),
          child: Icon(
            review ? Icons.rate_review_outlined : Icons.assignment_outlined,
            size: 36,
            color: WayFloTokens.brandBlue,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          filtered
              ? 'Không có báo cáo phù hợp'
              : review
              ? 'Chưa có báo cáo đánh giá'
              : 'Chưa có báo cáo sự cố',
          textAlign: TextAlign.center,
          style: WayFloTypography.headline,
        ),
        const SizedBox(height: 8),
        Text(
          filtered
              ? 'Thử chọn trạng thái khác để xem báo cáo của bạn.'
              : review
              ? 'Bạn chưa gửi báo cáo đánh giá nào. Các báo cáo về nội dung đánh giá sẽ xuất hiện tại đây.'
              : 'Bạn chưa gửi báo cáo nào. Khi gặp sự cố, hãy chọn Báo cáo sự cố tại trang địa điểm.',
          textAlign: TextAlign.center,
          style: WayFloTypography.body.copyWith(
            color: WayFloTokens.textSecondary,
          ),
        ),
        if (filtered) ...[
          const SizedBox(height: 16),
          TextButton(
            onPressed: onClearFilter,
            child: const Text('Xem tất cả báo cáo'),
          ),
        ],
      ],
    ),
  );
}

class _ReviewReportCard extends StatelessWidget {
  const _ReviewReportCard({required this.report});
  final Map<String, dynamic> report;
  @override
  Widget build(BuildContext context) {
    final raw = report['review'];
    final review = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};
    final poi = _text(review, 'poiId').isNotEmpty;
    final status = switch (report['status']) {
      'PENDING' => 'Chờ xử lý',
      'ACCEPTED' => 'Đã gỡ đánh giá',
      'DISMISSED' => 'Không chấp nhận',
      _ => 'Chưa xác định',
    };
    final reason = switch (report['reason']) {
      'SPAM' => 'Spam',
      'OFFENSIVE' => 'Nội dung không phù hợp',
      'FALSE_INFO' => 'Thông tin sai sự thật',
      'IRRELEVANT' => 'Không liên quan',
      _ => 'Khác',
    };
    final author = review['author'];
    final name = author is Map ? author['displayName']?.toString() ?? '' : '';
    final content = _text(review, 'content').trim();
    final note = _text(report, 'note').trim();
    return _ReportGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (review.isNotEmpty) ...[
            _ReportPlace(
              poi: poi,
              name: _text(review, poi ? 'poiName' : 'buildingName'),
              subtitle: poi
                  ? _text(review, 'buildingName')
                  : 'Đánh giá tòa nhà',
              logo: _text(review, poi ? 'poiLogoUrl' : 'buildingLogoUrl'),
            ),
            const SizedBox(height: WayFloTokens.space16),
          ],
          _ReportHeading(
            title: reason,
            status: status,
            tone: report['status'] == 'PENDING'
                ? WayFloStatusTone.warning
                : report['status'] == 'ACCEPTED'
                ? WayFloStatusTone.success
                : WayFloStatusTone.neutral,
          ),
          if (content.isNotEmpty) ...[
            const SizedBox(height: WayFloTokens.space12),
            const Text('Đánh giá bị báo cáo', style: WayFloTypography.caption),
            const SizedBox(height: WayFloTokens.space4),
            Text(
              '“$content”',
              style: WayFloTypography.body,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          if (review['rating'] is num || name.isNotEmpty) ...[
            const SizedBox(height: WayFloTokens.space8),
            Row(
              children: [
                if (review['rating'] is num) ...[
                  const Icon(
                    Icons.star_rounded,
                    size: 18,
                    color: WayFloTokens.ratingStar,
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    [
                      if (review['rating'] is num) '${review['rating']}',
                      if (name.isNotEmpty) name,
                    ].join(' · '),
                    style: WayFloTypography.caption,
                  ),
                ),
              ],
            ),
          ],
          if (note.isNotEmpty) ...[
            const _ReportDivider(),
            const Text('Ghi chú của bạn', style: WayFloTypography.caption),
            const SizedBox(height: WayFloTokens.space4),
            Text(note, style: WayFloTypography.subheadline),
          ],
          const _ReportDivider(),
          Text(
            'Đã gửi · ${_date(report['reportedAt'])}',
            style: WayFloTypography.caption,
          ),
          if (report['handledAt'] != null) ...[
            const SizedBox(height: WayFloTokens.space4),
            Text(
              'Đã xử lý · ${_date(report['handledAt'])}',
              style: WayFloTypography.caption,
            ),
          ],
        ],
      ),
    );
  }
}

class VisitorIncidentDetailPage extends StatefulWidget {
  const VisitorIncidentDetailPage({
    super.key,
    required this.reportId,
    this.source,
    this.onChanged,
  });
  final String reportId;
  final IncidentSource? source;
  final ValueChanged<Map<String, dynamic>>? onChanged;

  @override
  State<VisitorIncidentDetailPage> createState() =>
      _VisitorIncidentDetailPageState();
}

class _IncidentListCard extends StatelessWidget {
  const _IncidentListCard({required this.report, required this.onTap});
  final Map<String, dynamic> report;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final raw = report['location'];
    final location = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};
    final poi = _text(location, 'poiId').isNotEmpty;
    final building = _text(report, 'buildingName');
    final photos = report['photoUrls'];
    final urls = photos is List
        ? photos
              .whereType<String>()
              .where((url) => url.trim().isNotEmpty)
              .toList()
        : <String>[];
    final status = _text(report, 'status');
    return _ReportGlassCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ReportPlace(
            poi: poi,
            name: poi ? _text(location, 'poiName') : building,
            subtitle: [
              if (poi) building,
              _text(location, 'floorName'),
              _text(location, 'note'),
            ].where((v) => v.isNotEmpty).join(' · '),
            logo: poi
                ? _text(location, 'poiLogoUrl')
                : _text(report, 'buildingLogoUrl'),
            disclosure: true,
          ),
          const SizedBox(height: WayFloTokens.space16),
          _ReportHeading(
            title: _category(_text(report, 'category')),
            status: incidentStatusLabel(status),
            tone: switch (status) {
              'IN_PROGRESS' => WayFloStatusTone.warning,
              'RESOLVED' => WayFloStatusTone.success,
              'REJECTED' => WayFloStatusTone.danger,
              'CANCELLED' => WayFloStatusTone.neutral,
              _ => WayFloStatusTone.info,
            },
          ),
          if (_text(report, 'description').trim().isNotEmpty) ...[
            const SizedBox(height: WayFloTokens.space12),
            Text(
              _text(report, 'description').trim(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: WayFloTypography.body,
            ),
          ],
          if (urls.isNotEmpty) ...[
            const SizedBox(height: WayFloTokens.space12),
            SizedBox(
              height: 88,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: urls.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: WayFloTokens.space8),
                itemBuilder: (context, index) => Semantics(
                  button: true,
                  label: 'Xem ảnh hiện trường ${index + 1} trên ${urls.length}',
                  child: InkWell(
                    onTap: () => openBuildingPhotos(
                      context,
                      [for (final url in urls) BuildingPhoto(url)],
                      initialIndex: index,
                      title: 'Ảnh báo cáo',
                    ),
                    child: SizedBox.square(
                      dimension: 88,
                      child: ClipRRect(
                        borderRadius: WayFloTokens.radiusControl,
                        child: BuildingPhotoImage(
                          photo: BuildingPhoto(urls[index]),
                          decodeWidth: 264,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: WayFloTokens.space8),
            Text(
              '${urls.length} ảnh hiện trường',
              style: WayFloTypography.caption,
            ),
          ],
          const _ReportDivider(),
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 16,
                color: WayFloTokens.textSecondary,
              ),
              const SizedBox(width: WayFloTokens.space8),
              Expanded(
                child: Text(
                  _date(report['createdAt']),
                  style: WayFloTypography.caption,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReportPlace extends StatelessWidget {
  const _ReportPlace({
    required this.poi,
    required this.name,
    required this.subtitle,
    required this.logo,
    this.disclosure = false,
  });
  final bool poi, disclosure;
  final String name, subtitle, logo;
  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      poi ? Icons.storefront_outlined : Icons.apartment_rounded,
      size: 28,
      color: WayFloTokens.brandBlue,
    );
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(4),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: WayFloTokens.bgPrimary,
            borderRadius: WayFloTokens.radiusControl,
            border: Border.all(color: WayFloTokens.borderSubtle),
          ),
          child: logo.trim().isEmpty
              ? fallback
              : WayFloNetworkImage(
                  logo,
                  isLogo: true,
                  cacheWidth: 144,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => fallback,
                ),
        ),
        const SizedBox(width: WayFloTokens.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name.isEmpty ? (poi ? 'Địa điểm' : 'Tòa nhà') : name,
                style: WayFloTypography.headline,
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: WayFloTokens.space4),
                Text(subtitle, style: WayFloTypography.caption),
              ],
            ],
          ),
        ),
        if (disclosure)
          const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Icon(
              Icons.chevron_right_rounded,
              color: WayFloTokens.brandBlue,
              size: 24,
            ),
          ),
      ],
    );
  }
}

class _ReportHeading extends StatelessWidget {
  const _ReportHeading({
    required this.title,
    required this.status,
    required this.tone,
  });
  final String title, status;
  final WayFloStatusTone tone;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final heading = Text(title, style: WayFloTypography.headline);
      final badge = WayFloStatusBadge(label: status, tone: tone);
      if (box.maxWidth < 280 ||
          MediaQuery.textScalerOf(context).scale(14) > 18) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [heading, const SizedBox(height: 8), badge],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: heading),
          const SizedBox(width: 8),
          badge,
        ],
      );
    },
  );
}

class _ReportDivider extends StatelessWidget {
  const _ReportDivider();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.symmetric(vertical: WayFloTokens.space12),
    child: Divider(height: 1, color: WayFloTokens.borderSubtle),
  );
}

class _ReportGlassCard extends StatelessWidget {
  const _ReportGlassCard({required this.child, this.onTap});
  final Widget child;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => LiquidGlassSurface(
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
  );
}

class _VisitorIncidentDetailPageState extends State<VisitorIncidentDetailPage> {
  IncidentSource get _source => widget.source ?? AppDependencies.incidents;
  Map<String, dynamic>? _report;
  bool _loading = true, _cancelling = false, _confirming = false;
  String? _loadError, _cancelError;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final report = await _source.detail(widget.reportId);
      if (mounted) {
        setState(() => _report = report);
        widget.onChanged?.call(report);
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _loadError = _error(error, 'Chưa tải được chi tiết báo cáo.'),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _cancel() async {
    if (_cancelling ||
        _confirming ||
        _text(_report ?? {}, 'status') != 'SUBMITTED') {
      return;
    }
    _confirming = true;
    final confirmed = await confirmVisitorAction(
      context,
      title: 'Hủy báo cáo này?',
      message: 'Báo cáo này sẽ được rút lại.',
      confirmLabel: 'Xác nhận hủy',
      cancelLabel: 'Giữ báo cáo',
    );
    _confirming = false;
    if (!mounted || confirmed != true) return;
    setState(() {
      _cancelling = true;
      _cancelError = null;
    });
    try {
      await _source.cancel(widget.reportId);
      if (!mounted) return;
      // Update immediately, even if the following detail refresh loses connection.
      setState(() => _report = {...?_report, 'status': 'CANCELLED'});
      widget.onChanged?.call(_report!);
      await _load();
    } catch (error) {
      if (mounted) {
        setState(
          () => _cancelError = _error(
            error,
            'Chưa hủy được báo cáo. Hãy làm mới để kiểm tra trạng thái.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _report;
    final busy = _loading || _cancelling;
    return PopScope<void>(
      canPop: !_cancelling,
      child: VisitorFlowScaffold(
        appBar: MapFlowAppBar(
          centerTitle: true,
          title: 'Chi tiết báo cáo',
          height: MapFlowAppBar.heightFor(context),
          onBack: () {
            if (!_cancelling) Navigator.of(context).pop();
          },
          actions: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: Center(
                child: DecoratedBox(
                  decoration: skyGlassControlSurface(circular: true),
                  child: IconButton(
                    tooltip: 'Làm mới',
                    onPressed: busy ? null : _load,
                    icon: const Icon(Icons.refresh),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: Material(
          key: const ValueKey('incident-detail-surface'),
          color: WayFloTokens.bgPrimary,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(WayFloTokens.radiusSheetValue),
          ),
          clipBehavior: Clip.antiAlias,
          child: ListView(
            padding: const EdgeInsets.all(WayFloTokens.space20),
            children: [
              if (_loading) const WayFloLoading(label: 'Đang tải báo cáo…'),
              if (_loadError != null) ...[
                Semantics(liveRegion: true, child: Text(_loadError!)),
                TextButton(
                  onPressed: busy ? null : _load,
                  child: const Text('Thử lại'),
                ),
              ],
              if (report != null)
                _IncidentDetailContent(
                  key: ValueKey(widget.reportId),
                  report: report,
                ),
              if (_cancelError != null)
                Semantics(liveRegion: true, child: Text(_cancelError!)),
            ],
          ),
        ),
        bottom: report != null && _text(report, 'status') == 'SUBMITTED'
            ? ColoredBox(
                color: WayFloTokens.bgPrimary,
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: OutlinedButton(
                    onPressed: busy ? null : _cancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: WayFloTokens.destructive,
                      side: BorderSide(
                        color: busy
                            ? WayFloTokens.borderSubtle
                            : WayFloTokens.destructive,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: WayFloTokens.radiusControl,
                      ),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: Text(_cancelling ? 'Đang hủy…' : 'Hủy báo cáo'),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}

class _IncidentDetailContent extends StatefulWidget {
  const _IncidentDetailContent({super.key, required this.report});
  final Map<String, dynamic> report;
  @override
  State<_IncidentDetailContent> createState() => _IncidentDetailContentState();
}

class _IncidentDetailContentState extends State<_IncidentDetailContent> {
  int _photo = 0;
  @override
  void didUpdateWidget(covariant _IncidentDetailContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.report['photoUrls'].toString() !=
        widget.report['photoUrls'].toString()) {
      _photo = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final raw = report['location'];
    final location = raw is Map
        ? Map<String, dynamic>.from(raw)
        : <String, dynamic>{};
    final place = [
      _text(report, 'buildingName'),
      _text(location, 'floorName'),
      _text(location, 'poiName'),
    ].where((s) => s.trim().isNotEmpty).join(' · ');
    final rawPhotos = report['photoUrls'];
    final photos = rawPhotos is List
        ? rawPhotos
              .whereType<String>()
              .where((s) => s.trim().isNotEmpty)
              .toList()
        : <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(
              _category(_text(report, 'category')),
              style: WayFloTypography.title1,
            ),
            VisitorStatusBadge(
              label: incidentStatusLabel(_text(report, 'status')),
              status: _text(report, 'status'),
              showDot: true,
            ),
          ],
        ),
        if (place.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            place,
            key: const ValueKey('incident-location-metadata'),
            style: WayFloTypography.headline,
          ),
        ],
        const SizedBox(height: 8),
        Text(
          'Đã gửi lúc ${_date(report['createdAt'])}',
          style: WayFloTypography.caption,
        ),
        if (photos.isNotEmpty) ...[
          const SizedBox(height: 20),
          ClipRRect(
            borderRadius: WayFloTokens.radiusCard,
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  PageView.builder(
                    key: ValueKey('incident-gallery:${photos.join('|')}'),
                    itemCount: photos.length,
                    onPageChanged: (index) => setState(() => _photo = index),
                    itemBuilder: (context, index) => Semantics(
                      button: true,
                      label: 'Xem ảnh báo cáo ${index + 1}',
                      child: InkWell(
                        onTap: () => openBuildingPhotos(
                          context,
                          photos.map(BuildingPhoto.new).toList(),
                          initialIndex: index,
                          title: 'Ảnh báo cáo',
                        ),
                        child: WayFloNetworkImage(
                          photos[index],
                          width: double.infinity,
                          height: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              const Center(child: Text('Không tải được ảnh')),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: WayFloTokens.mediaShadow,
                          borderRadius: WayFloTokens.radiusControl,
                        ),
                        child: Text(
                          '${(_photo.clamp(0, photos.length - 1)) + 1}/${photos.length}',
                          key: const ValueKey('incident-photo-counter'),
                          style: WayFloTypography.caption.copyWith(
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
          if (photos.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < photos.length; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == _photo
                            ? WayFloTokens.brandBlue
                            : WayFloTokens.borderSubtle,
                      ),
                    ),
                ],
              ),
            ),
        ],
        _IncidentTextSection(
          title: 'Mô tả sự cố',
          text: _text(report, 'description'),
        ),
        _IncidentTextSection(
          title: 'Ghi chú vị trí',
          text: _text(location, 'note'),
          collapsible: true,
        ),
        _IncidentTextSection(
          title: 'Phản hồi từ tòa nhà',
          text: _text(report, 'resolutionNote'),
        ),
        if (report['closedAt'] != null)
          _IncidentTextSection(
            title: 'Thời gian kết thúc',
            text: _date(report['closedAt']),
          ),
      ],
    );
  }
}

class _IncidentTextSection extends StatefulWidget {
  const _IncidentTextSection({
    required this.title,
    required this.text,
    this.collapsible = false,
  });
  final String title, text;
  final bool collapsible;
  @override
  State<_IncidentTextSection> createState() => _IncidentTextSectionState();
}

class _IncidentTextSectionState extends State<_IncidentTextSection> {
  bool _expanded = false;
  @override
  Widget build(BuildContext context) {
    if (widget.text.trim().isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, bounds) {
        final painter = TextPainter(
          text: TextSpan(text: widget.text, style: WayFloTypography.body),
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: 3,
        )..layout(maxWidth: bounds.maxWidth);
        final overflow = widget.collapsible && painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Divider(height: 32, color: WayFloTokens.borderSubtle),
            Text(widget.title, style: WayFloTypography.headline),
            const SizedBox(height: 8),
            Text(
              widget.text,
              style: WayFloTypography.body,
              maxLines: overflow && !_expanded ? 3 : null,
              overflow: overflow && !_expanded ? TextOverflow.ellipsis : null,
            ),
            if (overflow)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  child: Text(_expanded ? 'Thu gọn' : 'Xem thêm'),
                ),
              ),
          ],
        );
      },
    );
  }
}
