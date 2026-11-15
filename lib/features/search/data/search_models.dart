import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/building/data/models/poi_metadata.dart';

/// Why the app calls `GET /api/v1/search`; the server folds the keystrokes of
/// one search into one log row and closes it on Enter or a picked suggestion.
enum SearchTrigger {
  typing('TYPING'),
  submit('SUBMIT'),
  suggestion('SUGGESTION');

  const SearchTrigger(this.wire);
  final String wire;
}

/// The kinds of results, one section each. A kind this app does not know yet
/// (the server may add events) is skipped, not an error.
enum SearchResultType {
  building('BUILDING'),
  poi('POI'),
  category('CATEGORY'),

  /// A restroom, baby care room or info desk (a room), or a lift's / escalator's
  /// / stairs' stop on a floor. Only inside a building, only when asked for.
  amenity('AMENITY');

  const SearchResultType(this.wire);
  final String wire;

  static SearchResultType? fromWire(Object? value) {
    for (final type in values) {
      if (type.wire == value) return type;
    }
    return null;
  }
}

class SearchItem {
  const SearchItem({
    required this.type,
    required this.id,
    required this.name,
    this.subtitle = '',
    this.buildingId,
    this.floorId,
    this.spaceId,
    this.categoryId,
    this.buildingName,
    this.floorName,
    this.description = '',
    this.amenity,
    this.connectorStopId,
    this.note,
    this.routable = true,
    this.metadata = const PoiMetadata(),
  });

  final SearchResultType type;
  final PoiMetadata metadata;
  final String id, name, subtitle, description;
  final String? buildingId, floorId, spaceId, categoryId;
  final String? buildingName, floorName;

  /// An amenity's kind: RESTROOM, ACCESSIBLE_RESTROOM, BABY_CARE, INFO_DESK,
  /// ELEVATOR, ESCALATOR or STAIRS.
  final String? amenity;

  /// A lift's stop on this floor: where a route to it ends.
  final String? connectorStopId;

  /// The note people wrote for visitors ("Có bàn thay tã").
  final String? note;

  /// A lift: false when routes do not ride it between floors (an internal
  /// lift). It is still found and walked to.
  final bool routable;

  bool get isLift => connectorStopId != null;

  static SearchItem? fromJson(
    SearchResultType type,
    Map<String, dynamic> json,
  ) {
    final id = json['id']?.toString() ?? '';
    final name = json['name']?.toString() ?? '';
    if (id.isEmpty || name.trim().isEmpty) return null;
    String? text(String key) {
      final value = json[key]?.toString();
      return value == null || value.isEmpty ? null : value;
    }

    return SearchItem(
      type: type,
      id: id,
      name: name,
      subtitle: text('subtitle') ?? '',
      buildingId: text('buildingId'),
      floorId: text('floorId'),
      spaceId: text('spaceId'),
      categoryId: text('categoryId'),
      buildingName: text('buildingName'),
      floorName: text('floorName'),
      description: text('description') ?? '',
      amenity: text('amenity'),
      connectorStopId: text('connectorStopId'),
      note: text('note'),
      routable: json['routable'] != false,
      metadata: PoiMetadata.fromJson(json),
    );
  }

  /// A POI result as the POI pages take it.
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
    metadata: metadata,
  );
}

class SearchSection {
  const SearchSection(this.type, this.total, this.items);
  final SearchResultType type;
  final int total;
  final List<SearchItem> items;
}

class SearchResult {
  const SearchResult({
    required this.searchId,
    required this.query,
    required this.sections,
  });

  const SearchResult.empty(this.query) : searchId = null, sections = const [];

  /// The logged search, to report the result the visitor picks; null when the
  /// search was not logged (not a visitor, or the log failed).
  final String? searchId;
  final String query;
  final List<SearchSection> sections;

  SearchSection? section(SearchResultType type) {
    for (final section in sections) {
      if (section.type == type) return section;
    }
    return null;
  }

  List<SearchItem> items(SearchResultType type) =>
      section(type)?.items ?? const [];

  int get totalCount => sections.fold(0, (sum, s) => sum + s.total);

  factory SearchResult.fromJson(Map<String, dynamic> json) {
    final sections = <SearchSection>[];
    final rawSections = json['sections'];
    if (rawSections is List) {
      for (final raw in rawSections.whereType<Map>()) {
        final type = SearchResultType.fromWire(raw['type']);
        if (type == null) continue;
        final rawItems = raw['items'];
        final items = rawItems is List
            ? rawItems
                  .whereType<Map>()
                  .map((v) => SearchItem.fromJson(type, Map.from(v)))
                  .whereType<SearchItem>()
                  .toList()
            : <SearchItem>[];
        final total = raw['total'];
        sections.add(
          SearchSection(
            type,
            total is num ? total.toInt() : items.length,
            items,
          ),
        );
      }
    }
    final searchId = json['searchId']?.toString();
    return SearchResult(
      searchId: searchId == null || searchId.isEmpty ? null : searchId,
      query: json['query']?.toString() ?? '',
      sections: sections,
    );
  }
}

class RecentSearch {
  const RecentSearch(this.queryText, this.queryNormalized);
  final String queryText;

  /// The key to hide it with.
  final String queryNormalized;

  static RecentSearch? fromJson(Map<String, dynamic> json) {
    final text = json['queryText']?.toString() ?? '';
    final key = json['queryNormalized']?.toString() ?? '';
    if (text.trim().isEmpty || key.isEmpty) return null;
    return RecentSearch(text, key);
  }
}
