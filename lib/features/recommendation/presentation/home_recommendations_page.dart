import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import '../data/recommendation_models.dart';
import '../data/recommendation_source.dart';
import 'recommendation_block.dart';

class HomeRecommendationsPage extends StatelessWidget {
  const HomeRecommendationsPage({super.key, this.source});
  final RecommendationSource? source;
  @override
  Widget build(BuildContext context) => DashVisitorScaffold(
    modern: true,
    background: 'app-soft-blue-portrait.png',
    appBar: AppBar(title: const Text('Gợi ý cho bạn')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: RecommendationBlock(
        surface: RecommendationSurface.home,
        source: source,
        showStatus: true,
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
