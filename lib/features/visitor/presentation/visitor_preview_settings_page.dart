import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/sky_mobile_page.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import 'visitor_widgets.dart';

/// Honest capability screen for settings whose backend/device integration is
/// not available yet. It never mutates a switch only for the current session.
class VisitorPreviewSettingsPage extends StatelessWidget {
  const VisitorPreviewSettingsPage({super.key, this.notifications = false});
  final bool notifications;
  @override
  Widget build(BuildContext context) {
    final items = notifications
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
      title: notifications ? 'Thông báo & Khuyến mãi' : 'Cài đặt bản đồ & 3D',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          DiscoveryNotice(
            notifications
                ? 'API hộp thư, push, đăng ký thiết bị và tùy chọn thông báo chưa khả dụng.'
                : 'Các tùy chọn bên dưới chưa được kết nối với cấu hình bản đồ hoặc hướng dẫn bằng giọng nói.',
          ),
          const SizedBox(height: 18),
          if (!notifications) ...[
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
                            value: false,
                            onChanged: null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (notifications) ...[
            const ReferenceSection('Hộp thư'),
            const VisitorStateCard(
              icon: Icons.notifications_off_outlined,
              title: 'Chưa có dịch vụ thông báo',
              message:
                  'Thông báo sẽ xuất hiện khi máy chủ hỗ trợ hộp thư và đăng ký thiết bị.',
            ),
          ],
        ],
      ),
    );
  }
}
