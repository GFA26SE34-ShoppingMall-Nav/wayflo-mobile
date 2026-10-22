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
        _items = [];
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
  Widget build(BuildContext context) => DashVisitorScaffold(
    modern: true,
    background: 'app-soft-blue-portrait.png',
    backgroundColor: Colors.white,
    appBar: AppBar(
      toolbarHeight: MediaQuery.textScalerOf(context).scale(14) > 20 ? 132 : 64,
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
                    TextField(
                      controller: _text,
                      onChanged: (_) => _search(),
                      onSubmitted: (_) {
                        _debounce?.cancel();
                        if (_tab == 0) _load();
                      },
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Tìm cửa hàng, tiện ích',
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
                    ),
                    const SizedBox(height: 12),
                    if (!widget.staff) ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final (index, label) in [
                              'Tất cả',
                              'Dành cho bạn',
                              'Nhiều người ghé',
                            ].indexed)
                              Semantics(
                                selected: _tab == index,
                                button: true,
                                child: InkWell(
                                  key: ValueKey('catalog-tab-$index'),
                                  onTap: () => _selectTab(index),
                                  child: Container(
                                    constraints: const BoxConstraints(
                                      minHeight: 48,
                                    ),
                                    alignment: Alignment.center,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      border: Border(
                                        bottom: BorderSide(
                                          color: _tab == index
                                              ? WfDashColors.primary
                                              : Colors.transparent,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      label,
                                      style: MapText.button(
                                        color: _tab == index
                                            ? WfDashColors.primary
                                            : WfDashColors.textSecondary,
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
                    Row(
                      children: [
                        Expanded(
                          child: _filter(
                            'Tầng',
                            _floor,
                            _floors,
                            (v) => setState(() => _floor = v),
                          ),
                        ),
                        const SizedBox(width: 10),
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
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _tab == 1 ? 'Gợi ý theo sở thích' : 'Nhiều người ghé',
                          style: const MapText.cardTitle(),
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
                            (_shownRecommendations[_recommendationView] ?? 8) +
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
                  ] else if (_loading)
                    const SliverToBoxAdapter(child: CatalogListSkeleton())
                  else
                    SliverList(
                      delegate: SliverChildListDelegate([
                        Text('$_total địa điểm', style: const MapText.button()),
                        const SizedBox(height: 12),
                        if (_error != null) ...[
                          StaffNotice(_error!, error: true),
                          TextButton(
                            onPressed: () =>
                                _load(more: _items.isNotEmpty && _hasMore),
                            child: const Text('Thử lại'),
                          ),
                        ],
                        if (_visibleItems.isEmpty && _error == null)
                          const VisitorStateCard(
                            icon: Icons.storefront_outlined,
                            title: 'Chưa có địa điểm phù hợp',
                            message:
                                'Thử thay đổi bộ lọc hoặc quay lại sau khi tòa nhà cập nhật POI.',
                          ),
                        for (final (index, poi) in _visibleItems.indexed) ...[
                          FlowPoiRow(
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
                            ].whereType<String>().join(' · '),
                            imageUrl: poi.metadata.images.firstOrNull,
                            badge: widget.staff
                                ? '${poi.statusLabel} · ${poi.placed ? 'Đã gắn bản đồ' : 'Chưa gắn bản đồ'}'
                                : null,
                            badgeColor: poi.status == 'VISIBLE'
                                ? WfDashColors.success
                                : WfDashColors.textSecondary,
                            onTap: () => _open(poi),
                          ),
                          if (index < _visibleItems.length - 1)
                            const Divider(indent: 76, height: 1),
                        ],
                        if (_hasMore) ...[
                          const SizedBox(height: 16),
                          if (_moreLoading) const CatalogListSkeleton(count: 2),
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
  );
  List<BuildingPoi> get _visibleItems => _items;
}
