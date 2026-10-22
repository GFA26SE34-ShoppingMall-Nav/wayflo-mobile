import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/core/widgets/mockup_discovery_theme.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/continuous_page_background.dart';
import 'package:wayflo_mobile/core/widgets/map_flow_ui.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/network/discovery_read_interceptor.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/search/presentation/search_discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/personalization/data/models/poi_category_model.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_block.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/data/search_source.dart';
import 'package:wayflo_mobile/features/search/presentation/recent_searches_list.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/poi_search_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_event_source.dart';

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

  /// Opens a child preview without disposing this search's query and results.
  final Future<void> Function(BuildingModel building, String query)?
  onOpenBuilding;
  @override
  State<BuildingSearchPage> createState() => _BuildingSearchPageState();
}

class _BuildingSearchPageState extends State<BuildingSearchPage> {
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
  int _buildingSearchPage = 0;
  bool _loadingMoreBuildings = false;
  String? _buildingPageError;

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
  bool get _canSearch => _inCategory || _text.text.trim().length >= 2;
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
      if (_eventOffset >= _buildings.length && _eventBuildingsMore) {
        final page = await AppDependencies.buildingRemoteDataSource
            .getBuildingsPage(page: _eventBuildingPage + 1);
        if (!mounted) return;
        _eventBuildingPage++;
        _eventBuildingsMore = page.hasMore;
        _buildings = {
          for (final b in [..._buildings, ...page.items]) b.id: b,
        }.values.toList();
      }
      final buildings = _buildings.skip(_eventOffset).take(3).toList();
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
          if (!_eventsFailed) _eventOffset += buildings.length;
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
      // the list is a convenience: without it the box still works
    }
  }

  Future<void> _refresh() async {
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
        final result = widget.poiLoader != null
            ? await widget.poiLoader!(query, page)
            : await VisitorPoiSource(
                AppDependencies.dioClient.dio,
              ).search(query, page, categoryId: _category!.categoryId);
        if (!mounted || generation != _generation) return;
        setState(() {
          _pois = _distinct([if (next) ..._pois, ...result.items]);
          _categoryHasMore = result.hasMore && result.items.isNotEmpty;
          _page = page;
          _loading = false;
        });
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
    if (_hasMore) unawaited(_search(next: true));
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

  void _searchRecent(RecentSearch recent) {
    _text.value = TextEditingValue(
      text: recent.queryText,
      selection: TextSelection.collapsed(offset: recent.queryText.length),
    );
    _changed();
    unawaited(_search(trigger: SearchTrigger.suggestion));
  }

  void _searchQuery(String query) {
    _text.value = TextEditingValue(
      text: query,
      selection: TextSelection.collapsed(offset: query.length),
    );
    _changed();
    unawaited(_search(trigger: SearchTrigger.suggestion));
  }

  Future<void> _removeRecent(RecentSearch recent) async {
    final before = _recent;
    setState(
      () => _recent = [
        for (final item in _recent)
          if (item.queryNormalized != recent.queryNormalized) item,
      ],
    );
    try {
      await _source.hideRecent(recent.queryNormalized);
    } catch (_) {
      if (!mounted) return;
      setState(() => _recent = before);
      AppTopNotification.showError(context, 'Không xóa được, thử lại.');
    }
  }

  Future<void> _clearRecent() async {
    final before = _recent;
    setState(() => _recent = []);
    try {
      await _source.clearRecent();
    } catch (_) {
      if (!mounted) return;
      setState(() => _recent = before);
      AppTopNotification.showError(context, 'Không xóa được, thử lại.');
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
    });
    _changed();
  }

  void _selectCategory(PoiCategoryModel? category) {
    FocusScope.of(context).unfocus();
    setState(() => _category = category);
    _changed();
  }

  Future<void> _openAllCategories() async {
    FocusScope.of(context).unfocus();
    final result = await showModalBottomSheet<SearchCategorySelection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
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
    final buildings = _inCategory
        ? <BuildingModel>[]
        : (_result?.items(SearchResultType.building) ?? const [])
              .map(_buildingOf)
              .toList();
    final categories = _inCategory
        ? <SearchItem>[]
        : _result?.items(SearchResultType.category) ?? const <SearchItem>[];
    final query = _normalize(_text.text);
    // Events are filtered from the published feed, never sent as an unsupported
    // EVENT type to unified search.
    final events = query.length < 2 || _inCategory
        ? <VisitorEvent>[]
        : _events
              .where(
                (event) => _normalize(
                  '${event.title} ${event.building} ${event.location}',
                ).contains(query),
              )
              .toList();
    return MockupDiscoveryTheme(
      child: ContinuousPageScaffold(
        backgroundColor: WfDashColors.background,
        appBar: MapFlowAppBar(
          title: 'Tìm địa điểm',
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
                  child: ReferenceSearchField(
                    controller: _text,
                    hint: 'Tòa nhà, cửa hàng…',
                    onChanged: (_) => _changed(),
                    onSubmitted: (_) => _search(trigger: SearchTrigger.submit),
                    onClear: _text.text.isEmpty
                        ? null
                        : () {
                            _text.clear();
                            _changed();
                          },
                    onMic: () => AppTopNotification.showInfo(
                      context,
                      'Tìm kiếm bằng giọng nói sắp có.',
                    ),
                    onQr: () => AppTopNotification.showInfo(
                      context,
                      'Quét mã QR sắp có.',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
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
                        if (_showRecent)
                          _categoryShortcuts()
                        else
                          _resultsToolbar(),
                        if (_category != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Wrap(
                              children: [
                                InputChip(
                                  label: Text(_category!.name),
                                  onDeleted: () => _selectCategory(null),
                                  deleteButtonTooltipMessage: 'Bỏ lọc',
                                ),
                              ],
                            ),
                          ),
                        SizedBox(height: _showRecent ? 24 : 12),
                        if (_showRecent && _recent.isNotEmpty)
                          RecentSearchesList(
                            items: _recent,
                            onPick: _searchRecent,
                            onRemove: _removeRecent,
                            onClear: _clearRecent,
                            compact: true,
                          )
                        else if (_showRecent)
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 16),
                            child: Text(
                              'Tìm tên địa điểm hoặc chọn danh mục để bắt đầu.',
                              style: MapLabelStyle.searchHint(),
                            ),
                          ),
                        if (_showRecent)
                          RecommendationBlock(
                            key: ValueKey(_recommendationRefresh),
                            surface: RecommendationSurface.searchEmpty,
                            source: widget.recommendationSource,
                            layout: RecommendationLayout.list,
                            padding: const EdgeInsets.only(top: 20, bottom: 20),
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
                          for (final building in buildings)
                            _buildingTile(building),
                          if (_buildingPageError != null)
                            Text(_buildingPageError!),
                          if (buildings.length <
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
                          for (final category in categories)
                            VisitorPlaceTile(
                              title: category.name,
                              subtitle: 'Xem các địa điểm trong danh mục',
                              icon: Icons.category_outlined,
                              onTap: () => _openCategory(category),
                            ),
                          const SizedBox(height: 16),
                        ],
                        if (_pois.isNotEmpty) ...[
                          _section(
                            'Cửa hàng & tiện ích',
                            _inCategory ? _pois.length : _poiTotal,
                          ),
                          for (final poi in _pois)
                            VisitorPlaceTile(
                              title: poi.name,
                              imageUrl: poi.metadata.images.firstOrNull,
                              subtitle: poi.locationLabel,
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
                        ],
                        if (events.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _section('Sự kiện', events.length),
                          for (final event in events)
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
                        ],
                        if (_canSearch &&
                            !_inCategory &&
                            !_eventsLoading &&
                            !_eventsStarted)
                          TextButton(
                            onPressed: _loadEvents,
                            child: const Text('Tải sự kiện liên quan'),
                          ),
                        if (_canSearch &&
                            !_inCategory &&
                            !_eventsFailed &&
                            (_eventOffset < _buildings.length ||
                                _eventBuildingsMore))
                          TextButton(
                            onPressed: _eventsLoading ? null : _loadEvents,
                            child: Text(
                              _eventsLoading
                                  ? 'Đang tải sự kiện…'
                                  : 'Tải thêm sự kiện theo tòa nhà',
                            ),
                          ),
                        if (_eventsFailed && !_showRecent) ...[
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
                        if (_hasMore && !_loading && _error == null)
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
                            _pois.isEmpty &&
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

  Widget _categoryShortcuts() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Khám phá theo danh mục', style: MapLabelStyle.sectionLabel()),
      const SizedBox(height: 8),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final category in _shortcutCategories)
            Expanded(
              child: SearchCategoryShortcut(
                label: category.name,
                icon: searchCategoryIcon(category.name),
                selected: _category?.categoryId == category.categoryId,
                onTap: () => _selectCategory(category),
              ),
            ),
          Expanded(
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
      Tooltip(
        message: 'Mở danh mục',
        child: TextButton.icon(
          onPressed: _openAllCategories,
          icon: const Icon(Icons.tune_rounded, size: 18),
          label: const Text('Danh mục'),
        ),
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
