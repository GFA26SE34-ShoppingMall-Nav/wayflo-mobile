import 'package:wayflo_mobile/features/search/data/utility_group.dart';
import '../widgets/utility_catalog.dart';
import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart'
    show DiscoveryNotice;
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/data/search_source.dart';
import 'package:wayflo_mobile/features/search/presentation/amenity_icon.dart';
import 'package:wayflo_mobile/features/search/presentation/map_search_controller.dart';
import 'package:wayflo_mobile/features/search/presentation/search_discovery_ui.dart';
import 'package:wayflo_mobile/features/promotions/data/promotion_source.dart';
import 'package:wayflo_mobile/core/widgets/flow_ui.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_poi_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';
import '../widgets/store_catalog_backdrop.dart';
import '../widgets/catalog_recommendations.dart';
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
    this.source,
    this.recommendationSource,
    this.initialTab = 0,
    this.embedded = false,
    this.headerDragBuilder,
    this.onSelectOnMap,
    this.searchFocusNode,
    this.onScanQr,
    this.amenitySource,
    this.onSelectAmenity,
    this.utilityItems = const [],
    this.onSelectUtilityGroup,
  });
  final BuildingModel building;
  final BuildingPoiSource? source;
  final RecommendationSource? recommendationSource;
  final int initialTab;
  final bool embedded;

  /// Makes the title a sheet drag target without stealing list refresh gestures.
  final Widget Function(Widget child)? headerDragBuilder;
  final Future<bool> Function(String poiId, ViewSource source)? onSelectOnMap;
  final FocusNode? searchFocusNode;
  final VoidCallback? onScanQr;

  /// With [onSelectAmenity] (the map's catalog): from two characters the
  /// building search also lists restrooms, baby care rooms, info desks and
  /// lifts above the stores; a picked one opens its sheet on the map.
  final SearchSource? amenitySource;
  final ValueChanged<SearchItem>? onSelectAmenity;
  final List<SearchItem> utilityItems;
  final ValueChanged<UtilityGroup>? onSelectUtilityGroup;
  @override
  State<BuildingPoiListPage> createState() => _BuildingPoiListPageState();
}

