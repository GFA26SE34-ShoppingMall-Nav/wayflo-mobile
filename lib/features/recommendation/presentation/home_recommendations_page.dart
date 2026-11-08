import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import '../data/recommendation_models.dart';
import '../data/recommendation_source.dart';
import 'recommendation_block.dart';

class HomeRecommendationsPage extends StatelessWidget {
  const HomeRecommendationsPage({super.key, this.source});
  final RecommendationSource? source;
  @override
  Widget build(BuildContext context) => VisitorFlowScaffold(
    appBar: AppBar(
      leading: Navigator.canPop(context) ? const AppBackButton() : null,
      title: const Text(
        'Gợi ý cho bạn',
        style: WayFloTypography.title1,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: RecommendationBlock(
        surface: RecommendationSurface.home,
        source: source,
        showStatus: true,
        editorial: true,
        layout: RecommendationLayout.list,
        kinds: const {
          RecommendationSectionKind.forYou,
          RecommendationSectionKind.popular,
          RecommendationSectionKind.recentVisits,
          RecommendationSectionKind.eventsLive,
        },
      ),
    ),
  );
}
