import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';
import 'package:wayflo_mobile/features/reviews/presentation/visitor_review_pages.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import 'visitor_widgets.dart';

class VisitorPreviewSettingsPage extends StatefulWidget {
  const VisitorPreviewSettingsPage({
    super.key,
    this.notifications = false,
    this.notificationSource,
  });
  final bool notifications;
  final NotificationSource? notificationSource;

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

  NotificationSource get _notificationSource =>
      widget.notificationSource ?? AppDependencies.notifications;

  @override
  void initState() {
    super.initState();
    if (widget.notifications) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final results = await Future.wait<Object>([
        _notificationSource.preferences(),
        _notificationSource.inbox(size: 20),
        _notificationSource.unreadCount(),
      ]);
      if (!mounted) return;
      setState(() {
        _preferences = results[0] as Map<String, bool>;
        _inbox = results[1] as List<WayfloNotification>;
        _unreadCount = results[2] as int;
      });
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(context, 'Chưa tải được thông báo.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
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
    if (!item.read) await _notificationSource.markRead(item.id);
    if (!mounted) return;
    if (item.targetType == 'REVIEW' && item.targetId?.isNotEmpty == true) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => VisitorReviewDetailPage(reviewId: item.targetId!),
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

  @override
  Widget build(BuildContext context) {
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
              'Thông tin dịch vụ',
              'Cập nhật dịch vụ, bảo trì và tiện ích tòa nhà.',
            ),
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
    return DashVisitorPage(
      modern: true,
      background: widget.notifications
          ? 'soft-waves-portrait.png'
          : 'ice-glass-landscape.png',
      title: widget.notifications
          ? 'Thông báo & Khuyến mãi'
          : 'Cài đặt bản đồ & 3D',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          DiscoveryNotice(
            widget.notifications
                ? 'Chọn loại thông báo bạn muốn nhận trên tài khoản WayFlo.'
                : 'Các tùy chọn bên dưới chưa được kết nối với cấu hình bản đồ hoặc hướng dẫn bằng giọng nói.',
          ),
          const SizedBox(height: 18),
          DashVisitorCard(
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
                              style: const WfDashTextStyle.button(),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                items[i].$3,
                                style: const WfDashTextStyle.body(),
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
                        child: Text('Chưa hỗ trợ', style: WfDashType.caption),
                      ),
                    ),
                ],
              ],
            ),
          ),
          if (widget.notifications) ...[
            Row(
              children: [
                Expanded(
                  child: ReferenceSection(
                    _unreadCount == 0
                        ? 'Hộp thư'
                        : 'Hộp thư · $_unreadCount chưa đọc',
                  ),
                ),
                TextButton(
                  onPressed: _unreadCount == 0 || _saving ? null : _readAll,
                  child: const Text('Đọc tất cả'),
                ),
              ],
            ),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_inbox.isEmpty)
              const VisitorStateCard(
                icon: Icons.notifications_none_outlined,
                title: 'Chưa có thông báo',
                message: 'Thông báo mới sẽ xuất hiện tại đây.',
              )
            else
              DashVisitorCard(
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
                          style: const WfDashTextStyle.button(),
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
                            if (_inbox[i].targetType == 'REVIEW') ...[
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
          ],
        ],
      ),
    );
  }

  String _preferenceType(int index) => switch (index) {
    0 => 'EVENT',
    1 => 'PROMOTION',
    _ => 'ACCOUNT',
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
