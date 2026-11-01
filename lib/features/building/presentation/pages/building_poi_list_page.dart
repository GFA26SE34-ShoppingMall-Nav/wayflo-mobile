import 'package:wayflo_mobile/features/search/presentation/search_discovery_ui.dart';
import '../widgets/building_sky_background.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_poi_detail_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_widgets.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';
import '../widgets/store_catalog_backdrop.dart';
import '../widgets/catalog_recommendations.dart';
import '../widgets/catalog_list_skeleton.dart';
import 'package:wayflo_mobile/features/recommendation/presentation/recommendation_controller.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_source.dart';

/// Translate only known display labels. IDs and custom floor names are untouched.
String catalogFloorLabel(String label) => switch (label.trim().toLowerCase()) {
  'ground floor' => 'Tầng G',
  'first floor' => 'Tầng 1',
  'second floor' => 'Tầng 2',
  'third floor' => 'Tầng 3',
  'fourth floor' => 'Tầng 4',
  _ => label,
};

String poiLocation(BuildingPoi poi, List<PoiOption> floors) {
  final floor = floors.where((f) => f.id == poi.floorId).firstOrNull?.name;
  return [
    floor ?? 'Tầng chưa có tên trong bản đồ xuất bản',
    if (poi.spaceName.isNotEmpty) poi.spaceName,
  ].join(' · ');
}

class BuildingPoiListPage extends StatefulWidget {
  const BuildingPoiListPage({
    super.key,
    required this.building,
    this.staff = false,
    this.source,
    this.recommendationSource,
    this.initialTab = 0,
  });
  final BuildingModel building;
  final bool staff;
  final BuildingPoiSource? source;
  final RecommendationSource? recommendationSource;
  final int initialTab;
  @override
  State<BuildingPoiListPage> createState() => _BuildingPoiListPageState();
}

class _BuildingPoiListPageState extends State<BuildingPoiListPage> {
  late final BuildingPoiSource _source =
      widget.source ??
      (widget.staff
          ? ApiBuildingPoiSource.staff(AppDependencies.dioClient.dio)
          : ApiBuildingPoiSource.visitor(AppDependencies.dioClient.dio));
  final _text = TextEditingController();
  final Set<String> _promotionPoiIds = {};
  Timer? _debounce;
  List<BuildingPoi> _items = [];
  List<PoiOption> _floors = [], _categories = [];
  String? _floor, _category, _status, _error, _optionsError;
  bool _loading = true, _moreLoading = false, _hasMore = false;
  int _page = 0, _total = 0, _generation = 0;
  late int _tab = widget.staff ? 0 : widget.initialTab.clamp(0, 2);
  final _recommendationControllers = <String?, RecommendationController>{};
  final _shownRecommendations = <String, int>{};
  String get _recommendationView => '$_tab|$_floor|$_category|${_text.text}';
  RecommendationController get _recommendations =>
      _recommendationControllers.putIfAbsent(_floor, () {
        final controller = RecommendationController(
          source:
              widget.recommendationSource ?? AppDependencies.recommendations,
          surface: RecommendationSurface.building,
          buildingId: widget.building.id,
          floorId: _floor,
          limit: 8,
          attribution: AppDependencies.recommendationAttribution,
        );
        unawaited(controller.load());
        return controller;
      });
  String? _loadedQuery;
  String get _queryKey => '${_text.text}|$_floor|$_category|$_status';
  final _scrolls = List.generate(3, (_) => ScrollController());
  @override
  void initState() {
    super.initState();
    if (_tab == 0) _load();
    _options();
    if (!widget.staff) unawaited(_loadPromotionBadges());
  }

  Future<void> _loadPromotionBadges() async {
    try {
      final offers = await ApiPromotionSource(
        AppDependencies.dioClient.dio,
      ).forBuilding(widget.building.id);
      if (!mounted) return;
      setState(() {
        _promotionPoiIds.addAll(
          offers
              .where(
                (p) =>
                    p.phase == 'ONGOING' &&
                    (p.buildingId.isEmpty ||
                        p.buildingId == widget.building.id),
              )
              .map((p) => p.poiId)
              .where((id) => id.isNotEmpty),
        );
      });
    } catch (_) {
      // Optional badges must not block the independent store directory.
    }
  }

