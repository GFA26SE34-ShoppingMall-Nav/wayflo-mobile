import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/core/widgets/mockup_discovery_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'dart:async';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'package:wayflo_mobile/features/search/presentation/search_poi_result.dart';
import 'package:wayflo_mobile/features/search/presentation/search_promotion_results.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/discovery_read_interceptor.dart';
import 'package:wayflo_mobile/features/search/presentation/search_discovery_ui.dart';
import 'package:wayflo_mobile/features/search/presentation/recent_searches_list.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/personalization/data/models/poi_category_model.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_block.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/data/search_source.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/poi_search_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';

/// The home screen search. A keyword searches buildings, POIs and categories in
/// one call to `GET /api/v1/search`, which logs a visitor's searches itself; a
/// category chip lists the POIs of that category (`GET /api/v1/pois`).
class BuildingSearchPage extends StatefulWidget {
  const BuildingSearchPage({
    required this.initialBuildings,
    required this.isLoading,
    required this.hasLoadError,
    required this.distanceForBuilding,
    super.key,
    this.categoryLoader,
    this.poiLoader,
    this.searchSource,
    this.recommendationSource,
    this.eventSource,
    this.onOpenBuilding,
    this.hasMoreBuildings,
    this.nextBuildingPage = 1,
    this.promotionLoader,
    this.promotionSearchLoader,
  });
  final List<BuildingModel> initialBuildings;
  final bool isLoading, hasLoadError;
  final double? Function(BuildingModel building) distanceForBuilding;
  final Future<List<PoiCategoryModel>> Function()? categoryLoader;

  /// Lists the POIs of the chosen category chip.
  final PoiSearchLoader? poiLoader;
  final SearchSource? searchSource;
  final RecommendationSource? recommendationSource;
  final VisitorEventSource? eventSource;
  final bool? hasMoreBuildings;
  final int nextBuildingPage;
  final Future<List<StorePromotion>> Function(String buildingId)?
  promotionLoader;
  final Future<PromotionFeedPage> Function(int page)? promotionSearchLoader;

  /// Opens a child preview without disposing this search's query and results.
  final Future<void> Function(BuildingModel building, String query)?
  onOpenBuilding;
  @override
  State<BuildingSearchPage> createState() => _BuildingSearchPageState();
}

