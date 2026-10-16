import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/sky_mobile_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';

/// The backend does not expose inferred AI signals or controls for deleting,
/// resetting, or pausing them. Keep this route honest until that contract exists.
class PersonalizationSummaryPage extends StatelessWidget {
  const PersonalizationSummaryPage({super.key});

  @override
  Widget build(BuildContext context) => SkyMobilePage(
    title: 'AI hiểu gì về bạn',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: const [
        DiscoveryBanner(
          title: 'Hồ sơ cá nhân hóa',
          subtitle:
              'WayFlo chỉ hiển thị dữ liệu cá nhân hóa khi có nguồn từ máy chủ.',
          icon: Icons.auto_awesome_outlined,
        ),
        SizedBox(height: 18),
        VisitorStateCard(
          icon: Icons.insights_outlined,
          title: 'Chưa có dữ liệu phân tích',
          message:
              'Máy chủ hiện chưa cung cấp tín hiệu AI suy luận, độ tin cậy hoặc API để xóa và tạm dừng học. Các sở thích bạn đã chọn vẫn được quản lý trong phần chỉnh sửa sở thích.',
        ),
      ],
    ),
  );
}
