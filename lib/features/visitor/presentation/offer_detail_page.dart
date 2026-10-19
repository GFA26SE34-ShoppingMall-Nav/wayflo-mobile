import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import '../data/visitor_offer.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'visitor_offer_poi_page.dart';

class OfferDetailPage extends StatelessWidget {
  const OfferDetailPage({super.key, required this.offer, this.onOpenBuilding});
  final VisitorOffer offer;
  final VoidCallback? onOpenBuilding;

  @override
  Widget build(BuildContext context) => DashVisitorTheme(
    modern: true,
    background: 'bag-ticket-landscape.png',
    child: DashVisitorScaffold(
      background: 'bag-ticket-landscape.png',
      backgroundColor: WfDashColors.background,
      appBar: AppBar(title: const Text('Chi tiết ưu đãi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (offer.isDemo) ...[
            const DiscoveryNotice(
              'Ưu đãi demo · Chưa kết nối API, không thể sử dụng tại cửa hàng.',
              danger: true,
            ),
            const SizedBox(height: 14),
          ],
          if (offer.bannerUrl?.isNotEmpty == true) ...[
            AppImageThumbnail(
              url: offer.bannerUrl,
              width: double.infinity,
              height: 200,
              icon: Icons.confirmation_number_outlined,
            ),
            const SizedBox(height: 16),
          ],
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: WfDashColors.tint50,
              borderRadius: WfDashRadius.all,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.confirmation_number_outlined,
                  size: 38,
                  color: WfDashColors.primary,
                ),
                const SizedBox(height: 24),
                if (offer.benefitLabel?.isNotEmpty == true) ...[
                  Text(
                    offer.benefitLabel!,
                    style: WfDashTypography.label.copyWith(
                      color: WfDashColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  offer.title,
                  style: const WfDashTextStyle.pageTitle(
                    color: WfDashColors.text,
                  ),
                ),
                const SizedBox(height: 12),
                Text(offer.merchantName, style: WfDashType.body),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _section('Thông tin chương trình', [
            Text(
              offer.description,
              style: const WfDashTextStyle.body(
                color: WfDashColors.textSecondary,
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
                    color: WfDashColors.primary,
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
                const Icon(
                  Icons.apartment_rounded,
                  color: WfDashColors.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        offer.merchantName,
                        style: const WfDashTextStyle.button(),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        offer.buildingName,
                        style: const WfDashTextStyle.body(
                          color: WfDashColors.textSecondary,
                        ),
                      ),
                      if (offer.floorName?.isNotEmpty == true)
                        Text(offer.floorName!),
                    ],
                  ),
                ),
              ],
            ),
          ]),
          if (offer.terms.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            _section('Điều kiện áp dụng', [
              Text(
                offer.terms,
                style: const WfDashTextStyle.body(
                  color: WfDashColors.textSecondary,
                ),
              ),
            ]),
          ],
          if (!offer.isDemo &&
              offer.buildingId?.isNotEmpty == true &&
              offer.poiId?.isNotEmpty == true) ...[
            const SizedBox(height: 20),
            AppPrimaryButton(
              text: 'Xem nơi áp dụng / chỉ đường',
              icon: Icons.place_outlined,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => VisitorOfferPoiPage(offer: offer),
                ),
              ),
            ),
          ],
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
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: WfDashRadius.all,
      border: Border.all(color: WfDashColors.cardBorder),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const WfDashTextStyle.cardTitle()),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );
}
