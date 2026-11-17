import 'package:wayflo_mobile/features/notifications/presentation/open_notification.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'package:wayflo_mobile/features/incidents/presentation/visitor_incident_pages.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import 'visitor_widgets.dart';
import 'notification_content_page.dart';

class VisitorPreviewSettingsPage extends StatefulWidget {
  const VisitorPreviewSettingsPage({
    super.key,
    this.notifications = false,
    this.preferencesOnly = false,
    this.notificationSource,
    this.contentLoader,
    this.onIncidentSelected,
  });
  final bool notifications;
  final bool preferencesOnly;
  final NotificationSource? notificationSource;
  final Future<Widget> Function(WayfloNotification)? contentLoader;
  final Future<void> Function(String reportId, String? buildingId)?
  onIncidentSelected;

  @override
  State<VisitorPreviewSettingsPage> createState() =>
      _VisitorPreviewSettingsPageState();
}

class _VisitorPreviewSettingsPageState
    extends State<VisitorPreviewSettingsPage> {
  Map<String, bool> _preferences = const {};
  List<WayfloNotification> _inbox = const [];
  int _unreadCount = 0;
  bool _loading = false, _saving = false;
  bool get _showPreferences => widget.preferencesOnly;
  bool _unreadOnly = false, _loadingMore = false, _hasMore = false;
  int _page = 0, _request = 0;
  String? _moreError;
  String? _loadError;

  NotificationSource get _notificationSource =>
      widget.notificationSource ?? AppDependencies.notifications;

  @override
  void initState() {
    super.initState();
    if (widget.notifications) {
      _load();
      notificationReadChanges.addListener(_refreshAfterPush);
    }
  }

  void _refreshAfterPush() {
    if (mounted) _load();
  }

  @override
  void dispose() {
    notificationReadChanges.removeListener(_refreshAfterPush);
    super.dispose();
  }

  Future<void> _load() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final results = await Future.wait<Object>([
        _notificationSource.preferences(),
        _notificationSource.inbox(size: 20, unreadOnly: _unreadOnly),
        _notificationSource.unreadCount(),
      ]);
      if (!mounted || request != _request) return;
      setState(() {
        _page = 0;
        _moreError = null;
        _hasMore = (results[1] as List).length == 20;
        _preferences = results[0] as Map<String, bool>;
        _inbox = results[1] as List<WayfloNotification>;
        _unreadCount = results[2] as int;
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _loadError = 'Chưa tải được thông báo.');
        AppTopNotification.showError(context, 'Chưa tải được thông báo.');
      }
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loading || _loadingMore || !_hasMore) return;
    final request = _request;
    final page = _page + 1;
    setState(() {
      _loadingMore = true;
      _moreError = null;
    });
    try {
      final items = await _notificationSource.inbox(
        page: page,
        size: 20,
        unreadOnly: _unreadOnly,
      );
      if (!mounted || request != _request) return;
      setState(() {
        final ids = _inbox.map((e) => e.id).toSet();
        _inbox = [..._inbox, ...items.where((e) => ids.add(e.id))];
        _page = page;
        _hasMore = items.length == 20;
      });
    } catch (_) {
      if (mounted && request == _request) {
        setState(() => _moreError = 'Chưa tải được thông báo tiếp theo.');
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _toggle(String type, bool enabled) async {
    if (_saving) return;
    final next = {..._preferences, type: enabled};
    setState(() {
      _saving = true;
      _preferences = next;
    });
    try {
      final saved = await _notificationSource.updatePreferences(next);
      if (mounted) setState(() => _preferences = saved);
    } catch (_) {
      if (mounted) {
        setState(() => _preferences = {...next, type: !enabled});
        AppTopNotification.showError(context, 'Chưa lưu được tùy chọn.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _read(WayfloNotification item) async {
    try {
      if (!item.read) await _notificationSource.markRead(item.id);
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(context, 'Chưa đánh dấu được thông báo.');
      }
    }
    if (!mounted) return;
    if (item.targetType == 'REVIEW' && item.targetId?.isNotEmpty == true) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => VisitorReviewDetailPage(
            reviewId: item.targetId!,
            focusReply: true,
          ),
        ),
      );
    } else if (item.targetType == 'INCIDENT_REPORT' &&
        item.targetId?.isNotEmpty == true) {
      final openIncident = widget.onIncidentSelected;
      if (openIncident != null) {
        await openIncident(item.targetId!, item.buildingId);
      } else {
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => VisitorIncidentDetailPage(reportId: item.targetId!),
          ),
        );
      }
    } else if ((item.targetType == 'PROMOTION' ||
            item.targetType == 'BUILDING_EVENT') &&
        item.targetId?.isNotEmpty == true) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => NotificationContentPage(
            notification: item,
            loader: widget.contentLoader,
          ),
        ),
      );
    }
    if (!mounted) return;
    await _load();
  }

  Future<void> _readAll() async {
    if (_saving || _unreadCount == 0) return;
    setState(() => _saving = true);
    try {
      await _notificationSource.markAllRead();
      await _load();
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Chưa đánh dấu được tất cả thông báo.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _preferenceRow(
    int index,
    IconData icon,
    String title,
    String description,
  ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: WayFloTokens.space16),
    child: Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: WayFloTokens.accentOverlay,
              borderRadius: WayFloTokens.radiusControl,
            ),
            child: Icon(icon, size: 22, color: WayFloTokens.brandBlue),
          ),
        ),
        const SizedBox(width: WayFloTokens.space12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: WayFloTypography.headline),
              const SizedBox(height: WayFloTokens.space4),
              Text(
                description,
                style: WayFloTypography.footnote.copyWith(
                  color: WayFloTokens.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: WayFloTokens.space8),
        Semantics(
          label: title,
          child: Switch.adaptive(
            key: ValueKey('notification-preference-${_preferenceType(index)}'),
            value: _enabled(index),
            activeTrackColor: WayFloTokens.brandBlue,
            onChanged: _saving || _loading || _loadError != null
                ? null
                : (value) => _toggle(_preferenceType(index), value),
          ),
        ),
      ],
    ),
  );

  Widget _preferenceGroup(String title, List<Widget> rows) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.only(
          left: WayFloTokens.space16,
          bottom: WayFloTokens.space8,
        ),
        child: Text(
          title,
          style: WayFloTypography.caption.copyWith(
            color: WayFloTokens.textSecondary,
          ),
        ),
      ),
      WayFloCard(
        padding: const EdgeInsets.symmetric(horizontal: WayFloTokens.space16),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0)
                const Divider(height: 1, color: WayFloTokens.borderSubtle),
              rows[i],
            ],
          ],
        ),
      ),
    ],
  );

  Widget _preferencesPage() => Scaffold(
    backgroundColor: WayFloTokens.transparent,
    appBar: const WayFloAppBar(backgroundColor: WayFloTokens.transparent),
    body: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Tùy chọn thông báo', style: WayFloTypography.title1),
            const SizedBox(height: WayFloTokens.space12),
            Text(
              'Chọn những thông tin bạn muốn nhận từ WayFlo.',
              style: WayFloTypography.body.copyWith(
                color: WayFloTokens.textSecondary,
              ),
            ),
            const SizedBox(height: WayFloTokens.space24),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(bottom: WayFloTokens.space16),
                child: WayFloLoading(label: 'Đang tải cài đặt…'),
              ),
            if (_loadError != null) ...[
              VisitorConnectionNotice(
                title: 'Không thể kết nối',
                message: _loadError!,
                onRetry: _loading ? null : _load,
              ),
              const SizedBox(height: WayFloTokens.space16),
            ],
            _preferenceGroup('KHÁM PHÁ', [
              _preferenceRow(
                0,
                Icons.calendar_today_outlined,
                'Sự kiện tại tòa nhà',
                'Sự kiện và hoạt động đặc biệt.',
              ),
              _preferenceRow(
                1,
                Icons.sell_outlined,
                'Ưu đãi cửa hàng',
                'Khuyến mãi từ các cửa hàng.',
              ),
            ]),
            const SizedBox(height: WayFloTokens.space20),
            _preferenceGroup('HOẠT ĐỘNG CỦA BẠN', [
              _preferenceRow(
                2,
                Icons.shield_outlined,
                'Tài khoản',
                'Thông tin bảo mật tài khoản.',
              ),
              _preferenceRow(
                3,
                Icons.assignment_outlined,
                'Báo cáo sự cố',
                'Tiến độ xử lý báo cáo.',
              ),
              _preferenceRow(
                4,
                Icons.chat_bubble_outline_rounded,
                'Đánh giá',
                'Phản hồi về đánh giá của bạn.',
              ),
            ]),
            const SizedBox(height: WayFloTokens.space20),
            WayFloCard(
              onTap: () => Geolocator.openAppSettings(),
              semanticLabel: 'Cài đặt trên điện thoại',
              child: Row(
                children: [
                  const Icon(
                    Icons.phone_iphone_rounded,
                    color: WayFloTokens.brandBlue,
                  ),
                  SizedBox(width: WayFloTokens.space12),
                  Expanded(
                    child: Text(
                      'Cài đặt trên điện thoại',
                      style: WayFloTypography.headline.copyWith(
                        color: WayFloTokens.brandBlue,
                      ),
                    ),
                  ),
                  SizedBox(width: WayFloTokens.space8),
                  Icon(
                    Icons.open_in_new_rounded,
                    size: 20,
                    color: WayFloTokens.brandBlue,
                  ),
                ],
              ),
            ),
            const SizedBox(height: WayFloTokens.space8),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: WayFloTokens.space12),
              child: Text(
                'Quản lý quyền thông báo trong cài đặt hệ thống.',
                style: WayFloTypography.caption,
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (widget.notifications && _showPreferences) return _preferencesPage();
    final items = widget.notifications
        ? const [
            (
              Icons.event_outlined,
              'Sự kiện tại tòa nhà',
              'Thông tin sự kiện, hoạt động và chương trình đặc biệt.',
            ),
            (
              Icons.shopping_bag_outlined,
              'Ưu đãi cửa hàng',
              'Khuyến mãi và nội dung từ các cửa hàng.',
            ),
            (
              Icons.campaign_outlined,
              'Tài khoản',
              'Thông tin bảo mật tài khoản.',
            ),
            (
              Icons.report_outlined,
              'Báo cáo sự cố',
              'Cập nhật tiến độ xử lý báo cáo.',
            ),
            (Icons.star_outline, 'Đánh giá', 'Phản hồi về đánh giá của bạn.'),
          ]
        : const [
            (
              Icons.view_in_ar_outlined,
              'Hiển thị bản đồ 3D',
              'Xem trước tùy chọn hiển thị tầng và không gian tòa nhà.',
            ),
            (
              Icons.mic_none_rounded,
              'Hướng dẫn bằng giọng nói',
              'Hướng dẫn bằng giọng nói chưa được hỗ trợ.',
            ),
            (
              Icons.storefront_outlined,
              'Hiển thị tiện ích trong tòa nhà',
              'Xem trước cách hiển thị cửa hàng và tiện ích.',
            ),
          ];
    return VisitorFlowPage(
      title: widget.notifications
          ? (_showPreferences ? 'Tùy chọn thông báo' : 'Thông báo')
          : 'Cài đặt bản đồ & 3D',
      action: widget.notifications && !_showPreferences
          ? IconButton(
              tooltip: 'Tùy chọn nhận thông báo',
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => VisitorPreviewSettingsPage(
                    notifications: true,
                    preferencesOnly: true,
                    notificationSource: _notificationSource,
                  ),
                ),
              ),
              icon: const Icon(Icons.tune_outlined),
            )
          : null,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          if (_loadError != null)
            VisitorConnectionNotice(
              title: 'Không thể kết nối',
              message: _loadError!,
              onRetry: _loading ? null : _load,
            ),
          if (!widget.notifications || _showPreferences)
            DiscoveryNotice(
              widget.notifications
                  ? 'Chọn loại thông báo bạn muốn nhận trên tài khoản WayFlo.'
                  : 'Các tùy chọn bên dưới chưa được kết nối với cấu hình bản đồ hoặc hướng dẫn bằng giọng nói.',
            ),
          if (!widget.notifications || _showPreferences)
            const SizedBox(height: 18),
          if (!widget.notifications || _showPreferences)
            VisitorFlowCard(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: false,
                              title: Text(
                                items[i].$2,
                                style: WayFloTypography.button,
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  items[i].$3,
                                  style: WayFloTypography.body,
                                ),
                              ),
                              trailing: widget.notifications
                                  ? Switch.adaptive(
                                      value: _enabled(i),
                                      onChanged: _saving
                                          ? null
                                          : (value) => _toggle(
                                              _preferenceType(i),
                                              value,
                                            ),
                                    )
                                  : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!widget.notifications)
                      Padding(
                        key: ValueKey('capability-state-$i'),
                        padding: const EdgeInsets.only(bottom: 14),
                        child: const Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Chưa hỗ trợ',
                            style: WayFloTypography.caption,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          if (widget.notifications && _showPreferences)
            TextButton(
              onPressed: () => Geolocator.openAppSettings(),
              child: const Text('Cài đặt trên điện thoại'),
            ),
          if (widget.notifications && !_showPreferences) ...[
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Tất cả')),
                ButtonSegment(value: true, label: Text('Chưa đọc')),
              ],
              selected: {_unreadOnly},
              onSelectionChanged: _loading || _loadingMore
                  ? null
                  : (values) {
                      setState(() => _unreadOnly = values.first);
                      _load();
                    },
            ),
            LayoutBuilder(
              builder: (context, bounds) {
                final heading = ReferenceSection(
                  _unreadCount == 0
                      ? 'Hộp thư'
                      : 'Hộp thư · $_unreadCount chưa đọc',
                );
                final action = TextButton(
                  onPressed: _unreadCount == 0 || _saving ? null : _readAll,
                  child: const Text('Đọc tất cả'),
                );
                if (bounds.maxWidth < 350 ||
                    MediaQuery.textScalerOf(context).scale(14) > 20) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      heading,
                      Align(alignment: Alignment.centerRight, child: action),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: heading),
                    action,
                  ],
                );
              },
            ),
            if (_loading)
              const Center(child: WayFloLoading(label: 'Đang tải cài đặt…'))
            else if (_inbox.isEmpty && _loadError == null)
              const VisitorStateCard(
                icon: Icons.notifications_none_outlined,
                title: 'Chưa có thông báo',
                message: 'Thông báo mới sẽ xuất hiện tại đây.',
              )
            else
              VisitorFlowCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (var i = 0; i < _inbox.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        onTap: () => _read(_inbox[i]),
                        leading: Icon(
                          _notificationIcon(_inbox[i].type),
                          color: WfDashColors.primary,
                        ),
                        title: Text(
                          _inbox[i].title,
                          style: WayFloTypography.button,
                        ),
                        subtitle: Text(_inbox[i].body),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!_inbox[i].read)
                              const Icon(
                                Icons.circle,
                                size: 8,
                                color: WfDashColors.primary,
                              ),
                            if (_inbox[i].targetType == 'REVIEW' ||
                                _inbox[i].targetType == 'INCIDENT_REPORT' ||
                                _inbox[i].targetType == 'PROMOTION' ||
                                _inbox[i].targetType == 'BUILDING_EVENT') ...[
                              const SizedBox(width: 8),
                              const Icon(Icons.chevron_right),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            if (_loadingMore)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: WayFloLoading(label: 'Đang tải cài đặt…')),
              ),
            if (_moreError != null)
              VisitorConnectionNotice(
                title: 'Chưa tải thêm được',
                message: _moreError!,
                onRetry: _loadMore,
              ),
            if (_hasMore && !_loadingMore && _moreError == null)
              TextButton(onPressed: _loadMore, child: const Text('Xem thêm')),
          ],
        ],
      ),
    );
  }

  String _preferenceType(int index) => switch (index) {
    0 => 'EVENT',
    1 => 'PROMOTION',
    2 => 'ACCOUNT',
    3 => 'INCIDENT',
    _ => 'REVIEW',
  };

  bool _enabled(int index) => _preferences[_preferenceType(index)] ?? true;

  IconData _notificationIcon(String type) => switch (type) {
    'PROMOTION' => Icons.local_offer_outlined,
    'EVENT' => Icons.event_outlined,
    'MAP' => Icons.map_outlined,
    'INCIDENT' => Icons.report_problem_outlined,
    'SHIFT' => Icons.badge_outlined,
    'REVIEW' => Icons.star_outline,
    _ => Icons.notifications_outlined,
  };
}
