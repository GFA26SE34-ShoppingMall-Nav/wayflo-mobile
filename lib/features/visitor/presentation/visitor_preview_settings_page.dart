import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/sky_mobile_page.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';

/// Controls are a UI preview, not a claim that navigation or push is enabled.
class VisitorPreviewSettingsPage extends StatefulWidget {
  const VisitorPreviewSettingsPage({super.key, this.notifications = false});
  final bool notifications;
  @override
  State<VisitorPreviewSettingsPage> createState() =>
      _VisitorPreviewSettingsPageState();
}

class _VisitorPreviewSettingsPageState
    extends State<VisitorPreviewSettingsPage> {
  final _values = [true, false, true];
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
              'Tùy chọn giao diện mẫu, chưa phát giọng nói chỉ đường.',
            ),
            (
              Icons.storefront_outlined,
              'Hiển thị tiện ích trong tòa nhà',
              'Xem trước cách hiển thị cửa hàng và tiện ích.',
            ),
          ];
    return SkyMobilePage(
      title: widget.notifications
          ? 'Thông báo & Khuyến mãi'
          : 'Cài đặt bản đồ & 3D',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const DiscoveryNotice(
            'Bản xem trước · Các công tắc chỉ minh họa trong phiên này, chưa thay đổi bản đồ hoặc bật thông báo thật.',
          ),
          const SizedBox(height: 18),
          if (!widget.notifications) ...[
            const DiscoveryBanner(
              title: 'Bản xem trước',
              subtitle: 'Tùy chỉnh trải nghiệm bản đồ và tiện ích.',
              icon: Icons.layers_outlined,
            ),
            const SizedBox(height: 18),
          ],
          SkyCard(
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
                        DiscoveryIcon(icon: items[i].$1),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: false,
                            title: Text(
                              items[i].$2,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                items[i].$3,
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.5,
                                ),
                              ),
                            ),
                            value: _values[i],
                            onChanged: (value) =>
                                setState(() => _values[i] = value),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (widget.notifications) ...[
            const ReferenceSection('Thông báo mẫu'),
            for (final item in const [
              (
                'Khám phá sự kiện cuối tuần',
                'Các hoạt động âm nhạc và sáng tạo đang chờ bạn. Nội dung demo.',
              ),
              (
                'Một ưu đãi mới dành cho bạn',
                'Tham khảo chương trình mẫu trong tab Ưu đãi. Không phải thông báo thật.',
              ),
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SkyCard(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const DiscoveryIcon(
                        icon: Icons.notifications_outlined,
                        size: 54,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Dữ liệu mẫu',
                              style: TextStyle(
                                fontSize: 11,
                                color: WfColors.actionPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.$1,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              item.$2,
                              style: const TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                color: WfColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
