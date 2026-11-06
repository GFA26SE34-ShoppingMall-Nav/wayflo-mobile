import 'dart:async';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/approved_entry_background.dart';
import 'package:wayflo_mobile/core/widgets/app_design_widgets.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import '../data/visitor_offer.dart';
import 'visitor_offer_poi_page.dart';
import 'visitor_event_building_page.dart';

class OfferDetailPage extends StatefulWidget {
  const OfferDetailPage({super.key, required this.offer, this.onOpenBuilding});
  final VisitorOffer offer;
  final VoidCallback? onOpenBuilding;
  @override
  State<OfferDetailPage> createState() => _OfferDetailPageState();
}

class _OfferDetailPageState extends State<OfferDetailPage> {
  VisitorOffer get offer => widget.offer;
  @override
  void initState() {
    super.initState();
    unawaited(_track());
  }

  Future<void> _track() async {
    if (offer.isDemo ||
        offer.buildingId?.isNotEmpty != true ||
        offer.id.isEmpty) {
      return;
    }
    try {
      await AppDependencies.dioClient.dio.post<void>(
        '/api/v1/buildings/${Uri.encodeComponent(offer.buildingId!)}/views',
        data: {'targetType': 'PROMOTION', 'targetId': offer.id},
      );
    } catch (_) {
      /* Analytics never blocks browsing or retries the UI operation. */
    }
  }

  bool get _linked =>
      !offer.isDemo &&
      offer.buildingId?.isNotEmpty == true &&
      offer.poiId?.isNotEmpty == true;
  void _shop(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => VisitorOfferPoiPage(offer: offer)),
  );
  void _directions(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => VisitorEventBuildingPage(
        buildingId: offer.buildingId!,
        poiId: offer.poiId!,
        openDirections: true,
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const ApprovedEntryBackground(),
      Scaffold(
        backgroundColor: WayFloTokens.transparent,
        appBar: AppBar(
          backgroundColor: WayFloTokens.transparent,
          surfaceTintColor: WayFloTokens.transparent,
          toolbarHeight: MediaQuery.textScalerOf(context).scale(28) > 36
              ? MediaQuery.textScalerOf(context).scale(28) * (68 / 28) + 12
              : 56,
          title: const Text('Chi tiết ưu đãi', style: WayFloTypography.title1),
          centerTitle: false,
          leading: Padding(
            padding: const EdgeInsetsDirectional.only(start: 8),
            child: Center(
              child: IconButton(
                tooltip: 'Quay lại',
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back_rounded),
                style: IconButton.styleFrom(
                  shape: const CircleBorder(),
                  backgroundColor: WayFloTokens.glassSurface,
                  foregroundColor: WayFloTokens.brandBlue,
                ),
              ),
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            if (offer.isDemo)
              const DiscoveryNotice(
                'Ưu đãi demo · Không thể sử dụng tại cửa hàng.',
                danger: true,
              ),
            _OfferTicket(key: ValueKey(offer.id), offer: offer),
            const SizedBox(height: 16),
            Material(
              color: WayFloTokens.glassTint,
              borderRadius: WayFloTokens.radiusCard,
              elevation: 3,
              shadowColor: WayFloTokens.shadowFloating,
              clipBehavior: Clip.antiAlias,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                leading: const CircleAvatar(
                  radius: 22,
                  backgroundColor: WayFloTokens.selectedFill,
                  foregroundColor: WayFloTokens.brandBlue,
                  child: Icon(Icons.storefront_outlined),
                ),
                title: Text(
                  offer.merchantName,
                  style: WayFloTypography.headline,
                ),
                subtitle: Text(
                  [
                    offer.buildingName,
                    if (offer.floorName?.isNotEmpty == true) offer.floorName!,
                  ].join(' · '),
                  style: WayFloTypography.caption,
                ),
                trailing: _linked
                    ? const CircleAvatar(
                        radius: 14,
                        backgroundColor: WayFloTokens.selectedFill,
                        foregroundColor: WayFloTokens.brandBlue,
                        child: Icon(Icons.chevron_right_rounded),
                      )
                    : null,
                onTap: _linked ? () => _shop(context) : null,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Thông tin chương trình',
              style: WayFloTypography.headline,
            ),
            const Divider(height: 16, color: WayFloTokens.separatorOpaque),
            Text(
              offer.description.isEmpty
                  ? 'Chưa có mô tả ưu đãi.'
                  : offer.description,
              style: WayFloTypography.body,
            ),
            if (offer.terms.trim().isNotEmpty) ...[
              const SizedBox(height: 24),
              const Text('Điều kiện áp dụng', style: WayFloTypography.headline),
              const SizedBox(height: 8),
              Text(offer.terms, style: WayFloTypography.body),
            ],
            if (widget.onOpenBuilding != null)
              TextButton(
                onPressed: widget.onOpenBuilding,
                child: const Text('Xem tòa nhà'),
              ),
          ],
        ),
        bottomNavigationBar: !_linked
            ? null
            : DecoratedBox(
                decoration: const BoxDecoration(
                  color: WayFloTokens.glassSurface,
                  borderRadius: WayFloTokens.radiusSheet,
                ),
                child: SafeArea(
                  top: false,
                  minimum: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: WayFloButton(
                    label: 'Chỉ đường đến cửa hàng',
                    icon: Icons.near_me_outlined,
                    shape: const StadiumBorder(),
                    onPressed: () => _directions(context),
                  ),
                ),
              ),
      ),
    ],
  );
}

