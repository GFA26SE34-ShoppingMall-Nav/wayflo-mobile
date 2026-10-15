import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/sky_mobile_page.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';

class PersonalizationSummaryPage extends StatefulWidget {
  const PersonalizationSummaryPage({super.key});

  @override
  State<PersonalizationSummaryPage> createState() =>
      _PersonalizationSummaryPageState();
}

class _PersonalizationSummaryPageState
    extends State<PersonalizationSummaryPage> {
  bool _pauseLearning = false;

  final List<
    ({
      String icon,
      String title,
      String source,
      String? confidence,
      IconData iconData,
    })
  >
  _signals = [
    (
      icon: 'family',
      title: 'Gia đình có con nhỏ',
      source: 'Bạn chọn: lúc đăng ký',
      confidence: null,
      iconData: Icons.family_restroom_rounded,
    ),
    (
      icon: 'coffee',
      title: 'Thích cà phê',
      source: 'AI suy ra: 12 lượt tìm • 8 lần chỉ đường',
      confidence: '88% tin cậy',
      iconData: Icons.local_cafe_rounded,
    ),
    (
      icon: 'vietnamese',
      title: 'Hay ăn món Việt',
      source: 'AI suy ra: 9 lượt tìm • 8 lần ghé',
      confidence: '78% tin cậy',
      iconData: Icons.ramen_dining_rounded,
    ),
    (
      icon: 'elevator',
      title: 'Ưu tiên thang máy',
      source: 'Bạn chọn: trong Cách đi mặc định',
      confidence: null,
      iconData: Icons.elevator_rounded,
    ),
    (
      icon: 'weekend',
      title: 'Đi cuối tuần buổi tối',
      source: 'AI suy ra: 7/9 lộ trình gần đây',
      confidence: '82% tin cậy',
      iconData: Icons.nights_stay_rounded,
    ),
  ];

  void _removeSignal(int index) {
    final title = _signals[index].title;
    setState(() => _signals.removeAt(index));
    AppTopNotification.showInfo(context, 'Đã xóa tín hiệu mẫu: $title');
  }

  void _handleResetPreferences() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Đặt lại sở thích'),
        content: const Text(
          'Chỉ xóa các tín hiệu minh họa trên màn hình này, không đặt lại sở thích đã lưu của bạn.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              setState(() => _signals.clear());
              AppTopNotification.showInfo(
                context,
                'Đã xóa các tín hiệu minh họa trong phiên này.',
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFFECEC),
              foregroundColor: const Color(0xFFDC2626),
            ),
            child: const Text('Đặt lại'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => SkyMobilePage(
    title: 'AI hiểu gì về bạn',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
      children: [
        const DiscoveryBanner(
          title: 'Hồ sơ cá nhân hóa',
          subtitle:
              'Tìm hiểu cách sở thích có thể ảnh hưởng tới gợi ý của WayFlo.',
          icon: Icons.auto_awesome_outlined,
        ),
        const SizedBox(height: 18),
        const DiscoveryNotice(
          'Dữ liệu minh họa · Các tín hiệu và thao tác ở màn này chỉ là bản mẫu, không thay đổi hồ sơ thật.',
        ),
        const SizedBox(height: 18),
        SkyCard(
          color: WfColors.actionPrimary,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'HỒ SƠ HÀNH TRÌNH MẪU',
                style: TextStyle(fontSize: 11, color: Colors.white70),
              ),
              const SizedBox(height: 10),
              const Text(
                'Trải nghiệm phù hợp với sở thích của bạn',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Danh mục yêu thích và nhu cầu di chuyển giúp định hướng các gợi ý.',
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (var i = 0; i < _signals.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: SkyCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DiscoveryIcon(icon: _signals[i].iconData, size: 52),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _signals[i].title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _signals[i].confidence == null
                                  ? 'Lựa chọn minh họa'
                                  : 'Tín hiệu mẫu',
                              style: const TextStyle(
                                fontSize: 12,
                                color: WfColors.actionPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Xóa tín hiệu mẫu',
                        onPressed: () => _removeSignal(i),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 21,
                          color: WfColors.statusDanger,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const ReferenceSection('Ảnh hưởng tới gợi ý'),
        const DiscoveryNotice(
          'Sở thích và cách di chuyển có thể giúp ưu tiên địa điểm, tiện ích và lộ trình phù hợp hơn. Nội dung trên chỉ minh họa.',
        ),
        const SizedBox(height: 18),
        SkyCard(
          child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Tắt cá nhân hóa'),
            subtitle: const Text(
              'Công tắc mẫu trong phiên xem trước, không thay đổi dữ liệu thật.',
            ),
            value: _pauseLearning,
            onChanged: (v) => setState(() => _pauseLearning = v),
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: _handleResetPreferences,
          icon: const Icon(Icons.restart_alt_rounded),
          label: const Text('Đặt lại sở thích'),
        ),
      ],
    ),
  );
}
