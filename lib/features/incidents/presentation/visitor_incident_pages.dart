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

IconData _categoryIcon(String category) => switch (category) {
  'CLEANLINESS' => Icons.cleaning_services_outlined,
  'FACILITY_BROKEN' => Icons.build_outlined,
  'SAFETY' => Icons.warning_amber_rounded,
  'MAP_WRONG' => Icons.map_outlined,
  'LOST_AND_FOUND' => Icons.search_rounded,
  _ => Icons.report_problem_outlined,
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
  String? _statusFilter;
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
        .where(
          (r) =>
              _reviewReports ||
              _statusFilter == null ||
              r['status'] == _statusFilter,
        )
        .toList();
    return ContinuousPageBackground(
      force: true,
      child: VisitorFlowScaffold(
        appBar: MapFlowAppBar(
          titleStyle: WayFloTypography.title1,
          title: 'Báo cáo của tôi',
          height: MapFlowAppBar.heightFor(context),
          onBack: () => Navigator.of(context).pop(),
        ),
        body: SafeArea(
          top: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Theo dõi phản hồi và tiến trình xử lý',
                      style: WayFloTypography.body.copyWith(
                        color: WayFloTokens.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: WayFloTokens.bgSecondary,
                        borderRadius: WayFloTokens.radiusCard,
                      ),
                      child: Row(
                        children: [
                          for (final item in const [
                            (false, 'Sự cố'),
                            (true, 'Đánh giá'),
                          ])
                            Expanded(
                              child: ChoiceChip(
                                label: Center(child: Text(item.$2)),
                                labelStyle: WayFloTypography.subheadline
                                    .copyWith(
                                      color: _reviewReports == item.$1
                                          ? WayFloTokens.brandBlue
                                          : WayFloTokens.textSecondary,
                                    ),
                                selected: _reviewReports == item.$1,
                                showCheckmark: false,
                                selectedColor: WayFloTokens.bgPrimary,
                                backgroundColor: WayFloTokens.transparent,
                                side: BorderSide.none,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: WayFloTokens.radiusControl,
                                ),
                                onSelected: (_) => _selectReports(item.$1),
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!_reviewReports && _reports.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final item in const [
                            ('', 'Tất cả'),
                            ('SUBMITTED', 'Chờ tiếp nhận'),
                            ('IN_PROGRESS', 'Đang xử lý'),
                            ('RESOLVED', 'Đã xử lý'),
                            ('REJECTED', 'Không tiếp nhận'),
                            ('CANCELLED', 'Đã hủy'),
                          ])
                            ChoiceChip(
                              label: Text(item.$2),
                              labelStyle: WayFloTypography.caption.copyWith(
                                color: (_statusFilter ?? '') == item.$1
                                    ? WayFloTokens.brandBlue
                                    : WayFloTokens.textSecondary,
                              ),
                              selected: (_statusFilter ?? '') == item.$1,
                              selectedColor: WayFloTokens.selectedFill,
                              backgroundColor: WayFloTokens.glassTint,
                              side: BorderSide.none,
                              shape: const RoundedRectangleBorder(
                                borderRadius: WayFloTokens.radiusControl,
                              ),
                              onSelected: (_) => setState(
                                () => _statusFilter = item.$1.isEmpty
                                    ? null
                                    : item.$1,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: WayFloRefreshIndicator(
                  onRefresh: () => _load(reset: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    children: [
                      if (!_loading && _loadError == null && visible.isEmpty)
                        _ReportEmptyState(
                          review: _reviewReports,
                          filtered: _reports.isNotEmpty,
                          onClearFilter: () =>
                              setState(() => _statusFilter = null),
                        ),
                      for (final report in visible) ...[
                        if (_reviewReports)
                          _ReviewReportCard(report: report)
                        else
                          _IncidentListCard(
                            report: report,
                            onTap: () => _open(report),
                          ),
                        const SizedBox(height: 12),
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
            ],
          ),
        ),
      ),
    );
  }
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
    final status = switch (report['status']) {
      'PENDING' => 'Chờ xử lý',
      'ACCEPTED' => 'Đã gỡ đánh giá',
      'DISMISSED' => 'Đã giữ lại đánh giá',
      _ => 'Chưa xác định',
    };
    final reason = switch (report['reason']) {
      'SPAM' => 'Spam',
      'OFFENSIVE' => 'Nội dung không phù hợp',
      'FALSE_INFO' => 'Thông tin sai sự thật',
      'IRRELEVANT' => 'Không liên quan',
      _ => 'Khác',
    };
    final note = _text(report, 'note').trim();
    return VisitorFlowCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(reason, style: WayFloTypography.headline),
          const SizedBox(height: 4),
          Text(status, style: WayFloTypography.callout),
          Text(_date(report['reportedAt']), style: WayFloTypography.caption),
          if (note.isNotEmpty) ...[const SizedBox(height: 8), Text(note)],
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
    final rawLocation = report['location'];
    final location = rawLocation is Map
        ? rawLocation
        : const <String, dynamic>{};
    final floor = location['floorName']?.toString() ?? '';
    final building = _text(report, 'buildingName');
    final locationText = [
      building,
      floor,
    ].where((part) => part.isNotEmpty).join(' · ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: VisitorFlowCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: WfDashColors.tint100,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _categoryIcon(_text(report, 'category')),
                    color: WfDashColors.primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (MediaQuery.textScalerOf(
                            context,
                          ).scale(WayFloTypography.bodySize) >
                          WayFloTypography.headlineSize * 1.5) ...[
                        Text(
                          _category(_text(report, 'category')),
                          style: WayFloTypography.headline,
                        ),
                        const SizedBox(height: WayFloTokens.space8),
                        VisitorStatusBadge(
                          label: incidentStatusLabel(_text(report, 'status')),
                          status: _text(report, 'status'),
                        ),
                      ] else
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                _category(_text(report, 'category')),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: WayFloTypography.headline,
                              ),
                            ),
                            const SizedBox(width: 8),
                            VisitorStatusBadge(
                              label: incidentStatusLabel(
                                _text(report, 'status'),
                              ),
                              status: _text(report, 'status'),
                            ),
                          ],
                        ),
                      if (locationText.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              size: 16,
                              color: WfDashColors.primary,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                locationText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: WayFloTypography.caption,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.schedule_rounded,
                            size: 15,
                            color: WfDashColors.textSecondary,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              _date(report['createdAt']),
                              style: WayFloTypography.caption,
                            ),
                          ),
                        ],
                      ),
                      if (_text(report, 'description').isNotEmpty) ...[
                        const SizedBox(height: 7),
                        Text(
                          _text(report, 'description'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: WayFloTypography.caption,
                        ),
                      ],
                    ],
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.only(left: 4, top: 11),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: WfDashColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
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

  Widget _field(
    String label,
    String value, {
    IconData? icon,
    String? secondaryValue,
  }) => value.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (icon != null) ...[
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(icon, size: 18, color: WfDashColors.primary),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: WayFloTypography.caption),
                    const SizedBox(height: 2),
                    Text(
                      value,
                      style: secondaryValue == null
                          ? WayFloTypography.body
                          : WayFloTypography.headline,
                    ),
                    if (secondaryValue?.isNotEmpty == true) ...[
                      const SizedBox(height: 4),
                      Text(secondaryValue!, style: WayFloTypography.body),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );

  @override
  Widget build(BuildContext context) {
    final report = _report;
    final location = report?['location'];
    final place = location is Map ? location : const <String, dynamic>{};
    final indoorLocation = [
      place['floorName'],
      place['poiName'],
      place['note'],
    ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');
    final photos = report?['photoUrls'];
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
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (_loading)
              const Center(child: WayFloLoading(label: 'Đang tải báo cáo…')),
            if (_loadError != null) ...[
              Semantics(liveRegion: true, child: Text(_loadError!)),
              TextButton(
                onPressed: busy ? null : _load,
                child: const Text('Thử lại'),
              ),
            ],
            if (report != null) ...[
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: WfDashColors.tint100,
                      borderRadius: WayFloTokens.radiusControl,
                    ),
                    child: Icon(
                      _categoryIcon(_text(report, 'category')),
                      color: WfDashColors.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _category(_text(report, 'category')),
                      style: WayFloTypography.title2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: VisitorStatusBadge(
                      label: incidentStatusLabel(_text(report, 'status')),
                      status: _text(report, 'status'),
                      showDot: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              VisitorFlowCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _field(
                      'Địa điểm',
                      _text(report, 'buildingName').isEmpty
                          ? indoorLocation
                          : _text(report, 'buildingName'),
                      secondaryValue: _text(report, 'buildingName').isEmpty
                          ? null
                          : indoorLocation,
                      icon: Icons.location_on_outlined,
                    ),
                    const Divider(height: 1),
                    _field('Mô tả', _text(report, 'description')),
                    const Divider(height: 1),
                    _field(
                      'Thời gian gửi',
                      _date(report['createdAt']),
                      icon: Icons.schedule_rounded,
                    ),
                    _field(
                      'Phản hồi từ tòa nhà',
                      _text(report, 'resolutionNote'),
                      icon: Icons.chat_bubble_outline_rounded,
                    ),
                    if (report['closedAt'] != null)
                      _field(
                        'Thời gian kết thúc',
                        _date(report['closedAt']),
                        icon: Icons.check_circle_outline_rounded,
                      ),
                  ],
                ),
              ),
              if (photos is List && photos.isNotEmpty) ...[
                const SizedBox(height: 16),
                const Text('Ảnh đã gửi'),
                const SizedBox(height: 8),
                for (final url in photos.whereType<String>()) ...[
                  Semantics(
                    button: true,
                    label: 'Xem ảnh báo cáo',
                    child: InkWell(
                      onTap: () => openBuildingPhotos(
                        context,
                        [
                          for (final photo in photos.whereType<String>())
                            BuildingPhoto(photo),
                        ],
                        initialIndex: photos
                            .whereType<String>()
                            .toList()
                            .indexOf(url),
                        title: 'Ảnh báo cáo',
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: WayFloNetworkImage(
                          url,
                          height: 200,
                          width: double.infinity,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const SizedBox(
                            height: 80,
                            child: Center(child: Text('Không tải được ảnh')),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              ],
              if (_cancelError != null)
                Semantics(liveRegion: true, child: Text(_cancelError!)),
              const SizedBox(height: 16),
            ],
          ],
        ),
        bottom: report != null && _text(report, 'status') == 'SUBMITTED'
            ? ColoredBox(
                color: WayFloTokens.bgPrimary,
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : _cancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: WfDashColors.danger,
                      side: BorderSide(
                        color: busy
                            ? WfDashColors.cardBorder
                            : WfDashColors.danger,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: WayFloTokens.radiusControl,
                      ),
                      minimumSize: const Size.fromHeight(48),
                    ),
                    icon: const Icon(Icons.cancel_outlined),
                    label: Text(_cancelling ? 'Đang hủy…' : 'Hủy báo cáo'),
                  ),
                ),
              )
            : null,
      ),
    );
  }
}
