import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
export 'visitor_assistant_page.dart';
import '../data/visitor_offer.dart';
import 'offer_detail_page.dart';
import 'visitor_widgets.dart';

class VisitorOffersPage extends StatelessWidget {
  const VisitorOffersPage({
    super.key,
    required this.onExplore,
    this.offers = visitorDemoOffers,
  });
  final VoidCallback onExplore;
  final List<VisitorOffer> offers;
  @override
  Widget build(BuildContext context) => VisitorPage(
    title: 'Ưu đãi',
    subtitle: 'Khám phá thêm, trải nghiệm nhiều hơn',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [AppColors.primary, Color(0xFF5489F5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.local_offer_outlined, color: Colors.white, size: 34),
              SizedBox(height: 24),
              Text(
                'Một điểm đến,\nnhiều điều thú vị',
                style: TextStyle(
                  fontSize: 25,
                  height: 1.25,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Các chương trình từ cửa hàng yêu thích của bạn.',
                style: TextStyle(color: Colors.white, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        if (offers.any((offer) => offer.isDemo)) ...[
          const Text(
            'Dữ liệu mẫu · Chương trình và thương hiệu minh họa, không thể đổi ưu đãi.',
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (offers.isNotEmpty)
          for (final offer in offers)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (offer.benefitLabel != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      offer.benefitLabel!,
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                VisitorPlaceTile(
                  title: offer.title,
                  subtitle: '${offer.merchantName} · ${offer.buildingName}',
                  icon: Icons.confirmation_number_outlined,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => OfferDetailPage(offer: offer),
                    ),
                  ),
                ),
              ],
            )
        else
          VisitorStateCard(
            icon: Icons.confirmation_number_outlined,
            title: 'Ưu đãi đang được chuẩn bị',
            message:
                'Ưu đãi sẽ xuất hiện tại đây khi có chương trình được công bố. Hãy khám phá các tòa nhà và cửa hàng trong lúc chờ nhé.',
            action: 'Khám phá tòa nhà',
            onAction: onExplore,
          ),
      ],
    ),
  );
}
