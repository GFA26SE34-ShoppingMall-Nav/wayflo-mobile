import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:flutter/material.dart';
import '../data/recommendation_models.dart';
import '../data/recommendation_source.dart';
import 'recommendation_block.dart';

class HomeRecommendationsPage extends StatelessWidget {
  const HomeRecommendationsPage({super.key, this.source});
  final RecommendationSource? source;
  @override
  Widget build(BuildContext context) => VisitorFlowScaffold(
    appBar: AppBar(title: const Text('Gợi ý cho bạn')),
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
