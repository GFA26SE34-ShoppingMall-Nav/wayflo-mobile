import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';

enum RecommendationSurface {
  home('HOME'),
  searchEmpty('SEARCH_EMPTY'),
  building('BUILDING'),
  afterArrival('AFTER_ARRIVAL');

  const RecommendationSurface(this.wire);
  final String wire;

  static RecommendationSurface? fromWire(Object? value) {
    for (final surface in values) {
      if (surface.wire == value) return surface;
    }
    return null;
  }
}

enum RecommendationSectionKind {
  forYou('FOR_YOU'),
  popular('POPULAR'),
  eventsLive('EVENTS_LIVE'),
  recentVisits('RECENT_VISITS'),
  trendingQueries('TRENDING_QUERIES');

  const RecommendationSectionKind(this.wire);
  final String wire;

  bool get isLogged => this == forYou || this == popular;

  static RecommendationSectionKind? fromWire(Object? value) {
    for (final kind in values) {
      if (kind.wire == value) return kind;
    }
    return null;
  }
}

sealed class RecommendationItem {
  const RecommendationItem({
    required this.id,
    required this.name,
    this.subtitle = '',
    this.buildingId,
    this.description = '',
  });

  final String id, name, subtitle, description;
  final String? buildingId;

  static RecommendationItem? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final id = json['id']?.toString() ?? '';
    final name = json['name']?.toString() ?? '';
    if (id.isEmpty || name.trim().isEmpty) return null;
    return switch (json['type']) {
      'POI' => PoiRecommendation.fromJson(id, name, json),
      'EVENT' => EventRecommendation.fromJson(id, name, json),
      _ => null,
    };
  }
}

String? _text(Map<String, dynamic> json, String key) {
  final value = json[key]?.toString();
  return value == null || value.isEmpty ? null : value;
}

class PoiRecommendation extends RecommendationItem {
  const PoiRecommendation({
    required super.id,
    required super.name,
    super.subtitle,
    super.buildingId,
    super.description,
    this.floorId,
    this.spaceId,
    this.categoryId,
    this.buildingName,
    this.floorName,
    this.logoUrl,
    this.imageUrl,
    this.rating,
    this.openNow,
    this.reason,
    this.activePromotionCount = 0,
  });

  final String? floorId, spaceId, categoryId, buildingName, floorName, logoUrl;
  final String? imageUrl;
  final double? rating;
  final bool? openNow;
  final String? reason;
  final int activePromotionCount;

  factory PoiRecommendation.fromJson(
    String id,
    String name,
    Map<String, dynamic> json,
  ) => PoiRecommendation(
    id: id,
    name: name,
    subtitle: _text(json, 'subtitle') ?? '',
    buildingId: _text(json, 'buildingId'),
    description: _text(json, 'description') ?? '',
    floorId: _text(json, 'floorId'),
    spaceId: _text(json, 'spaceId'),
    categoryId: _text(json, 'categoryId'),
    buildingName: _text(json, 'buildingName'),
    floorName: _text(json, 'floorName'),
    logoUrl: _text(json, 'logoUrl'),
    imageUrl: _text(json, 'imageUrl'),
    rating: json['rating'] is num ? (json['rating'] as num).toDouble() : null,
    openNow: json['openNow'] is bool ? json['openNow'] as bool : null,
    reason: _text(json, 'reason'),
    activePromotionCount: json['activePromotionCount'] is num
        ? (json['activePromotionCount'] as num).toInt().clamp(0, 1000000)
        : 0,
  );

  VisitorPoi toVisitorPoi() => VisitorPoi(
    id: id,
    name: name,
    description: description,
    buildingId: buildingId,
    buildingName: buildingName,
    floorId: floorId,
    floorName: floorName,
    spaceId: spaceId,
    placed: spaceId != null,
  );
}

class EventRecommendation extends RecommendationItem {
  const EventRecommendation({
    required super.id,
    required super.name,
    super.subtitle,
    super.buildingId,
    super.description,
    this.imageUrl,
    this.poiId,
    this.startTime,
    this.endTime,
  });

  final String? imageUrl, poiId;
  final DateTime? startTime, endTime;

  factory EventRecommendation.fromJson(
    String id,
    String name,
    Map<String, dynamic> json,
  ) => EventRecommendation(
    id: id,
    name: name,
    subtitle: _text(json, 'subtitle') ?? '',
    buildingId: _text(json, 'buildingId'),
    description: _text(json, 'description') ?? '',
    imageUrl: _text(json, 'imageUrl'),
    poiId: _text(json, 'poiId'),
    startTime: DateTime.tryParse(json['startTime']?.toString() ?? ''),
    endTime: DateTime.tryParse(json['endTime']?.toString() ?? ''),
  );
}

class RecommendationSection {
  const RecommendationSection({
    required this.kind,
    required this.title,
    this.items = const [],
    this.queries = const [],
  });

  final RecommendationSectionKind kind;
  final String title;
  final List<RecommendationItem> items;
  final List<String> queries;

  bool get isEmpty => items.isEmpty && queries.isEmpty;

  static RecommendationSection? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final json = Map<String, dynamic>.from(raw);
    final kind = RecommendationSectionKind.fromWire(json['kind']);
    if (kind == null) return null;
    final items = json['items'] is List ? json['items'] as List : const [];
    final queries = json['queries'] is List
        ? json['queries'] as List
        : const [];
    final section = RecommendationSection(
      kind: kind,
      title: json['title']?.toString() ?? '',
      items: [for (final item in items) ?RecommendationItem.fromJson(item)],
      queries: [
        for (final query in queries)
          if (query != null && query.toString().trim().isNotEmpty)
            query.toString(),
      ],
    );
    return section.isEmpty ? null : section;
  }
}

class Recommendations {
  const Recommendations({
    this.recommendationId,
    this.personalized = false,
    this.sections = const [],
  });

  static const empty = Recommendations();

  final String? recommendationId;
  final bool personalized;
  final List<RecommendationSection> sections;

  bool get isEmpty => sections.isEmpty;

  RecommendationSection? section(RecommendationSectionKind kind) {
    for (final section in sections) {
      if (section.kind == kind) return section;
    }
    return null;
  }

  factory Recommendations.fromJson(Map<String, dynamic> json) {
    final sections = json['sections'] is List
        ? json['sections'] as List
        : const [];
    return Recommendations(
      recommendationId: _text(json, 'recommendationId'),
      personalized: json['personalized'] == true,
      sections: [
        for (final raw in sections) ?RecommendationSection.fromJson(raw),
      ],
    );
  }
}
