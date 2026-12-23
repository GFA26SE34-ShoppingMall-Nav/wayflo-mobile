import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import '../data/recommendation_models.dart';
import '../data/recommendation_source.dart';
import 'recommendation_controller.dart';
import 'home_recommendation_card.dart';

class HomeRecommendationsPage extends StatefulWidget {
  const HomeRecommendationsPage({super.key, this.source, this.onPoiSelected});
  final RecommendationSource? source;
  final ValueChanged<PoiRecommendation>? onPoiSelected;
  @override
  State<HomeRecommendationsPage> createState() =>
      _HomeRecommendationsPageState();
}

class _HomeRecommendationsPageState extends State<HomeRecommendationsPage> {
  late RecommendationController _controller;
  RecommendationSectionKind _selected = RecommendationSectionKind.forYou;
  bool get _personal => _selected == RecommendationSectionKind.forYou;

  @override
  void initState() {
    super.initState();
    _createController();
  }

  void _createController() {
    _controller = RecommendationController(
      source: widget.source ?? AppDependencies.recommendations,
      surface: RecommendationSurface.home,
    );
    unawaited(_controller.load());
  }

  @override
  void didUpdateWidget(covariant HomeRecommendationsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source) {
      _controller.dispose();
      _createController();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _open(PoiRecommendation poi) {
    if (widget.onPoiSelected case final select?) {
      select(poi);
      return;
    }
    unawaited(
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => VisitorPoiDetailPage(
            poi: poi.toVisitorPoi(),
            imageUrl: poi.imageUrl ?? poi.logoUrl,
            viewSource: ViewSource.recommendation,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ContinuousPageBackground(
    child: DashVisitorTheme(
      child: VisitorFlowScaffold(
        body: SafeArea(
          bottom: false,
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => LayoutBuilder(
              builder: (context, box) {
                final items =
                    _controller.data
                        .section(_selected)
                        ?.items
                        .whereType<PoiRecommendation>()
                        .toList() ??
                    <PoiRecommendation>[];
                final width = box.maxWidth - WfDashSpace.pageGutter * 2;
                final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
                final columns = width < 300 || scale > 1.5
                    ? 1
                    : width >= 700
                    ? 3
                    : 2;
                final cardWidth =
                    (width - WfDashSpace.cardGap * (columns - 1)) / columns;
                final hasPhotos = items.any(HomeRecommendationCard.hasPhoto);
                final imageHeight = hasPhotos
                    ? cardWidth / (columns == 1 ? 1.8 : 1.15)
                    : WfDashSize.recommendationLogoBandHeight;
                final extent = _cardHeight(
                  context,
                  items,
                  cardWidth,
                  imageHeight,
                );
                return WayFloRefreshIndicator(
                  onRefresh: _controller.load,
                  child: CustomScrollView(
                    key: PageStorageKey(
                      'home-recommendations-${_selected.wire}',
                    ),
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          WfDashSpace.pageGutter,
                          WayFloTokens.space16,
                          WfDashSpace.pageGutter,
                          WayFloTokens.space24,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (Navigator.canPop(context)) ...[
                                const AppBackButton(),
                                const SizedBox(height: WayFloTokens.space12),
                              ],
                              const Text(
                                'Gợi ý cho bạn',
                                style: WayFloTypography.title1,
                              ),
                              const SizedBox(height: WayFloTokens.space8),
                              Text(
                                _personal
                                    ? 'Khám phá những nơi hợp gu bạn.'
                                    : 'Những điểm đến đáng khám phá.',
                                style: WayFloTypography.body.copyWith(
                                  color: WfDashColors.textSecondary,
                                ),
                              ),
                              const SizedBox(height: WayFloTokens.space20),
                              WayFloSegmentedControl<RecommendationSectionKind>(
                                segments: const {
                                  RecommendationSectionKind.forYou:
                                      'Dành cho bạn',
                                  RecommendationSectionKind.popular: 'Nổi bật',
                                },
                                selected: _selected,
                                onSelectionChanged: (value) =>
                                    setState(() => _selected = value),
                              ),
                              const SizedBox(height: WayFloTokens.space24),
                              Row(
                                children: [
                                  Icon(
                                    _personal
                                        ? Icons.auto_awesome_outlined
                                        : Icons.star_outline_rounded,
                                    size: 24,
                                    color: WfDashColors.primary,
                                  ),
                                  const SizedBox(width: WayFloTokens.space8),
                                  Expanded(
                                    child: Text(
                                      _personal
                                          ? 'Có thể bạn sẽ thích'
                                          : 'Địa điểm nổi bật',
                                      style: WayFloTypography.title3,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (items.isEmpty)
                        SliverToBoxAdapter(child: _status())
                      else
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: WfDashSpace.pageGutter,
                          ),
                          sliver: SliverGrid(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  mainAxisExtent: extent,
                                  crossAxisSpacing: WfDashSpace.cardGap,
                                  mainAxisSpacing: WayFloTokens.space16,
                                ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) => HomeRecommendationCard(
                                key: ValueKey('home-poi-${items[index].id}'),
                                poi: items[index],
                                imageHeight: imageHeight,
                                showReason: _personal,
                                onTap: () => _open(items[index]),
                              ),
                              childCount: items.length,
                            ),
                          ),
                        ),
                      if (items.isNotEmpty &&
                          (_controller.hasMore(_selected) ||
                              _controller.moreFailed))
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            WfDashSpace.pageGutter,
                            WayFloTokens.space20,
                            WfDashSpace.pageGutter,
                            0,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: TextButton.icon(
                                onPressed: _controller.moreLoading
                                    ? null
                                    : () => _controller.loadMore(),
                                icon: const Icon(
                                  Icons.arrow_forward_rounded,
                                  size: 20,
                                ),
                                iconAlignment: IconAlignment.end,
                                label: Text(
                                  _controller.moreLoading
                                      ? 'Đang tải thêm…'
                                      : _controller.moreFailed
                                      ? 'Thử tải thêm'
                                      : 'Khám phá thêm địa điểm',
                                ),
                              ),
                            ),
                          ),
                        ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height:
                              WayFloTokens.space32 +
                              MediaQuery.paddingOf(context).bottom,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );

  Widget _status() {
    if (_controller.status == RecommendationStatus.loading) {
      return const Padding(
        padding: EdgeInsets.all(WayFloTokens.space24),
        child: WayFloLoading(label: 'Đang tải gợi ý…'),
      );
    }
    final failed = _controller.status == RecommendationStatus.failed;
    return Padding(
      padding: const EdgeInsets.all(WayFloTokens.space24),
      child: Column(
        children: [
          Icon(
            failed ? Icons.wifi_off_rounded : Icons.explore_outlined,
            color: WfDashColors.textSecondary,
            size: 32,
          ),
          const SizedBox(height: WayFloTokens.space12),
          Text(
            failed
                ? 'Chưa tải được gợi ý. Vui lòng thử lại.'
                : _personal
                ? 'Chưa có gợi ý phù hợp lúc này.'
                : 'Chưa có địa điểm nổi bật lúc này.',
            style: WayFloTypography.body,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: WayFloTokens.space8),
          TextButton.icon(
            onPressed: _controller.load,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Tải lại gợi ý'),
          ),
        ],
      ),
    );
  }

  // Measure API copy once per layout to give every card the same height,
  // without forcing large text into a fixed-height phone-sized tile.
  double _cardHeight(
    BuildContext context,
    List<PoiRecommendation> items,
    double width,
    double imageHeight,
  ) {
    final contentWidth = width - WayFloTokens.space12 * 2;
    double measure(String text, TextStyle style, double available) {
      final painter = TextPainter(
        text: TextSpan(
          text: text,
          style: MediaQuery.boldTextOf(context)
              ? style.copyWith(fontWeight: FontWeight.bold)
              : style,
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        locale: Localizations.maybeLocaleOf(context),
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: available);
      final height = painter.height;
      painter.dispose();
      return height;
    }

    var textHeight = 0.0;
    for (final item in items) {
      final location = HomeRecommendationCard.location(item);
      final height =
          measure(item.name, HomeRecommendationCard.titleStyle, contentWidth) +
          (_personal
              ? WayFloTokens.space4 +
                    measure(
                      HomeRecommendationCard.reason(item),
                      HomeRecommendationCard.detailStyle,
                      contentWidth,
                    )
              : 0) +
          (location.isNotEmpty
              ? WayFloTokens.space8 +
                    math.max(
                      HomeRecommendationCard.locationIconSize,
                      measure(
                        location,
                        HomeRecommendationCard.detailStyle,
                        contentWidth -
                            HomeRecommendationCard.locationIconSize -
                            WayFloTokens.space4,
                      ),
                    )
              : 0);
      textHeight = math.max(textHeight, height);
    }
    return (imageHeight + WayFloTokens.space12 * 2 + textHeight + 2)
        .ceilToDouble();
  }
}