class _OfferTicket extends StatelessWidget {
  const _OfferTicket({super.key, required this.offer});

  final VisitorOffer offer;

  @override
  Widget build(BuildContext context) {
    final status = offer.isDemo
        ? 'Dữ liệu xem trước'
        : offer.isOngoing
        ? 'Đang diễn ra'
        : 'Sắp diễn ra';
    final statusColor = offer.isDemo
        ? WayFloTokens.textSecondary
        : offer.isOngoing
        ? WayFloTokens.successText
        : WayFloTokens.brandBlue;
    final images = <String>{
      for (final url in [
        if (offer.bannerUrl != null) offer.bannerUrl!,
        ...offer.imageUrls,
      ])
        if (_isImageUrl(url)) url.trim(),
    }.toList();
    return LayoutBuilder(
      builder: (context, bounds) {
        final height = (bounds.maxWidth * .42).clamp(100.0, 220.0);
        return PhysicalShape(
          clipper: _OfferTicketOutline(height + 12),
          elevation: 3,
          shadowColor: WayFloTokens.shadowFloating,
          color: WayFloTokens.bgPrimary,
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: SizedBox(
                  height: height,
                  child: images.length > 1
                      ? _OfferPhotoCarousel(images: images)
                      : _OfferPhoto(url: images.firstOrNull),
                ),
              ),
              const SizedBox(
                height: 16,
                child: CustomPaint(painter: _OfferTicketSeam()),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.circle, size: 8, color: statusColor),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            status,
                            style: WayFloTypography.caption.copyWith(
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(offer.title, style: WayFloTypography.title3),
                    if (offer.benefitLabel?.isNotEmpty == true) ...[
                      const SizedBox(height: 8),
                      Text(
                        offer.benefitLabel!,
                        style: WayFloTypography.headline.copyWith(
                          color: WayFloTokens.brandBlue,
                        ),
                      ),
                    ],
                    if (offer.validityLabel?.isNotEmpty == true) ...[
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.calendar_today_outlined,
                            size: 18,
                            color: WayFloTokens.brandBlue,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              offer.validityLabel!,
                              style: WayFloTypography.subheadline,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  static bool _isImageUrl(String value) {
    final uri = Uri.tryParse(value.trim());
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }
}

class _OfferPhoto extends StatelessWidget {
  const _OfferPhoto({this.url});

  final String? url;

  @override
  Widget build(BuildContext context) => AppImageThumbnail(
    url: url,
    width: double.infinity,
    height: double.infinity,
    radius: WayFloTokens.radiusControlValue,
    decodeWidth: 1080,
    icon: Icons.local_offer_outlined,
  );
}

class _OfferPhotoCarousel extends StatefulWidget {
  const _OfferPhotoCarousel({required this.images});

  final List<String> images;

  @override
  State<_OfferPhotoCarousel> createState() => _OfferPhotoCarouselState();
}

class _OfferPhotoCarouselState extends State<_OfferPhotoCarousel> {
  final _controller = PageController(viewportFraction: .9);
  int _page = 0;

  @override
  void didUpdateWidget(covariant _OfferPhotoCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_page >= widget.images.length) _page = widget.images.length - 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      PageView.builder(
        key: const ValueKey('offer-photo-carousel'),
        controller: _controller,
        padEnds: false,
        itemCount: widget.images.length,
        onPageChanged: (page) => setState(() => _page = page),
        itemBuilder: (context, index) => Padding(
          padding: const EdgeInsetsDirectional.only(end: 6),
          child: _OfferPhoto(url: widget.images[index]),
        ),
      ),
      Positioned(
        left: 8,
        right: 8,
        bottom: 8,
        child: IgnorePointer(
          child: Semantics(
            container: true,
            label: 'Ảnh ${_page + 1} trên ${widget.images.length}',
            child: Center(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: WayFloTokens.scrim,
                  borderRadius: WayFloTokens.radiusControl,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  child: Wrap(
                    key: const ValueKey('offer-photo-dots'),
                    alignment: WrapAlignment.center,
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (var index = 0; index < widget.images.length; index++)
                        AnimatedContainer(
                          key: ValueKey('offer-photo-dot-$index'),
                          duration: MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : WayFloTokens.motionFast,
                          width: index == _page ? 12 : 6,
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: WayFloTokens.radiusControl,
                            color: index == _page
                                ? WayFloTokens.bgPrimary
                                : WayFloTokens.mediaLabelDim,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

class _OfferTicketOutline extends CustomClipper<Path> {
  const _OfferTicketOutline(this.seam);
  final double seam;

  @override
  Path getClip(Size size) {
    final outline = Path()
      ..addRRect(WayFloTokens.radiusCard.toRRect(Offset.zero & size));
    final notches = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, seam), radius: 8))
      ..addOval(Rect.fromCircle(center: Offset(size.width, seam), radius: 8));
    return Path.combine(PathOperation.difference, outline, notches);
  }

  @override
  bool shouldReclip(_OfferTicketOutline oldClipper) => seam != oldClipper.seam;
}

class _OfferTicketSeam extends CustomPainter {
  const _OfferTicketSeam();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = WayFloTokens.controlBorder;
    final y = size.height / 2;
    for (var x = 16.0; x + 5 <= size.width - 16; x += 9) {
      canvas.drawLine(Offset(x, y), Offset(x + 5, y), paint);
    }
  }

  @override
  bool shouldRepaint(_OfferTicketSeam oldDelegate) => false;
}