class _SearchGlassFilterChip extends StatelessWidget {
  const _SearchGlassFilterChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });
  final String label;
  final bool selected;
  final ValueChanged<bool> onSelected;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: LiquidGlassSurface(
      borderRadius: BorderRadius.circular(14),
      blurSigma: 18,
      shadow: false,
      child: Material(
        color: selected ? const Color(0xFF075FFF) : Colors.transparent,
        child: InkWell(
          onTap: () => onSelected(!selected),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border.all(
                color: selected ? Colors.transparent : const Color(0xFFC8D3E6),
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected) ...[
                  const Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    color: selected ? Colors.white : const Color(0xFF075FFF),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _SearchGlassCategoryChip extends StatelessWidget {
  const _SearchGlassCategoryChip({
    required this.label,
    required this.onTap,
    required this.onDelete,
  });
  final String label;
  final VoidCallback onTap, onDelete;

  @override
  Widget build(BuildContext context) => LiquidGlassSurface(
    borderRadius: BorderRadius.circular(22),
    blurSigma: 18,
    shadow: false,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Tooltip(
            message: 'Mở danh mục',
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(13, 11, 4, 11),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: onDelete,
          tooltip: 'Bỏ lọc',
          icon: const Icon(Icons.close_rounded, size: 19),
          constraints: const BoxConstraints(minWidth: 40, minHeight: 44),
        ),
      ],
    ),
  );
}

class _BuildingSearchPageState extends State<BuildingSearchPage> {
  final _promotionFeeds = <String, Future<List<StorePromotion>>>{};
  final _liveOffers = <String, List<StorePromotion>>{};
  final _poiPhotos = <String, Future<String?>>{};

  Future<List<StorePromotion>> _offersFor(VisitorPoi poi) {
    final id = poi.buildingId;
    if (id == null || id.isEmpty) return Future.value(const []);
    return _promotionFeeds.putIfAbsent(id, () async {
      try {
        final offers =
            await (widget.promotionLoader?.call(id) ??
                ApiPromotionSource(
                  AppDependencies.dioClient.dio,
                ).forBuilding(id));
        if (mounted) setState(() => _liveOffers[id] = offers);
        return offers;
      } catch (_) {
        return const [];
      }
    });
  }

  Future<String?> _photoFor(VisitorPoi poi) {
    if (poi.metadata.images.isNotEmpty) {
      return Future.value(poi.metadata.images.first);
    }
    final id = poi.buildingId;
    if (id == null || id.isEmpty) return Future.value(null);
    return _poiPhotos.putIfAbsent('$id/${poi.id}', () async {
      try {
        final detail = await ApiBuildingPoiSource.visitor(
          AppDependencies.dioClient.dio,
        ).detail(id, poi.id);
        return detail.id == poi.id ? detail.metadata.images.firstOrNull : null;
      } catch (_) {
        return null;
      }
    });
  }

  final _text = TextEditingController();
  Timer? _debounce;
  CancelToken? _cancel;
  int _generation = 0, _page = 0;
  late final SearchSource _source =
      widget.searchSource ?? AppDependencies.searchSource;

  /// Every building, to open the one picked with its position and distance.
  late List<BuildingModel> _buildings;
  List<PoiCategoryModel> _categories = [];
  PoiCategoryModel? _category;
  bool _categoriesFailed = false;
  List<RecentSearch> _recent = [];
  int? _quickDestination;

  /// The keyword search shown, with the id that reports what is picked from it.
  SearchResult? _result;
  final _resultsScroll = ScrollController();
  int _recommendationRefresh = 0;
  List<VisitorPoi> _pois = [];
  int _poiTotal = 0;
  bool _categoryHasMore = false;
  bool _loading = false;
  String? _error;
  List<VisitorEvent> _events = [];
  bool _eventsFailed = false;
  bool _eventsLoading = false;
  bool _openingBuilding = false;
  int _eventOffset = 0, _eventBuildingPage = 0;
  bool _eventBuildingsMore = false, _eventsStarted = false;
  final _loadedEventBuildings = <String>{};
  bool get _hasMoreEvents => _filterBuildingId == null
      ? (_eventOffset < _buildings.length || _eventBuildingsMore)
      : !_loadedEventBuildings.contains(_filterBuildingId);
  int _buildingSearchPage = 0;
  bool _loadingMoreBuildings = false;
  String? _buildingPageError;
  int _kind = 0; // all, buildings, POIs, events
  String? _filterBuildingId;
  bool? _eventOngoing;
  int get _filterCount =>
      (_category == null ? 0 : 1) +
      (_filterBuildingId == null ? 0 : 1) +
      (_eventOngoing == null ? 0 : 1);

  void _selectKind(int kind) {
    FocusScope.of(context).unfocus();
    if (_resultsScroll.hasClients) _resultsScroll.jumpTo(0);
    final clearCategory = _category != null && kind != 2;
    setState(() {
      _kind = kind;
      if (kind == 1 || kind == 2) _eventOngoing = null;
      if (clearCategory) _category = null;
    });
    if (clearCategory) _changed();
    if (kind == 3 && _hasMoreEvents) unawaited(_loadEvents());
  }

  Future<void> _openBuilding(BuildingModel building) async {
    if (_openingBuilding) return;
    FocusScope.of(context).unfocus();
    _report(SearchResultType.building, building.id);
    final open = widget.onOpenBuilding;
    if (open == null) {
      Navigator.of(context).pop(building);
      return;
    }
    _openingBuilding = true;
    try {
      await open(building, _text.text.trim());
    } finally {
      _openingBuilding = false;
    }
  }

  bool get _inCategory => _category != null;
  bool get _promotionQuery =>
      !_inCategory &&
      const [
        'uu dai',
        'voucher',
        'khuyen mai',
        'giam gia',
      ].contains(_normalize(_text.text));
  bool get _canSearch =>
      !_promotionQuery && (_inCategory || _text.text.trim().length >= 2);
  bool get _showRecent => _text.text.trim().isEmpty && !_inCategory;
  bool get _hasMore =>
      _inCategory ? _categoryHasMore : _pois.length < _poiTotal;

  @override
  void initState() {
    super.initState();
    _buildings = List.of(widget.initialBuildings);
    _eventBuildingsMore = widget.hasMoreBuildings ?? _buildings.length >= 20;
    _eventBuildingPage = widget.nextBuildingPage - 1;
    unawaited(_loadCategories());
    unawaited(_loadRecent());
    unawaited(_loadEvents());
    _resultsScroll.addListener(_loadNearEnd);
  }

  @override
  void dispose() {
    _generation++;
    _debounce?.cancel();
    _cancel?.cancel();
    _text.dispose();
    _resultsScroll.dispose();
    super.dispose();
  }

  Future<void> _loadBuildings() async {
    try {
      final result = await AppDependencies.buildingRemoteDataSource
          .getBuildingsPage();
      if (mounted) {
        setState(() {
          _buildings = result.items;
          _eventBuildingsMore = result.hasMore;
        });
      }
    } catch (_) {
      rethrow;
    }
  }

  Future<void> _loadEvents() async {
    if (_eventsLoading) return;
    setState(() {
      _eventsLoading = true;
      _eventsStarted = true;
    });
    try {
      if (_buildings.isEmpty) await _loadBuildings();
      if (!mounted) return;
      if (_filterBuildingId == null &&
          _eventOffset >= _buildings.length &&
          _eventBuildingsMore) {
        final page = await AppDependencies.buildingRemoteDataSource
            .getBuildingsPage(page: _eventBuildingPage + 1);
        if (!mounted) return;
        _eventBuildingPage++;
        _eventBuildingsMore = page.hasMore;
        _buildings = {
          for (final b in [..._buildings, ...page.items]) b.id: b,
        }.values.toList();
      }
      final scoped = _filterBuildingId;
      final buildings = scoped == null
          ? _buildings.skip(_eventOffset).take(3).toList()
          : _buildings.where((b) => b.id == scoped).toList();
      final feed = await loadVisitorEventFeed(
        widget.eventSource ??
            ApiVisitorEventSource(AppDependencies.dioClient.dio),
        buildings,
      );
      if (mounted) {
        setState(() {
          _events = {
            for (final e in [..._events, ...feed.events])
              '${e.buildingId}:${e.id}': e,
          }.values.toList();
          _eventsFailed = feed.failedBuildings.isNotEmpty;
          _loadedEventBuildings.addAll(
            buildings
                .where(
                  (b) =>
                      !feed.failedBuildings.any((failed) => failed.id == b.id),
                )
                .map((b) => b.id),
          );
          if (!_eventsFailed && scoped == null) {
            _eventOffset += buildings.length;
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _eventsFailed = true);
    } finally {
      if (mounted) setState(() => _eventsLoading = false);
    }
  }

  Future<void> _loadCategories() async {
    try {
      final items =
          await (widget.categoryLoader ??
              AppDependencies
                  .personalizationRemoteDataSource
                  .getPoiCategories)();
      if (mounted) {
        setState(() {
          _categories = items;
          _categoriesFailed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _categoriesFailed = true);
    }
  }

  Future<void> _loadRecent() async {
    try {
      final items = await _source.recent();
      if (mounted) setState(() => _recent = items);
    } catch (_) {
      // Search remains usable when history cannot be loaded.
    }
  }

  Future<void> _refresh() async {
    _promotionFeeds.clear();
    _liveOffers.clear();
    // The event feed is independent: a slow building must not block keyword
    // search, recommendations, or the pull-to-refresh completion.
    if (widget.searchSource == null) {
      for (final cache
          in AppDependencies.dioClient.dio.interceptors
              .whereType<DiscoveryReadInterceptor>()) {
        cache.invalidate();
      }
    }
    if (_canSearch && !_inCategory && !_eventsLoading) {
      _events = [];
      _eventOffset = 0;
      _eventsStarted = false;
    }
    await Future.wait([_loadCategories(), _loadRecent()]);
    if (!mounted) return;
    if (_canSearch) {
      await _search();
    } else {
      setState(() => _recommendationRefresh++);
    }
  }

  void _changed() {
    if (_resultsScroll.hasClients) _resultsScroll.jumpTo(0);
    _generation++;
    _debounce?.cancel();
    _cancel?.cancel();
    setState(() {
      _result = null;
      _pois = [];
      _poiTotal = 0;
      _categoryHasMore = false;
      _error = null;
      _page = 0;
      _buildingSearchPage = 0;
      _buildingPageError = null;
      _loading = _canSearch;
    });
    if (_canSearch) {
      _debounce = Timer(const Duration(milliseconds: 350), _search);
    } else if (_showRecent) {
      unawaited(_loadRecent());
    }
  }

  Future<void> _search({
    bool next = false,
    SearchTrigger trigger = SearchTrigger.typing,
  }) async {
    _debounce?.cancel();
    if (!_canSearch) return;
    if (next && _loading) return;
    if (!next && _resultsScroll.hasClients) _resultsScroll.jumpTo(0);
    final generation = ++_generation;
    _cancel?.cancel();
    final cancel = _cancel = CancelToken();
    final query = _text.text.trim();
    final page = next ? _page + 1 : 0;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_inCategory) {
        final VisitorPoiPage result;
        if (_filterBuildingId != null && widget.poiLoader == null) {
          final pageResult =
              await ApiBuildingPoiSource.visitor(
                AppDependencies.dioClient.dio,
              ).list(
                _filterBuildingId!,
                page: page,
                keyword: query,
                categoryId: _category!.categoryId,
              );
          result = VisitorPoiPage([
            for (final p in pageResult.items)
              VisitorPoi(
                id: p.id,
                name: p.name,
                buildingId: _filterBuildingId,
                buildingName: _buildings
                    .where((b) => b.id == _filterBuildingId)
                    .firstOrNull
                    ?.name,
                floorId: p.floorId,
                spaceId: p.spaceId,
                placed: p.placed,
                metadata: p.metadata,
                description: p.description,
              ),
          ], pageResult.hasMore);
        } else {
          result = widget.poiLoader != null
              ? await widget.poiLoader!(query, page)
              : await VisitorPoiSource(
                  AppDependencies.dioClient.dio,
                ).search(query, page, categoryId: _category!.categoryId);
        }
        if (!mounted || generation != _generation) return;
        setState(() {
          _pois = _distinct([if (next) ..._pois, ...result.items]);
          _categoryHasMore = result.hasMore && result.items.isNotEmpty;
          _page = page;
          _loading = false;
        });
        for (final poi in _pois) {
          unawaited(_offersFor(poi));
        }
        return;
      }
      // "see more" asks for the next page of POIs only; the server keeps the
      // search logged by the first page
      final result = await _source.search(
        query,
        trigger: next ? SearchTrigger.typing : trigger,
        types: next ? const [SearchResultType.poi] : null,
        page: page,
        size: 20,
        buildingId: _filterBuildingId,
        cancelToken: cancel,
      );
      if (!mounted || generation != _generation) return;
      final pois = result
          .items(SearchResultType.poi)
          .map((i) => i.toVisitorPoi());
      setState(() {
        if (next) {
          _pois = _distinct([..._pois, ...pois]);
          if (result.items(SearchResultType.poi).isEmpty) {
            _poiTotal = _pois.length;
          }
        } else {
          _result = result;
          _buildingSearchPage = 0;
          _pois = pois.toList();
          _poiTotal = result.section(SearchResultType.poi)?.total ?? 0;
        }
        _page = page;
        _loading = false;
      });
      for (final poi in _pois) {
        unawaited(_offersFor(poi));
      }
      if (!_eventsStarted && !next) unawaited(_loadEvents());
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _loading = false;
        _error = error is AppException
            ? error.message
            : 'Không thể tìm kiếm. Vui lòng thử lại.';
      });
    }
  }

  static List<VisitorPoi> _distinct(List<VisitorPoi> items) =>
      {for (final poi in items) poi.id: poi}.values.toList();

  void _loadNearEnd() {
    if (!_resultsScroll.hasClients ||
        _resultsScroll.position.extentAfter > 300 ||
        _loading ||
        _error != null) {
      return;
    }
    if (_kind == 2 && _hasMore) unawaited(_search(next: true));
    if (_kind == 1 &&
        !_loadingMoreBuildings &&
        (_result?.items(SearchResultType.building).length ?? 0) <
            (_result?.section(SearchResultType.building)?.total ?? 0)) {
      unawaited(_moreBuildings());
    }
    if (_kind == 3 && !_eventsLoading && !_eventsFailed && _hasMoreEvents) {
      unawaited(_loadEvents());
    }
  }

  Future<void> _moreBuildings() async {
    if (_loadingMoreBuildings || _result == null) return;
    final generation = _generation;
    setState(() {
      _loadingMoreBuildings = true;
      _buildingPageError = null;
    });
    try {
      final next = await _source.search(
        _text.text.trim(),
        trigger: SearchTrigger.typing,
        types: const [SearchResultType.building],
        page: _buildingSearchPage + 1,
        size: 20,
        buildingId: _filterBuildingId,
        cancelToken: _cancel,
      );
      if (!mounted || generation != _generation) return;
      final old = _result!;
      final items = {
        for (final b in [
          ...old.items(SearchResultType.building),
          ...next.items(SearchResultType.building),
        ])
          b.id: b,
      }.values.toList();
      setState(() {
        _buildingSearchPage++;
        _result = SearchResult(
          searchId: old.searchId,
          query: old.query,
          sections: [
            for (final s in old.sections)
              s.type == SearchResultType.building
                  ? SearchSection(
                      s.type,
                      next.items(SearchResultType.building).isEmpty
                          ? items.length
                          : s.total,
                      items,
                    )
                  : s,
          ],
        );
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _buildingPageError = 'Chưa tải thêm được tòa nhà.');
      }
    } finally {
      if (mounted) setState(() => _loadingMoreBuildings = false);
    }
  }

  /// Tells the server what the visitor picked from the search shown.
  void _report(SearchResultType type, String id) {
    final searchId = _result?.searchId;
    if (searchId != null) unawaited(_source.select(searchId, type, id));
  }

  void _searchQuery(String query) {
    _text.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    _changed();
    unawaited(_search(trigger: SearchTrigger.suggestion));
  }

  void _searchRecent(RecentSearch recent) => _searchQuery(recent.queryText);

  Future<void> _removeRecent(RecentSearch recent) async {
    final before = _recent;
    setState(
      () => _recent = [
        for (final item in before)
          if (item.queryNormalized != recent.queryNormalized) item,
      ],
    );
    try {
      await _source.hideRecent(recent.queryNormalized);
    } catch (_) {
      if (mounted) setState(() => _recent = before);
    }
  }

  Future<void> _clearRecent() async {
    final before = _recent;
    setState(() => _recent = []);
    try {
      await _source.clearRecent();
    } catch (_) {
      if (mounted) setState(() => _recent = before);
    }
  }

  void _openCategory(SearchItem item) {
    final category =
        _categories.where((c) => c.categoryId == item.id).firstOrNull ??
        PoiCategoryModel(categoryId: item.id, name: item.name);
    _text.clear();
    setState(() {
      if (!_categories.contains(category)) {
        _categories = [..._categories, category];
      }
      _category = category;
      _kind = 2;
    });
    _changed();
  }

  void _selectCategory(PoiCategoryModel? category) {
    FocusScope.of(context).unfocus();
    setState(() {
      _category = category;
      _kind = category == null ? 0 : 2;
    });
    _changed();
  }

  Future<void> _openAllCategories() async {
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<SearchCategorySelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFF0F8FF),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => MockupDiscoveryTheme(
        child: Material(
          type: MaterialType.transparency,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .72,
            ),
            child: SearchCategorySheet(
              categories: _categories,
              selectedId: _category?.categoryId,
              loader:
                  widget.categoryLoader ??
                  AppDependencies
                      .personalizationRemoteDataSource
                      .getPoiCategories,
              onLoaded: (items) {
                if (mounted) {
                  setState(() {
                    _categories = items;
                    _categoriesFailed = false;
                  });
                }
              },
            ),
          ),
        ),
      ),
    );
    if (!mounted || result == null) return;
    _selectCategory(result.category);
  }

  void _clearFilters() {
    setState(() {
      _filterBuildingId = null;
      _category = null;
      _eventOngoing = null;
    });
    _changed();
  }

  List<PoiCategoryModel> get _shortcutCategories {
    final items = <PoiCategoryModel>[];
    for (final names in [
      const ['an uong', 'am thuc'],
      const ['ca phe', 'coffee'],
      const ['thoi trang'],
    ]) {
      final item = _categories
          .where((c) => names.any((name) => _normalize(c.name).contains(name)))
          .firstOrNull;
      if (item != null && !items.any((c) => c.categoryId == item.categoryId)) {
        items.add(item);
      }
    }
    for (final item in _categories) {
      if (items.length == 3) break;
      if (!items.any((c) => c.categoryId == item.categoryId)) items.add(item);
    }
    return items;
  }

  /// The building of a result, with the position known from the full list.
  BuildingModel _buildingOf(SearchItem item) =>
      _buildings.where((b) => b.id == item.id).firstOrNull ??
      BuildingModel(
        id: item.id,
        name: item.name,
        address: item.subtitle,
        latitude: null,
        longitude: null,
      );

  String _normalize(String value) {
    var result = value.trim().toLowerCase();
    const replacements = {
      'a': 'áàảãạăắằẳẵặâấầẩẫậ',
      'e': 'éèẻẽẹêếềểễệ',
      'i': 'íìỉĩị',
      'o': 'óòỏõọôốồổỗộơớờởỡợ',
      'u': 'úùủũụưứừửữự',
      'y': 'ýỳỷỹỵ',
      'd': 'đ',
    };
    for (final entry in replacements.entries) {
      result = result.replaceAll(RegExp('[${entry.value}]'), entry.key);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final buildings = _inCategory || (_kind != 0 && _kind != 1)
        ? <BuildingModel>[]
        : (_result?.items(SearchResultType.building) ?? const [])
              .map(_buildingOf)
              .where(
                (b) => _filterBuildingId == null || b.id == _filterBuildingId,
              )
              .toList();
    final categories = _inCategory || _kind != 0
        ? <SearchItem>[]
        : _result?.items(SearchResultType.category) ?? const <SearchItem>[];
    final query = _normalize(_text.text);
    // Events are filtered from the published feed, never sent as an unsupported
    // EVENT type to unified search.
    final events =
        _promotionQuery ||
            query.length < 2 ||
            _inCategory ||
            (_kind != 0 && _kind != 3)
        ? <VisitorEvent>[]
        : _events
              .where(
                (event) => _normalize(
                  '${event.title} ${event.building} ${event.location}',
                ).contains(query),
              )
              .where(
                (e) =>
                    (_filterBuildingId == null ||
                        e.buildingId == _filterBuildingId) &&
                    (_eventOngoing == null || e.isOngoing == _eventOngoing),
              )
              .toList();
    final pois = (_kind == 0 || _kind == 2)
        ? _pois
              .where(
                (p) =>
                    _filterBuildingId == null ||
                    p.buildingId == _filterBuildingId,
              )
              .toList()
        : <VisitorPoi>[];
    // Stable partition: preserve BE relevance within each priority group.
    bool hasOffer(VisitorPoi p) =>
        _liveOffers[p.buildingId]?.any(
          (offer) =>
              offer.poiId == p.id &&
              offer.phase == 'ONGOING' &&
              (offer.endTime == null || offer.endTime!.isAfter(DateTime.now())),
        ) ==
        true;
    final rankedPois = [
      for (final p in pois)
        if (hasOffer(p)) p,
      for (final p in pois)
        if (!hasOffer(p)) p,
    ];
    return MockupDiscoveryTheme(
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: MapFlowAppBar(
          title: 'Tìm kiếm',
          backgroundColor: Colors.white,
          height: MapFlowAppBar.heightFor(context),
          onBack: () => Navigator.of(context).maybePop(),
        ),
        body: SearchDiscoveryBackground(
          child: SafeArea(
            top: false,
            child: Column(
              children: [
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: DiscoverySearchField(
                    controller: _text,
                    hint: 'Bạn muốn đi đâu?',
                    minimal: _showRecent,
                    onChanged: (_) => _changed(),
                    onSubmitted: (_) => _search(trigger: SearchTrigger.submit),
                    onClear: _text.text.isEmpty
                        ? null
                        : () {
                            _text.clear();
                            _changed();
                          },
                    onFilter: _openAllCategories,
                  ),
                ),
                if (!_showRecent)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 10, 20, 2),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Tìm tòa nhà, cửa hàng, tiện ích và ưu đãi',
                        style: MapText.caption(
                          color: WfDashColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                if (_loading) const LinearProgressIndicator(minHeight: 2),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      key: const ValueKey('place-search-scroll'),
                      physics: const AlwaysScrollableScrollPhysics(),
                      controller: _resultsScroll,
                      cacheExtent: 600,
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: EdgeInsets.fromLTRB(
                        16,
                        _showRecent ? 24 : 8,
                        16,
                        28,
                      ),
                      children: [
                        if (!_showRecent) _resultsToolbar(),
                        if (!_showRecent && !_promotionQuery) ...[
                          const SizedBox(height: 8),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (final (index, label) in [
                                  'Tất cả',
                                  'Tòa nhà',
                                  'Cửa hàng',
                                  'Sự kiện',
                                ].indexed)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: _SearchGlassFilterChip(
                                      label: label,
                                      selected: _kind == index,
                                      onSelected: (_) => _selectKind(index),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        if (_category != null || _filterCount > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 14),
                            child: Row(
                              children: [
                                if (_category != null)
                                  Flexible(
                                    child: _SearchGlassCategoryChip(
                                      label: _category!.name,
                                      onTap: _openAllCategories,
                                      onDelete: () => _selectCategory(null),
                                    ),
                                  ),
                                const Spacer(),
                                if (_filterCount > 0)
                                  TextButton(
                                    onPressed: _clearFilters,
                                    child: const Text('Xóa lọc'),
                                  ),
                              ],
                            ),
                          ),
                        SizedBox(height: _showRecent ? 24 : 12),
                        if (_promotionQuery)
                          SearchPromotionResults(
                            key: ValueKey(
                              'offers-$_filterBuildingId-$_recommendationRefresh',
                            ),
                            buildingId: _filterBuildingId,
                            loader: widget.promotionSearchLoader,
                          ),
                        if (_showRecent) ...[
                          if (_recent.isNotEmpty) ...[
                            RecentSearchesList(
                              items: _recent,
                              onPick: _searchRecent,
                              onRemove: _removeRecent,
                              onClear: _clearRecent,
                              compact: true,
                            ),
                            const SizedBox(height: 22),
                            const Divider(height: 1),
                            const SizedBox(height: 22),
                          ],
                          _quickDestinations(),
                          if (_quickDestination != null) ...[
                            const SizedBox(height: 16),
                            _quickDestinationPanel(),
                          ],
                          const SizedBox(height: 22),
                          const Divider(height: 1),
                          const SizedBox(height: 22),
                          _categoryShortcuts(),
                          const SizedBox(height: 22),
                          const Divider(height: 1),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Dành cho bạn',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const PoiSearchPage(),
                                  ),
                                ),
                                child: const Text('Xem tất cả'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (_showRecent)
                          RecommendationBlock(
                            key: ValueKey(_recommendationRefresh),
                            surface: RecommendationSurface.home,
                            source: widget.recommendationSource,
                            layout: RecommendationLayout.photoStrip,
                            kinds: const {
                              RecommendationSectionKind.forYou,
                              RecommendationSectionKind.popular,
                              RecommendationSectionKind.recentVisits,
                            },
                            maxSections: 1,
                            showStatus: true,
                            showSectionTitles: false,
                            padding: EdgeInsets.zero,
                            onQuery: _searchQuery,
                          ),
                        if (buildings.isNotEmpty) ...[
                          _section(
                            'Tòa nhà',
                            _result
                                    ?.section(SearchResultType.building)
                                    ?.total ??
                                buildings.length,
                          ),
                          for (final building
                              in (_kind == 0 ? buildings.take(2) : buildings))
                            _buildingTile(building),
                          if (_kind == 0 &&
                              (buildings.length > 2 ||
                                  (_result
                                              ?.section(
                                                SearchResultType.building,
                                              )
                                              ?.total ??
                                          0) >
                                      2))
                            TextButton(
                              onPressed: () => _selectKind(1),
                              child: const Text('Xem tất cả tòa nhà'),
                            ),
                          if (_buildingPageError != null)
                            Text(_buildingPageError!),
                          if (_kind == 1 &&
                              buildings.length <
                                  (_result
                                          ?.section(SearchResultType.building)
                                          ?.total ??
                                      0))
                            TextButton(
                              onPressed: _loadingMoreBuildings
                                  ? null
                                  : _moreBuildings,
                              child: Text(
                                _loadingMoreBuildings
                                    ? 'Đang tải…'
                                    : 'Xem thêm tòa nhà',
                              ),
                            ),
                          const SizedBox(height: 16),
                        ],
                        if (categories.isNotEmpty) ...[
                          _section('Danh mục', categories.length),
                          for (final category in categories.take(2))
                            VisitorPlaceTile(
                              title: category.name,
                              subtitle: 'Xem các địa điểm trong danh mục',
                              icon: Icons.category_outlined,
                              onTap: () => _openCategory(category),
                            ),
                          const SizedBox(height: 16),
                        ],
                        if (pois.isNotEmpty) ...[
                          _section(
                            'Cửa hàng & tiện ích',
                            _inCategory ? _pois.length : _poiTotal,
                          ),
                          for (final poi
                              in (_kind == 0 ? rankedPois.take(2) : rankedPois))
                            SearchPoiResult(
                              key: ValueKey(
                                'search-poi-${poi.buildingId}-${poi.id}',
                              ),
                              poi: poi,
                              promotions: _offersFor(poi),
                              photo: _photoFor(poi),
                              onTap: () {
                                FocusScope.of(context).unfocus();
                                _report(SearchResultType.poi, poi.id);
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        VisitorPoiDetailPage(poi: poi),
                                  ),
                                );
                              },
                            ),
                          if (_kind == 0 && (pois.length > 2 || _poiTotal > 2))
                            TextButton(
                              onPressed: () => _selectKind(2),
                              child: const Text('Xem tất cả cửa hàng'),
                            ),
                        ],
                        if (events.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _section('Sự kiện', events.length),
                          for (final event
                              in (_kind == 0 ? events.take(2) : events))
                            VisitorPlaceTile(
                              title: event.title,
                              subtitle: '${event.building} · ${event.schedule}',
                              icon: Icons.event_outlined,
                              imageUrl: event.bannerUrl,
                              onTap: () {
                                FocusScope.of(context).unfocus();
                                showVisitorEventDetails(context, event);
                              },
                            ),
                          if (_kind == 0 && events.length > 2)
                            TextButton(
                              onPressed: () => _selectKind(3),
                              child: const Text('Xem tất cả sự kiện'),
                            ),
                        ],
                        if (_kind == 3 &&
                            _canSearch &&
                            !_inCategory &&
                            !_eventsLoading &&
                            !_eventsStarted)
                          TextButton(
                            onPressed: _loadEvents,
                            child: const Text('Tải sự kiện liên quan'),
                          ),
                        if (_kind == 3 &&
                            _canSearch &&
                            !_inCategory &&
                            !_eventsFailed &&
                            _hasMoreEvents)
                          TextButton(
                            onPressed: _eventsLoading ? null : _loadEvents,
                            child: Text(
                              _eventsLoading
                                  ? 'Đang tải sự kiện…'
                                  : 'Tải thêm sự kiện theo tòa nhà',
                            ),
                          ),
                        if (_kind == 3 &&
                            _eventsFailed &&
                            !_showRecent &&
                            !_promotionQuery) ...[
                          const Text(
                            'Chưa tải đủ sự kiện từ tòa nhà. Kết quả địa điểm vẫn được tìm riêng.',
                          ),
                          TextButton(
                            onPressed: _loadEvents,
                            child: const Text('Tải lại sự kiện'),
                          ),
                        ],
                        if (_error != null)
                          VisitorStateCard(
                            icon: Icons.wifi_off_rounded,
                            title: 'Chưa tải được kết quả tìm kiếm',
                            message: _error!,
                            action: 'Thử lại',
                            onAction: () => _search(next: _pois.isNotEmpty),
                          ),
                        if (_kind == 2 &&
                            _hasMore &&
                            !_loading &&
                            _error == null)
                          FilledButton.icon(
                            onPressed: () => _search(next: true),
                            icon: const Icon(Icons.arrow_forward_rounded),
                            iconAlignment: IconAlignment.end,
                            label: const Text('Xem thêm địa điểm'),
                          ),
                        if (!_loading &&
                            _canSearch &&
                            buildings.isEmpty &&
                            categories.isEmpty &&
                            events.isEmpty &&
                            pois.isEmpty &&
                            _error == null)
                          const VisitorStateCard(
                            icon: Icons.search_off_rounded,
                            title: 'Chưa tìm thấy địa điểm',
                            message: 'Thử từ khóa khác hoặc đổi danh mục.',
                          ),
                        if (_text.text.trim().length == 1 && !_inCategory)
                          const Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: Text(
                              'Nhập thêm ký tự để tìm cửa hàng và tiện ích.',
                              style: MapText.caption(
                                color: WfDashColors.textSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _quickDestinations() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Tìm theo', style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 12),
      Row(
        children: [
          _quickDestinationButton(0, 'Tòa nhà', Icons.apartment_rounded),
          const SizedBox(width: 8),
          _quickDestinationButton(1, 'Ưu đãi', Icons.local_offer_outlined),
          const SizedBox(width: 8),
          _quickDestinationButton(2, 'Sự kiện', Icons.event_outlined),
        ],
      ),
    ],
  );

  Widget _quickDestinationButton(int index, String label, IconData icon) {
    final selected = _quickDestination == index;
    final color = Theme.of(context).colorScheme.primary;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: LiquidGlassSurface(
          borderRadius: BorderRadius.circular(25),
          blurSigma: 16,
          shadow: false,
          tint: selected ? const Color(0xFFDCEEFF) : null,
          child: Material(
            color: selected ? color.withValues(alpha: .07) : Colors.transparent,
            borderRadius: BorderRadius.circular(25),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                FocusScope.of(context).unfocus();
                setState(() => _quickDestination = selected ? null : index);
              },
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 18, color: color),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: selected
                                    ? color
                                    : Theme.of(context).colorScheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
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
    );
  }

  Widget _quickDestinationPanel() {
    switch (_quickDestination) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Tòa nhà', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            if (_buildings.isEmpty)
              const Text('Chưa có tòa nhà để khám phá.')
            else
              for (final building in _buildings.take(6))
                _buildingTile(building),
          ],
        );
      case 1:
        return SearchPromotionResults(
          key: ValueKey('search-quick-offers-$_recommendationRefresh'),
          loader: widget.promotionSearchLoader,
          compactPreview: true,
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sự kiện sắp tới',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            if (_eventsLoading && _events.isEmpty)
              const Center(child: CircularProgressIndicator())
            else if (_events.isNotEmpty)
              for (final event in _events.take(6))
                VisitorPlaceTile(
                  title: event.title,
                  subtitle:
                      '${event.isOngoing ? 'Đang diễn ra' : event.schedule} · ${event.building}',
                  icon: Icons.event_outlined,
                  imageUrl: event.bannerUrl,
                  onTap: () => showVisitorEventDetails(context, event),
                )
            else if (_eventsFailed)
              TextButton.icon(
                onPressed: _loadEvents,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Chưa tải được sự kiện. Thử lại'),
              )
            else
              const Text('Chưa có sự kiện đang diễn ra hoặc sắp tới.'),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _categoryShortcuts() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Khám phá nhanh', style: MapLabelStyle.sectionLabel()),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / 4;
          return Wrap(
            spacing: 0,
            runSpacing: 8,
            children: [
              for (final category in _shortcutCategories)
                SizedBox(
                  width: itemWidth,
                  child: SearchCategoryShortcut(
                    label: category.name,
                    icon: searchCategoryIcon(category.name),
                    selected: _category?.categoryId == category.categoryId,
                    onTap: () => _selectCategory(category),
                  ),
                ),
              SizedBox(
                width: itemWidth,
                child: Tooltip(
                  message: 'Mở danh mục',
                  child: SearchCategoryShortcut(
                    label: 'Tất cả',
                    icon: Icons.grid_view_rounded,
                    selected:
                        _category != null &&
                        !_shortcutCategories.any(
                          (c) => c.categoryId == _category!.categoryId,
                        ),
                    onTap: _openAllCategories,
                  ),
                ),
              ),
            ],
          );
        },
      ),
      if (_categoriesFailed)
        TextButton.icon(
          onPressed: _loadCategories,
          icon: const Icon(Icons.refresh, size: 16),
          label: const Text('Tải lại danh mục'),
        ),
    ],
  );

  Widget _resultsToolbar() => Row(
    children: [
      const Expanded(
        child: Text('Kết quả tìm kiếm', style: MapLabelStyle.resultCaption()),
      ),
    ],
  );

  Widget _section(String title, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: const MapLabelStyle.resultSection()),
        ),
        Text(
          '$count',
          style: const MapText.caption(color: WfDashColors.textSecondary),
        ),
      ],
    ),
  );

  Widget _buildingTile(BuildingModel building) {
    final distance = building.hasCoordinates
        ? widget.distanceForBuilding(building)
        : null;
    final subtitle = [
      building.address,
      if (distance != null)
        '${(distance / 1000).toStringAsFixed(1).replaceAll('.', ',')} km',
    ].where((part) => part.isNotEmpty).join(' · ');
    return SearchBuildingResult(
      name: building.name,
      address: subtitle,
      imageUrl: building.images.firstOrNull ?? building.logoUrl,
      onTap: () => unawaited(_openBuilding(building)),
    );
  }
}
