import 'package:wayflo_mobile/features/search/data/search_models.dart';

/// What a visitor saved, as `GET /api/v1/accounts/me/favorites` answers: the
/// places that can be shown now (the same items a search returns), and how many
/// saved ones cannot (a POI that was hidden, a building that is not open).
class FavoriteList {
  const FavoriteList({
    this.buildings = const [],
    this.pois = const [],
    this.unavailable = 0,
  });

  final List<SearchItem> buildings;
  final List<SearchItem> pois;
  final int unavailable;

  factory FavoriteList.fromJson(Map<String, dynamic> json) {
    List<SearchItem> items(String key, SearchResultType type) => [
      for (final raw in json[key] is List ? json[key] as List : const [])
        if (raw is Map)
          ?SearchItem.fromJson(type, Map<String, dynamic>.from(raw)),
    ];
    return FavoriteList(
      buildings: items('buildings', SearchResultType.building),
      pois: items('pois', SearchResultType.poi),
      unavailable: json['unavailable'] is num
          ? (json['unavailable'] as num).toInt()
          : 0,
    );
  }
}

/// Only the ids of what is saved: enough to tell which hearts are on.
class FavoriteIds {
  const FavoriteIds({this.buildingIds = const {}, this.poiIds = const {}});

  final Set<String> buildingIds;
  final Set<String> poiIds;

  factory FavoriteIds.fromJson(Map<String, dynamic> json) {
    Set<String> ids(String key) => {
      for (final value in json[key] is List ? json[key] as List : const [])
        if (value != null && value.toString().isNotEmpty) value.toString(),
    };
    return FavoriteIds(buildingIds: ids('buildingIds'), poiIds: ids('poiIds'));
  }
}
