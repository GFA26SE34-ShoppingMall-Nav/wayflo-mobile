import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/visitor_profile_draft.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_widgets.dart';

class ProfileReadyPage extends StatelessWidget {
  const ProfileReadyPage({super.key, required this.draft});

  final VisitorProfileDraft draft;

  String _joinOrDefault(Iterable<String> values, String fallback) {
    return values.isEmpty ? fallback : values.take(3).join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    return SetupScaffold(
      padding: const EdgeInsets.fromLTRB(24, 34, 24, 22),
      child: Column(
        children: [
          Container(
            width: 92,
            height: 92,
            decoration: const BoxDecoration(
              color: Color(0xFFE6F8F1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_outline_rounded,
              color: Color(0xFF16A36A),
              size: 54,
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Hồ sơ của bạn đã sẵn sàng',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: setupText,
              fontSize: 29,
              height: 1.15,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'WayFlo dùng những thông tin này cho lần tìm kiếm đầu tiên.',
            textAlign: TextAlign.center,
            style: TextStyle(color: setupMuted, fontSize: 13.5, height: 1.45),
          ),
          const SizedBox(height: 28),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _SummaryRow(
                  icon: Icons.person_outline_rounded,
                  label: 'Bạn là',
                  value: draft.userType ?? 'Chưa chọn',
                ),
                const Divider(height: 24, color: Color(0xFFEDF0F5)),
                _SummaryRow(
                  icon: Icons.flag_outlined,
                  label: 'Mục đích',
                  value: _joinOrDefault(draft.visitPurposes, 'Chưa chọn'),
                ),
                const Divider(height: 24, color: Color(0xFFEDF0F5)),
                _SummaryRow(
                  icon: Icons.favorite_border_rounded,
                  label: 'Sở thích',
                  value: _joinOrDefault(draft.interests.values, 'Chưa chọn'),
                ),
                const Divider(height: 24, color: Color(0xFFEDF0F5)),
                _SummaryRow(
                  icon: Icons.payments_outlined,
                  label: 'Mức chi tiêu',
                  value: draft.budget ?? 'Chưa chọn',
                ),
                const SizedBox(height: 15),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5FC),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.auto_awesome_rounded,
                        color: setupBlue,
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Hồ sơ sẽ tự động tinh chỉnh theo từng địa điểm bạn tìm kiếm và ghé thăm.',
                          style: TextStyle(
                            color: setupMuted,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.tune_rounded, size: 17),
            label: const Text('Chỉnh sửa trong Cài đặt'),
            style: TextButton.styleFrom(foregroundColor: setupMuted),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute<void>(builder: (_) => const HomePage()),
                  (route) => false,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: setupBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Bắt đầu khám phá',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, size: 19),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
  });
  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: setupMuted, size: 18),
        const SizedBox(width: 9),
        SizedBox(
          width: 78,
          child: Text(
            label,
            style: const TextStyle(color: setupMuted, fontSize: 12.5),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: setupText,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