class _BuildingPoiListPageState extends State<BuildingPoiListPage> {
  late final BuildingPoiSource _source =
      widget.source ??
      ApiBuildingPoiSource.visitor(AppDependencies.dioClient.dio);
  final _text = TextEditingController();
  final Set<String> _promotionPoiIds = {};
  Timer? _debounce;
  List<BuildingPoi> _items = [];
  List<PoiOption> _floors = [], _categories = [];
  static const _utilityCategory = '__utilities__';
  bool get _utilityOnly => _category == _utilityCategory;
  String? _floor, _category, _error, _optionsError;
  bool _loading = true, _moreLoading = false, _hasMore = false;
  int _page = 0, _total = 0, _generation = 0;
  late int _tab = widget.initialTab.clamp(0, 2);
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
        );
        unawaited(controller.load());
        return controller;
      });
  String? _loadedQuery;
  String get _queryKey => '${_text.text}|$_floor|$_category';
  final _scrolls = List.generate(3, (_) => ScrollController());
  late final MapSearchController? _amenitySearch =
      widget.amenitySource != null && widget.onSelectAmenity != null
      ? (MapSearchController(
          buildingId: widget.building.id,
          source: widget.amenitySource!,
          completeUtilities: widget.onSelectUtilityGroup != null,
        )..addListener(_amenitiesChanged))
      : null;
  List<SearchItem> get _amenities => _tab != 0
      ? const []
      : (_utilityOnly && _text.text.trim().length < 2
            ? widget.utilityItems
                  .where((i) => _floor == null || i.floorId == _floor)
                  .toList()
            : _amenitySearch?.amenities ?? const <SearchItem>[]);

  Future<void> _openUtilityGroup(UtilityGroup group) async {
    if (widget.onSelectUtilityGroup == null) {
      _openAmenity(group.items.first);
      return;
    }
    FocusScope.of(context).unfocus();
    final items = _floor != null
        ? group.items
        : await Navigator.of(context).push<List<SearchItem>>(
            MaterialPageRoute(
              builder: (_) => UtilityFloorPage(
                group: group,
                buildingName: widget.building.name,
                floorOrder: _floors.map((f) => f.id).toList(),
              ),
            ),
          );
    if (!mounted || items == null || items.isEmpty) return;
    widget.onSelectUtilityGroup!(UtilityGroup(group.kind, items));
  }

  void _amenitiesChanged() {
    if (mounted) setState(() {});
  }

  void _openAmenity(SearchItem item) {
    widget.onSelectAmenity?.call(item);
  }

  @override
  void initState() {
    super.initState();
    if (_tab == 0) _load();
    _options();
    unawaited(_loadPromotionBadges());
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
    _amenitySearch?.dispose();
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
          _amenitySearch?.filterAmenitiesByFloor(null);
          filtersChanged = true;
        }
        if (_category != null &&
            !_utilityOnly &&
            !categories.any((c) => c.id == _category)) {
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
        keyword: _text.text.trim(),
        floorId: _floor,
        categoryId: _utilityOnly ? null : _category,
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
    _amenitySearch?.changed(_text.text.trim());
    _debounce?.cancel();
    if (_tab != 0) return;
    _generation++;
    _debounce = Timer(const Duration(milliseconds: 300), () => _load());
  }

  Object? _photoHeroTag(BuildingPoi poi) {
    if (poi.metadata.logoUrl != null) return null;
    final photo = poi.metadata.images.firstOrNull?.trim();
    if (photo == null || photo.isEmpty) return null;
    return (widget.building.id, poi.id, photo);
  }

  Future<void> _open(
    BuildingPoi poi, {
    bool animatePhoto = false,
    ViewSource source = ViewSource.list,
  }) async {
    final selectOnMap = widget.onSelectOnMap;
    if (selectOnMap != null && await selectOnMap(poi.id, source)) return;
    if (!mounted) return;
    final floor = _floors.where((f) => f.id == poi.floorId).firstOrNull?.name;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => VisitorPoiDetailPage(
          building: widget.building,
          photoHeroTag: animatePhoto ? _photoHeroTag(poi) : null,
          detailLoader: (summary) async {
            final detail = await _source.detail(
              widget.building.id,
              poi.id,
              source: source,
            );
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

  Widget _filter(
    String label,
    String? selected,
    List<PoiOption> options,
    ValueChanged<String?> onChanged,
  ) {
    final optionName = options.where((o) => o.id == selected).firstOrNull?.name;
    final floorName = catalogFloorLabel(optionName ?? 'Tất cả tầng');
    final displayLabel = label == 'Tầng'
        ? 'Tầng: ${selected == null ? 'Tất cả' : floorName.replaceFirst('Tầng ', '')}'
        : 'Danh mục: ${optionName ?? 'Tất cả'}';
    return PopupMenuButton<String>(
      tooltip: 'Lọc theo ${label.toLowerCase()}',
      initialValue: selected ?? '',
      position: PopupMenuPosition.under,
      constraints: label == 'Danh mục'
          ? const BoxConstraints(
              minWidth: 112,
              maxWidth: 280,
              maxHeight: 6 * kMinInteractiveDimension + 16,
            )
          : null,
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
      child: AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : WayFloTokens.motionStandard,
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected == null
              ? WayFloTokens.bgPrimary
              : WfDashColors.selectedBackground,
          borderRadius: WayFloTokens.radiusControl,
          boxShadow: widget.embedded ? WayFloTokens.shadowControl : null,
          border: Border.all(
            color: selected == null
                ? WayFloTokens.borderSubtle
                : WayFloTokens.brandBlue.withValues(alpha: .3),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                displayLabel,
                maxLines: widget.embedded ? null : 1,
                overflow: TextOverflow.ellipsis,
                style: WayFloTypography.body.copyWith(
                  fontWeight: widget.embedded ? WayFloTypography.medium : null,
                  color: selected == null
                      ? WayFloTokens.textPrimary
                      : WayFloTokens.brandBlue,
                ),
              ),
            ),
            const SizedBox(width: 6),
            WayFloFilterIndicator(
              selected: selected != null,
              icon: Icons.keyboard_arrow_down_rounded,
              color: selected == null
                  ? (widget.embedded
                        ? WayFloTokens.brandBlue
                        : WayFloTokens.textSecondary)
                  : WayFloTokens.brandBlue,
            ),
          ],
        ),
      ),
    );
  }

  void _resetFilters() {
    _debounce?.cancel();
    setState(() {
      _floor = _category = null;
      _text.clear();
    });
    _amenitySearch?.changed('');
    _amenitySearch?.filterAmenitiesByFloor(null);
    _load();
  }

  void _selectTab(int tab) {
    if (_tab == tab) return;
    _debounce?.cancel();
    setState(() => _tab = tab);
    if (tab == 0 && (_loadedQuery != _queryKey || _error != null)) _load();
  }

  Widget _dragHeader(Widget child) =>
      widget.headerDragBuilder?.call(child) ?? child;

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
      source: ViewSource.recommendation,
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _orderedItems;
    final controls = Padding(
      padding: EdgeInsets.fromLTRB(
        WayFloTokens.pageInset,
        widget.embedded ? 0 : WayFloTokens.space16,
        WayFloTokens.pageInset,
        0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.embedded) ...[
            _dragHeader(
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: WayFloTokens.space12,
                runSpacing: WayFloTokens.space4,
                children: [
                  const Text('Địa điểm', style: WayFloTypography.title1),
                  if (_tab == 0 && (!_loading || _amenities.isNotEmpty))
                    Text(
                      _utilityOnly
                          ? '${_amenities.length} tiện ích'
                          : (_amenitySearch?.active ?? false)
                          ? '${_loading ? '…' : _total} cửa hàng · ${_amenitySearch?.amenityTotal ?? 0} tiện ích'
                          : '$_total địa điểm',
                      style: WayFloTypography.caption.copyWith(
                        color: WayFloTokens.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: WayFloTokens.space12),
            WayFloSearchField(
              pill: true,
              focusNode: widget.searchFocusNode,
              controller: _text,
              hint: 'Tìm cửa hàng, tiện ích…',
              onChanged: (_) => _search(),
              onSubmitted: (_) {
                _debounce?.cancel();
                _amenitySearch?.submit();
                if (_tab == 0) _load();
              },
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_text.text.isNotEmpty)
                    WayFloIconButton(
                      label: 'Xóa tìm kiếm',
                      icon: Icons.cancel_rounded,
                      onPressed: () {
                        _text.clear();
                        _search();
                      },
                    ),
                  if (widget.onScanQr != null) ...[
                    Container(
                      width: 1,
                      height: WayFloTokens.space24,
                      color: WayFloTokens.separatorOpaque,
                    ),
                    WayFloIconButton(
                      label: 'Quét QR điểm xuất phát',
                      icon: Icons.qr_code_scanner_rounded,
                      onPressed: widget.onScanQr,
                    ),
                    const SizedBox(width: WayFloTokens.space4),
                  ],
                ],
              ),
            ),
          ] else
            DiscoverySearchField(
              compact: true,
              focusNode: widget.searchFocusNode,
              controller: _text,
              hint: 'Tìm cửa hàng, tiện ích…',
              onChanged: (_) => _search(),
              onSubmitted: (_) {
                _debounce?.cancel();
                _amenitySearch?.submit();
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
          WayFloSegmentedControl<int>(
            segmentFlex: const {0: 2, 1: 3, 2: 4},
            segments: const {
              0: 'Tất cả',
              1: 'Dành cho bạn',
              2: 'Nhiều người ghé',
            },
            segmentKeys: const {
              0: ValueKey('catalog-tab-0'),
              1: ValueKey('catalog-tab-1'),
              2: ValueKey('catalog-tab-2'),
            },
            selected: _tab,
            onSelectionChanged: _selectTab,
          ),
          const SizedBox(height: WayFloTokens.space12),
          Row(
            children: [
              Expanded(
                flex: widget.embedded ? 3 : 1,
                child: _filter(
                  'Danh mục',
                  _category,
                  [
                    if (widget.onSelectUtilityGroup != null)
                      const PoiOption(_utilityCategory, 'Tiện ích'),
                    ..._categories,
                  ],
                  (v) => setState(() {
                    _category = v;
                    if (_utilityOnly) _tab = 0;
                  }),
                ),
              ),
              const SizedBox(width: WayFloTokens.space8),
              Expanded(
                flex: widget.embedded ? 2 : 1,
                child: _filter('Tầng', _floor, _floors, (v) {
                  setState(() => _floor = v);
                  _amenitySearch?.filterAmenitiesByFloor(v);
                }),
              ),
            ],
          ),
          if (_floor != null || _category != null || _text.text.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _resetFilters,
                child: const Text('Xóa bộ lọc'),
              ),
            ),
          if (!widget.embedded) const SizedBox(height: WayFloTokens.space12),
          if (!widget.embedded)
            const Divider(height: 1, color: WayFloTokens.borderSubtle),
          SizedBox(
            height: widget.embedded
                ? WayFloTokens.space8
                : WayFloTokens.space20,
          ),
        ],
      ),
    );
    final catalog = StoreCatalogBackdrop(
      plain: true,
      child: WayFloRefreshIndicator(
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
            SliverToBoxAdapter(child: controls),
            if (_optionsError != null)
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: WayFloTokens.pageInset,
                ),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      DiscoveryNotice(
                        '$_optionsError Danh sách POI vẫn tải độc lập.',
                      ),
                      TextButton(
                        onPressed: _options,
                        child: const Text('Tải lại tên tầng / danh mục'),
                      ),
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
                  if (_tab == 0 &&
                      ((_amenitySearch?.active ?? false) || _utilityOnly))
                    SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            key: const ValueKey('catalog-amenity-section'),
                            padding: const EdgeInsets.symmetric(
                              vertical: WayFloTokens.space8,
                            ),
                            child: Text(
                              'Tiện ích',
                              style: WayFloTypography.headline,
                            ),
                          ),
                          if (widget.onSelectUtilityGroup != null)
                            for (final group in UtilityGroup.of(_amenities))
                              UtilityGroupRow(
                                key: ValueKey('utility-group:${group.kind}'),
                                group: group,
                                floorSelected: _floor != null,
                                complete:
                                    (_utilityOnly &&
                                        _text.text.trim().length < 2) ||
                                    (_amenitySearch?.utilitiesComplete ?? true),
                                onTap: () {
                                  if ((_utilityOnly &&
                                          _text.text.trim().length < 2) ||
                                      (_amenitySearch?.utilitiesComplete ??
                                          true)) {
                                    unawaited(_openUtilityGroup(group));
                                  }
                                },
                              )
                          else
                            for (final item in _amenities)
                              FlowPoiRow(
                                key: ValueKey('amenity-row:${item.id}'),
                                catalog: true,
                                useIcon: true,
                                icon: item.type == SearchResultType.kiosk
                                    ? Icons.touch_app_rounded
                                    : amenityIcon(item.amenity),
                                title: item.name,
                                subtitle: [
                                  if ((item.floorName ?? '').isNotEmpty)
                                    catalogFloorLabel(item.floorName!),
                                  if ((item.note ?? '').trim().isNotEmpty)
                                    item.note!.trim(),
                                  if (item.isLift && !item.routable)
                                    'Thang nội bộ',
                                ].join(' · '),
                                onTap: () => _openAmenity(item),
                              ),
                          if (_amenities.isEmpty &&
                              ((_amenitySearch?.loading ?? false) ||
                                  (_amenitySearch?.loadingMore ?? false)))
                            const WayFloLoading(label: 'Đang tìm tiện ích…'),
                          if (_amenitySearch?.hasMoreAmenities ?? false)
                            TextButton(
                              onPressed: _amenitySearch!.loadingMore
                                  ? null
                                  : _amenitySearch.loadMoreAmenities,
                              child: Text(
                                _amenitySearch.loadingMore
                                    ? 'Đang tải…'
                                    : 'Xem thêm tiện ích',
                              ),
                            ),
                          if (_amenitySearch?.error != null)
                            Column(
                              children: [
                                DiscoveryNotice(_amenitySearch!.error!),
                                TextButton(
                                  onPressed:
                                      _amenitySearch.loading ||
                                          _amenitySearch.loadingMore
                                      ? null
                                      : _amenitySearch.retryAmenities,
                                  child: const Text('Thử lại tiện ích'),
                                ),
                              ],
                            ),
                          const SizedBox(height: WayFloTokens.space12),
                        ],
                      ),
                    ),
                  if (_tab != 0) ...[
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
                      categoryId: _utilityOnly ? null : _category,
                      keyword: _text.text.trim(),
                      floors: _floors,
                      categories: _categories,
                      onOpen: _openRecommendation,
                    ),
                  ] else if (_utilityOnly)
                    SliverToBoxAdapter(
                      child:
                          _amenities.isEmpty &&
                              !(_amenitySearch?.loading ?? false)
                          ? const VisitorStateCard(
                              icon: Icons.location_off_outlined,
                              title: 'Chưa có tiện ích phù hợp',
                              message:
                                  'Thử chọn tầng khác hoặc thay đổi từ khóa.',
                            )
                          : const SizedBox.shrink(),
                    )
                  else if (_loading && _items.isEmpty)
                    const SliverToBoxAdapter(
                      child: WayFloLoading(label: 'Đang tải địa điểm…'),
                    )
                  else
                    SliverList(
                      delegate: SliverChildListDelegate([
                        if (!widget.embedded)
                          Text(
                            '$_total địa điểm',
                            style: WayFloTypography.button,
                          ),
                        if (!widget.embedded) const SizedBox(height: 12),
                        if (_error != null) ...[
                          DiscoveryNotice(_error!),
                          TextButton(
                            onPressed: () =>
                                _load(more: _items.isNotEmpty && _hasMore),
                            child: const Text('Thử lại'),
                          ),
                        ],
                        if (visible.isEmpty &&
                            _error == null &&
                            _amenitySearch?.error == null &&
                            !(_amenitySearch?.loading ?? false) &&
                            !(_amenitySearch?.loadingMore ?? false) &&
                            _amenities.isEmpty)
                          const VisitorStateCard(
                            icon: Icons.storefront_outlined,
                            title: 'Chưa có địa điểm phù hợp',
                            message:
                                'Thử thay đổi bộ lọc hoặc quay lại sau khi tòa nhà cập nhật POI.',
                          ),
                        for (final (index, poi) in visible.indexed) ...[
                          if (!widget.embedded &&
                              (index == 0 ||
                                  visible[index - 1].floorId != poi.floorId))
                            Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: widget.embedded
                                    ? WayFloTokens.space8
                                    : WayFloTokens.space12,
                              ),
                              child: Text(
                                catalogFloorLabel(
                                  _floors
                                          .where((f) => f.id == poi.floorId)
                                          .firstOrNull
                                          ?.name ??
                                      'Chưa cập nhật tầng',
                                ),
                                style: WayFloTypography.headline,
                              ),
                            ),
                          Container(
                            margin: widget.embedded
                                ? EdgeInsets.zero
                                : const EdgeInsets.only(bottom: 10),
                            decoration: BoxDecoration(
                              color: widget.embedded
                                  ? WayFloTokens.transparent
                                  : WayFloTokens.bgPrimary,
                              borderRadius: widget.embedded
                                  ? null
                                  : BorderRadius.circular(14),
                              border: widget.embedded
                                  ? null
                                  : Border.all(color: WfDashColors.cardBorder),
                            ),
                            clipBehavior: Clip.antiAlias,
                            padding: widget.embedded
                                ? EdgeInsets.zero
                                : const EdgeInsets.symmetric(horizontal: 14),
                            child: FlowPoiRow(
                              key: ValueKey(poi.id),
                              catalog: true,
                              photoHeroTag: _photoHeroTag(poi),
                              floorLabel: widget.embedded
                                  ? catalogFloorLabel(
                                      _floors
                                              .where((f) => f.id == poi.floorId)
                                              .firstOrNull
                                              ?.name ??
                                          'Chưa cập nhật tầng',
                                    )
                                  : null,
                              title: poi.name,
                              subtitle: [
                                _categories
                                    .where((c) => c.id == poi.categoryId)
                                    .firstOrNull
                                    ?.name,
                                if (!widget.embedded)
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
                              logoUrl: poi.metadata.logoUrl,
                              hasPromotion: _promotionPoiIds.contains(poi.id),
                              onTap: () => _open(poi, animatePhoto: true),
                            ),
                          ),
                          if (widget.embedded)
                            const Padding(
                              padding: EdgeInsets.only(
                                left:
                                    WayFloTokens.space40 +
                                    WayFloTokens.space16 +
                                    WayFloTokens.space12,
                              ),
                              child: Divider(
                                height: 1,
                                color: WayFloTokens.borderSubtle,
                              ),
                            ),
                        ],
                        if (_hasMore) ...[
                          const SizedBox(height: 16),
                          if (_moreLoading)
                            const WayFloLoading(label: 'Đang tải thêm…')
                          else
                            AppPrimaryButton(
                              text: 'Xem thêm địa điểm',
                              icon: Icons.expand_more,
                              onPressed: () => _load(more: true),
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
    );
    if (widget.embedded) {
      return catalog;
    }
    return DashVisitorScaffold(
      modern: true,
      background: null,
      backgroundColor: WayFloTokens.transparent,
      appBar: AppBar(
        leading: Navigator.canPop(context) ? const AppBackButton() : null,
        toolbarHeight:
            MediaQuery.textScalerOf(
                  context,
                ).scale(WayFloTypography.title1Size) *
                WayFloTypography.title1.height! *
                2 +
            MediaQuery.textScalerOf(
                  context,
                ).scale(WayFloTypography.subheadlineSize) *
                WayFloTypography.subheadline.height! +
            WayFloTokens.space12,
        backgroundColor: WayFloTokens.transparent,
        foregroundColor: WayFloTokens.brandBlue,
        scrolledUnderElevation: 0,
        centerTitle: false,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Cửa hàng & tiện ích',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: WayFloTypography.title1,
            ),
            Text(widget.building.name, style: WayFloTypography.subheadline),
          ],
        ),
      ),
      body: catalog,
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
