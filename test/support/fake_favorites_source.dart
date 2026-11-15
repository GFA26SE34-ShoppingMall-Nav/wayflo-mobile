import 'package:wayflo_mobile/features/favorites/data/favorites_models.dart';
import 'package:wayflo_mobile/features/favorites/data/favorites_source.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';

/// The visitor's favorites kept in memory, in the order they were saved.
class FakeFavoritesSource implements FavoritesSource {
  FakeFavoritesSource({
    List<SearchItem> buildings = const [],
    List<SearchItem> pois = const [],
    this.unavailable = 0,
  }) : buildings = [...buildings],
       pois = [...pois];

  final List<SearchItem> buildings;
  final List<SearchItem> pois;
  int unavailable;

  /// Set to make every call fail, as a lost connection does.
  Object? failure;

  void _check() {
    final error = failure;
    if (error != null) throw error;
  }

  @override
  Future<FavoriteList> list() async {
    _check();
    return FavoriteList(
      buildings: [...buildings.reversed],
      pois: [...pois.reversed],
      unavailable: unavailable,
    );
  }

  @override
  Future<FavoriteIds> ids() async {
    _check();
    return FavoriteIds(
      buildingIds: {for (final b in buildings) b.id},
      poiIds: {for (final p in pois) p.id},
    );
  }

  @override
  Future<void> setBuilding(String buildingId, bool saved) async {
    _check();
    buildings.removeWhere((b) => b.id == buildingId);
    if (saved) {
      buildings.add(
        SearchItem(
          type: SearchResultType.building,
          id: buildingId,
          name: buildingId,
        ),
      );
    }
  }

  @override
  Future<void> setPoi(String poiId, bool saved) async {
    _check();
    pois.removeWhere((p) => p.id == poiId);
    if (saved) {
      pois.add(
        SearchItem(type: SearchResultType.poi, id: poiId, name: poiId),
      );
    }
  }
}
