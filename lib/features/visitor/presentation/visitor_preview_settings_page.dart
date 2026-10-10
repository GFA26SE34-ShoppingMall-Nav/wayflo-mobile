import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';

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
    final labels = widget.notifications
        ? ['Sự kiện tại tòa nhà', 'Ưu đãi cửa hàng', 'Thông tin dịch vụ']
        : [
            'Hiển thị bản đồ 3D',
            'Hướng dẫn bằng giọng nói',
            'Hiển thị tiện ích trong tòa nhà',
          ];
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.notifications
              ? 'Thông báo & Khuyến mãi'
              : 'Cài đặt bản đồ & 3D',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Bản xem trước · Các công tắc chỉ minh họa giao diện trong phiên này, chưa thay đổi bản đồ hoặc bật thông báo thật.',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            child: Column(
              children: [
                for (var i = 0; i < labels.length; i++)
                  SwitchListTile(
                    title: Text(labels[i]),
                    value: _values[i],
                    onChanged: (value) => setState(() => _values[i] = value),
                  ),
              ],
            ),
          ),
          if (widget.notifications) ...[
            const SizedBox(height: 24),
            const Text(
              'Thông báo mẫu',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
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
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    leading: const Icon(
                      Icons.notifications_outlined,
                      color: AppColors.primary,
                    ),
                    title: Text(item.$1),
                    subtitle: Text(item.$2),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