  @override
  void dispose() {
    _generation++;
    _debounce?.cancel();
    _text.dispose();
    for (final controller in _recommendationControllers.values) {
      controller.dispose();
    }
    for (final scroll in _scrolls) {
      scroll.dispose();
    }
    super.dispose();
  }

  Future<void> _options() async {
    final warnings = <String>[];
    List<PoiOption> floors = _floors, categories = _categories;
    try {
      floors = await _source.floors(widget.building.id);
    } catch (_) {
      warnings.add('Chưa tải được tên tầng từ bản đồ xuất bản.');
    }
    {
      try {
        categories = await _source.categories();
      } catch (_) {
        warnings.add('Chưa tải được danh mục.');
      }
    }
    if (mounted) {
      var filtersChanged = false;
      setState(() {
        _floors = floors;
        _categories = categories;
        if (_floor != null && !floors.any((f) => f.id == _floor)) {
          _floor = null;
          filtersChanged = true;
        }
        if (_category != null && !categories.any((c) => c.id == _category)) {
          _category = null;
          filtersChanged = true;
        }
        _optionsError = warnings.isEmpty ? null : warnings.join(' ');
      });
      if (filtersChanged) await _load();
    }
  }

  Future<void> _load({bool more = false}) async {
    if (more && (_loading || _moreLoading || !_hasMore)) return;
    final generation = more ? _generation : ++_generation;
    final page = more ? _page + 1 : 0;
    final queryKey = _queryKey;
    setState(() {
      _error = null;
      if (more) {
        _moreLoading = true;
      } else {
        _loading = true;
        _moreLoading = false;
        if (_loadedQuery != queryKey) _items = [];
        _total = 0;
        _hasMore = false;
        _page = 0;
      }
    });
    try {
      final result = await _source.list(
        widget.building.id,
        page: page,
        size: 8,
        keyword: _text.text,
        floorId: _floor,
        categoryId: _category,
        status: _status,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _items = {
          for (final p in [if (more) ..._items, ...result.items]) p.id: p,
        }.values.toList();
        _page = page;
        _hasMore = result.hasMore;
        _total = result.total;
        _loadedQuery = queryKey;
      });
    } catch (e) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = e is PoiApiException
              ? e.message
              : 'Chưa tải được POI. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _moreLoading = false;
        });
      }
    }
  }

  void _search() {
    setState(() {});
    _debounce?.cancel();
    if (_tab != 0) return;
    _generation++;
    _debounce = Timer(const Duration(milliseconds: 300), () => _load());
  }

  Future<void> _open(BuildingPoi poi) async {
    if (widget.staff) {
      await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (_) => StaffPoiDetailPage(
            building: widget.building,
            poiId: poi.id,
            source: _source,
            floors: _floors,
            categories: _categories,
          ),
        ),
      );
      if (mounted) await _load();
    } else {
      final floor = _floors.where((f) => f.id == poi.floorId).firstOrNull?.name;
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => VisitorPoiDetailPage(
            building: widget.building,
            detailLoader: (summary) async {
              final detail = await _source.detail(widget.building.id, poi.id);
              return VisitorPoi(
                id: detail.id,
                name: detail.name,
                description: detail.description,
                buildingId: widget.building.id,
                buildingName: widget.building.name,
                floorId: detail.floorId,
                floorName: _floors
                    .where((f) => f.id == detail.floorId)
                    .firstOrNull
                    ?.name,
                spaceId: detail.spaceId,
                placed: detail.placed,
                metadata: detail.metadata,
                openingHours: detail.openingHours,
                categoryName: _categories
                    .where((c) => c.id == detail.categoryId)
                    .firstOrNull
                    ?.name,
              );
            },
            categoryName: _categories
                .where((c) => c.id == poi.categoryId)
                .firstOrNull
                ?.name,
            hours: poi
                .hoursOn(DateTime.now().weekday)
                ?.map((range) => range.join(' – '))
                .join(', '),
            poi: VisitorPoi(
              id: poi.id,
              name: poi.name,
              description: poi.description,
              buildingId: widget.building.id,
              buildingName: widget.building.name,
              floorId: poi.floorId,
              floorName: floor,
              spaceId: poi.spaceId,
              placed: poi.placed,
              metadata: poi.metadata,
            ),
          ),
        ),
      );
    }
  }

  Widget _filter(
    String label,
    String? selected,
    List<PoiOption> options,
    ValueChanged<String?> onChanged,
  ) => PopupMenuButton<String>(
    tooltip: 'Lọc theo ${label.toLowerCase()}',
    initialValue: selected ?? '',
    position: PopupMenuPosition.under,
    shape: RoundedRectangleBorder(borderRadius: WfDashRadius.all),
    itemBuilder: (_) => [
      CheckedPopupMenuItem<String>(
        value: '',
        checked: selected == null,
        child: const Text('Tất cả'),
      ),
      for (final option in options)
        CheckedPopupMenuItem(
          value: option.id,
          checked: selected == option.id,
          child: Text(
            label == 'Tầng' ? catalogFloorLabel(option.name) : option.name,
          ),
        ),
    ],
    onSelected: (value) {
      _debounce?.cancel();
      onChanged(value.isEmpty ? null : value);
      if (_tab == 0) _load();
    },
    child: Container(
      constraints: const BoxConstraints(minHeight: 44),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: selected == null
            ? WfDashColors.cardBackground
            : WfDashColors.tint50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: selected == null
              ? WfDashColors.cardBorder
              : WfDashColors.primary,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label == 'Tầng'
                  ? catalogFloorLabel(
                      options
                              .where((o) => o.id == selected)
                              .firstOrNull
                              ?.name ??
                          'Tất cả tầng',
                    )
                  : options.where((o) => o.id == selected).firstOrNull?.name ??
                        label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: MapText.button(
                color: selected == null
                    ? WfDashColors.textSecondary
                    : WfDashColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 6),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 18,
            color: WfDashColors.textSecondary,
          ),
        ],
      ),
    ),
  );

  void _resetFilters() {
    _debounce?.cancel();
    setState(() {
      _floor = _category = _status = null;
      _text.clear();
    });
    _load();
  }

  void _selectTab(int tab) {
    if (_tab == tab) return;
    _debounce?.cancel();
    setState(() => _tab = tab);
    if (tab == 0 && (_loadedQuery != _queryKey || _error != null)) _load();
  }

  void _openRecommendation(PoiRecommendation item) {
    _open(
      BuildingPoi(
        id: item.id,
        name: item.name,
        floorId: item.floorId ?? '',
        categoryId: item.categoryId,
        spaceId: item.spaceId,
        placed: item.spaceId != null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _orderedItems;
    return BuildingSkyBackground(
      child: DashVisitorScaffold(
        modern: true,
        background: null,
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          toolbarHeight: MediaQuery.textScalerOf(context).scale(14) > 20
              ? 132
              : 64,
          backgroundColor: Colors.transparent,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Cửa hàng & tiện ích',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                widget.building.name,
                style: const MapText.caption(color: WfDashColors.textSecondary),
              ),
            ],
          ),
        ),
        body: StoreCatalogBackdrop(
          plain: true,
          child: RefreshIndicator(
            onRefresh: () async {
              if (_tab == 0) {
                await _load();
              } else {
                await _recommendations.load();
              }
            },
            child: CustomScrollView(
              key: PageStorageKey('catalog-view:$_tab'),
              controller: _scrolls[_tab],
              cacheExtent: 120,
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (widget.staff)
                          TextField(
                            controller: _text,
                            onChanged: (_) => _search(),
                            onSubmitted: (_) {
                              _debounce?.cancel();
                              if (_tab == 0) _load();
                            },
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: 'Tìm cửa hàng, tiện ích…',
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: .9),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide.none,
                              ),
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _text.text.isEmpty
                                  ? null
                                  : IconButton(
                                      tooltip: 'Xóa tìm kiếm',
                                      icon: const Icon(Icons.close, size: 20),
                                      onPressed: () {
                                        _text.clear();
                                        _search();
                                      },
                                    ),
                            ),
                          )
                        else
                          DiscoverySearchField(
                            controller: _text,
                            hint: 'Tìm cửa hàng, tiện ích…',
                            onChanged: (_) => _search(),
                            onSubmitted: (_) {
                              _debounce?.cancel();
                              if (_tab == 0) _load();
                            },
                            onClear: _text.text.isEmpty
                                ? null
                                : () {
                                    _text.clear();
                                    _search();
                                  },
                          ),
                        const SizedBox(height: 12),
                        if (!widget.staff) ...[
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .82),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: WfDashColors.cardBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                for (final (index, label) in [
                                  'Tất cả',
                                  'Dành cho bạn',
                                  'Nhiều người ghé',
                                ].indexed)
                                  Expanded(
                                    child: Semantics(
                                      selected: _tab == index,
                                      button: true,
                                      child: Material(
                                        color: _tab == index
                                            ? WfDashColors.primary
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(13),
                                        child: InkWell(
                                          key: ValueKey('catalog-tab-$index'),
                                          borderRadius: BorderRadius.circular(
                                            13,
                                          ),
                                          onTap: () => _selectTab(index),
                                          child: Container(
                                            constraints: const BoxConstraints(
                                              minHeight: 44,
                                            ),
                                            alignment: Alignment.center,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                              vertical: 10,
                                            ),
                                            child: Text(
                                              label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: MapText.button(
                                                color: _tab == index
                                                    ? Colors.white
                                                    : WfDashColors
                                                          .textSecondary,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final option in [
                                const PoiOption('', 'Tất cả'),
                                ..._floors,
                              ])
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: ChoiceChip(
                                    showCheckmark: false,
                                    selectedColor: const Color(0xFF007AFF),
                                    backgroundColor: Colors.white.withValues(
                                      alpha: .85,
                                    ),
                                    labelStyle: TextStyle(
                                      color: (_floor ?? '') == option.id
                                          ? Colors.white
                                          : WfDashColors.text,
                                    ),
                                    shape: const StadiumBorder(),
                                    side: BorderSide.none,
                                    label: Text(catalogFloorLabel(option.name)),
                                    selected: (_floor ?? '') == option.id,
                                    onSelected: (_) {
                                      _debounce?.cancel();
                                      setState(
                                        () => _floor = option.id.isEmpty
                                            ? null
                                            : option.id,
                                      );
                                      if (_tab == 0) _load();
                                    },
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            if (widget.staff) ...[
                              Expanded(
                                child: _filter(
                                  'Tầng',
                                  _floor,
                                  _floors,
                                  (v) => setState(() => _floor = v),
                                ),
                              ),
                              const SizedBox(width: 10),
                            ],
                            Expanded(
                              child: _filter(
                                'Danh mục',
                                _category,
                                _categories,
                                (v) => setState(() => _category = v),
                              ),
                            ),
                          ],
                        ),
                        if (widget.staff) ...[
                          const SizedBox(height: 10),
                          _filter('Trạng thái', _status, const [
                            PoiOption('VISIBLE', 'Đang hiển thị'),
                            PoiOption('HIDDEN', 'Đã ẩn'),
                            PoiOption('PENDING_REVIEW', 'Chờ xét duyệt'),
                          ], (v) => setState(() => _status = v)),
                        ],
                        if (_floor != null ||
                            _category != null ||
                            _status != null ||
                            _text.text.isNotEmpty)
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: _resetFilters,
                              child: const Text('Xóa bộ lọc'),
                            ),
                          ),
                        const SizedBox(height: 20),
                        if (_optionsError != null) ...[
                          StaffNotice(
                            '$_optionsError Danh sách POI vẫn tải độc lập.',
                          ),
                          TextButton(
                            onPressed: _options,
                            child: const Text('Tải lại tên tầng / danh mục'),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    0,
                    16,
                    16 + MediaQuery.paddingOf(context).bottom,
                  ),
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      if (_tab != 0) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: WfDashColors.tint100,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    _tab == 1
                                        ? Icons.auto_awesome_rounded
                                        : Icons.local_fire_department_rounded,
                                    color: WfDashColors.primary,
                                    size: 21,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _tab == 1
                                            ? 'Dành riêng cho bạn'
                                            : 'Nhiều người ghé',
                                        style: const MapText.cardTitle(),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        _tab == 1
                                            ? 'Dựa trên sở thích và hoạt động của bạn'
                                            : 'Những địa điểm được quan tâm gần đây',
                                        style: const MapText.caption(
                                          color: WfDashColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        CatalogRecommendations(
                          key: ValueKey(
                            'catalog-recommendations:$_recommendationView',
                          ),
                          controller: _recommendations,
                          visibleLimit:
                              _shownRecommendations[_recommendationView] ?? 8,
                          onShowMore: () => setState(() {
                            _shownRecommendations[_recommendationView] =
                                (_shownRecommendations[_recommendationView] ??
                                    8) +
                                8;
                          }),
                          buildingId: widget.building.id,
                          source: widget.recommendationSource,
                          kind: _tab == 1
                              ? RecommendationSectionKind.forYou
                              : RecommendationSectionKind.popular,
                          floorId: _floor,
                          categoryId: _category,
                          keyword: _text.text,
                          floors: _floors,
                          categories: _categories,
                          onOpen: _openRecommendation,
                        ),
                      ] else if (_loading && _items.isEmpty)
                        const SliverToBoxAdapter(child: CatalogListSkeleton())
                      else
                        SliverList(
                          delegate: SliverChildListDelegate([
                            Text(
                              '$_total địa điểm',
                              style: const MapText.button(),
                            ),
                            const SizedBox(height: 12),
                            if (_error != null) ...[
                              StaffNotice(_error!, error: true),
                              TextButton(
                                onPressed: () =>
                                    _load(more: _items.isNotEmpty && _hasMore),
                                child: const Text('Thử lại'),
                              ),
                            ],
                            if (visible.isEmpty && _error == null)
                              const VisitorStateCard(
                                icon: Icons.storefront_outlined,
                                title: 'Chưa có địa điểm phù hợp',
                                message:
                                    'Thử thay đổi bộ lọc hoặc quay lại sau khi tòa nhà cập nhật POI.',
                              ),
                            for (final (index, poi) in visible.indexed) ...[
                              if (index == 0 ||
                                  visible[index - 1].floorId != poi.floorId)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  child: Text(
                                    catalogFloorLabel(
                                      _floors
                                              .where((f) => f.id == poi.floorId)
                                              .firstOrNull
                                              ?.name ??
                                          'Chưa cập nhật tầng',
                                    ),
                                    style: const MapText.cardTitle(),
                                  ),
                                ),
                              Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: WfDashColors.cardBorder,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                child: FlowPoiRow(
                                  catalog: true,
                                  title: poi.name,
                                  subtitle: [
                                    _categories
                                        .where((c) => c.id == poi.categoryId)
                                        .firstOrNull
                                        ?.name,
                                    catalogFloorLabel(
                                      _floors
                                              .where((f) => f.id == poi.floorId)
                                              .firstOrNull
                                              ?.name ??
                                          'Chưa cập nhật tầng',
                                    ),
                                    if (poi.spaceName.isNotEmpty) poi.spaceName,
                                  ].whereType<String>().join(' · '),
                                  imageUrl: poi.metadata.images.firstOrNull,
                                  badge: widget.staff
                                      ? '${poi.statusLabel} · ${poi.placed ? 'Đã gắn bản đồ' : 'Chưa gắn bản đồ'}'
                                      : (_promotionPoiIds.contains(poi.id)
                                            ? 'Có ưu đãi'
                                            : null),
                                  badgeColor: !widget.staff
                                      ? WfDashColors.primary
                                      : poi.status == 'VISIBLE'
                                      ? WfDashColors.success
                                      : WfDashColors.textSecondary,
                                  onTap: () => _open(poi),
                                ),
                              ),
                            ],
                            if (_hasMore) ...[
                              const SizedBox(height: 16),
                              if (_moreLoading)
                                const CatalogListSkeleton(count: 2),
                              AppPrimaryButton(
                                text: _moreLoading
                                    ? 'Đang tải…'
                                    : 'Xem thêm địa điểm',
                                icon: Icons.expand_more,
                                onPressed: _moreLoading
                                    ? null
                                    : () => _load(more: true),
                              ),
                            ],
                          ]),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<BuildingPoi> get _orderedItems {
    final order = {for (final (i, floor) in _floors.indexed) floor.id: i};
    final groups = <String, List<BuildingPoi>>{};
    for (final poi in _items) {
      (groups[poi.floorId] ??= []).add(poi);
    }
    final keys = groups.keys.toList()
      ..sort((a, b) {
        final rank = (order[a] ?? _floors.length).compareTo(
          order[b] ?? _floors.length,
        );
        return rank != 0 ? rank : a.compareTo(b);
      });
    return [for (final id in keys) ...groups[id]!];
  }
}
