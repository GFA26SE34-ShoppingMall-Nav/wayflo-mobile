import 'package:dio/dio.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/data/search_source.dart';

/// One call to [FakeSearchSource.search], as the screen made it.
class SearchCall {
  const SearchCall(
    this.query,
    this.trigger,
    this.buildingId,
    this.types,
    this.page,
  );
  final String query;
  final SearchTrigger trigger;
  final String? buildingId;
  final List<SearchResultType>? types;
  final int page;
}

/// A search API in memory: [respond] answers each search, the calls and the
/// reported picks are recorded.
class FakeSearchSource implements SearchSource {
  FakeSearchSource({
    Future<SearchResult> Function(SearchCall call)? respond,
    List<RecentSearch>? recent,
    this.failHide = false,
  }) : respond = respond ?? ((call) async => SearchResult.empty(call.query)),
       recentItems = recent ?? [];

  Future<SearchResult> Function(SearchCall call) respond;
  final List<RecentSearch> recentItems;
  final bool failHide;
  final calls = <SearchCall>[];
  final picks = <(String, SearchResultType, String)>[];
  final hidden = <String>[];
  var cleared = false;

  @override
  Future<SearchResult> search(
    String query, {
    required SearchTrigger trigger,
    String? buildingId,
    List<SearchResultType>? types,
    int page = 0,
    int? size,
    CancelToken? cancelToken,
  }) {
    final call = SearchCall(query, trigger, buildingId, types, page);
    calls.add(call);
    return respond(call);
  }

  @override
  Future<void> select(String searchId, SearchResultType type, String id) async {
    picks.add((searchId, type, id));
  }

  @override
  Future<List<RecentSearch>> recent({int limit = 10}) async =>
      List.of(recentItems);

  @override
  Future<void> hideRecent(String queryNormalized) async {
    if (failHide) throw StateError('offline');
    hidden.add(queryNormalized);
  }

  @override
  Future<void> clearRecent() async {
    cleared = true;
  }
}

/// A search answer with the given sections.
SearchResult searchResult(
  String query, {
  String? searchId = 'search-1',
  List<SearchItem> buildings = const [],
  List<SearchItem> pois = const [],
  List<SearchItem> categories = const [],
  int? poiTotal,
}) => SearchResult(
  searchId: searchId,
  query: query,
  sections: [
    SearchSection(SearchResultType.building, buildings.length, buildings),
    SearchSection(SearchResultType.poi, poiTotal ?? pois.length, pois),
    SearchSection(SearchResultType.category, categories.length, categories),
  ],
);

SearchItem buildingItem(String id, String name, {String address = ''}) =>
    SearchItem(
      type: SearchResultType.building,
      id: id,
      name: name,
      subtitle: address,
    );

SearchItem poiItem(
  String id,
  String name, {
  String? buildingId,
  String? floorId,
  String? spaceId,
}) => SearchItem(
  type: SearchResultType.poi,
  id: id,
  name: name,
  buildingId: buildingId,
  floorId: floorId,
  spaceId: spaceId,
);

SearchItem categoryItem(String id, String name) =>
    SearchItem(type: SearchResultType.category, id: id, name: name);
