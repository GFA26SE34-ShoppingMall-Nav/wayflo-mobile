import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import '../data/visitor_offer.dart';

class OfferDetailPage extends StatelessWidget {
  const OfferDetailPage({super.key, required this.offer, this.onOpenBuilding});
  final VisitorOffer offer;
  final VoidCallback? onOpenBuilding;

  @override
  Widget build(BuildContext context) => DiscoveryTheme(
    child: Scaffold(
      backgroundColor: WfColors.backgroundPage,
      appBar: AppBar(title: const Text('Chi tiết ưu đãi')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (offer.isDemo) ...[
            const DiscoveryNotice(
              'Ưu đãi demo · Chưa kết nối API, không thể sử dụng tại cửa hàng.',
              danger: true,
            ),
            const SizedBox(height: 14),
          ],
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: WfColors.backgroundSubtle,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.confirmation_number_outlined,
                  size: 38,
                  color: WfColors.actionPrimary,
                ),
                const SizedBox(height: 24),
                if (offer.benefitLabel?.isNotEmpty == true) ...[
                  Text(
                    offer.benefitLabel!,
                    style: WfType.label.copyWith(color: WfColors.actionPrimary),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  offer.title,
                  style: const TextStyle(
                    color: WfColors.textHeading,
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 12),
                Text(offer.merchantName, style: WfType.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _section('Thông tin chương trình', [
            Text(
              offer.description,
              style: const TextStyle(
                height: 1.6,
                color: AppColors.textSecondary,
              ),
            ),
            if (offer.validityLabel?.isNotEmpty == true) ...[
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 18,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(offer.validityLabel!)),
                ],
              ),
            ],
          ]),
          const SizedBox(height: 14),
          _section('Nơi áp dụng', [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.apartment_rounded, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.merchantName,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        offer.buildingName,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ]),
          const SizedBox(height: 14),
          _section('Điều kiện áp dụng', [
            Text(
              offer.terms,
              style: const TextStyle(
                height: 1.6,
                color: AppColors.textSecondary,
              ),
            ),
          ]),
          if (onOpenBuilding != null) ...[
            const SizedBox(height: 20),
            AppPrimaryButton(
              text: 'Xem tòa nhà',
              icon: Icons.apartment_rounded,
              onPressed: onOpenBuilding,
            ),
          ],
        ],
      ),
    ),
  );

  Widget _section(String title, List<Widget> children) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}
