import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
export 'visitor_assistant_page.dart';
import '../data/visitor_offer.dart';
import 'offer_detail_page.dart';
import 'visitor_widgets.dart';

class VisitorOffersPage extends StatelessWidget {
  const VisitorOffersPage({
    super.key,
    required this.onExplore,
    this.offers = const [],
  });
  final VoidCallback onExplore;
  final List<VisitorOffer> offers;
  @override
  Widget build(BuildContext context) => VisitorPage(
    background: 'bag-ice-portrait.png',
    title: 'Ưu đãi',
    subtitle: 'Khám phá thêm, trải nghiệm nhiều hơn',
    child: ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        const DiscoveryBanner(
          title: 'Một điểm đến,\nnhiều điều thú vị',
          subtitle: 'Các chương trình từ cửa hàng yêu thích của bạn.',
          icon: Icons.redeem_outlined,
        ),
        const SizedBox(height: 20),
        const DiscoveryNotice(
          'Hệ thống hiện chưa cung cấp API ưu đãi. WayFlo sẽ chỉ hiển thị chương trình do cửa hàng công bố khi dịch vụ này sẵn sàng.',
        ),
        const SizedBox(height: 16),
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
                      style: const WfDashTextStyle.button(
                        color: WfDashColors.primary,
                      ),
                    ),
                  ),
                VisitorPlaceTile(
                  title: offer.title,
                  subtitle: '${offer.merchantName} · ${offer.buildingName}',
                  icon: Icons.confirmation_number_outlined,
                  badge: offer.isDemo ? 'DỮ LIỆU XEM TRƯỚC' : null,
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
