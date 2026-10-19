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
  });
  final BuildingModel building;
  final bool staff;
  final BuildingPoiSource? source;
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
  @override
  void initState() {
    super.initState();
    _load();
    _options();
  }

  @override
  void dispose() {
    _generation++;
    _debounce?.cancel();
    _text.dispose();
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
    _generation++;
    _debounce?.cancel();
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
          child: Text(option.name),
        ),
    ],
    onSelected: (value) {
      _debounce?.cancel();
      onChanged(value.isEmpty ? null : value);
      _load();
    },
    child: Container(
      constraints: const BoxConstraints(minHeight: 44, maxWidth: 230),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: selected == null
            ? WfDashColors.cardBackground
            : WfDashColors.tint50,
        borderRadius: WfDashRadius.all,
        border: Border.all(
          color: selected == null
              ? WfDashColors.cardBorder
              : WfDashColors.primary,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              options.where((o) => o.id == selected).firstOrNull?.name ?? label,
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

  @override
  Widget build(BuildContext context) => DashVisitorScaffold(
    modern: true,
    background: 'app-soft-blue-portrait.png',
    appBar: AppBar(title: const Text('Cửa hàng & tiện ích')),
    body: RefreshIndicator(
      onRefresh: () => _load(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            widget.building.name,
            style: const MapText.button(color: WfDashColors.textSecondary),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _text,
            onChanged: (_) => _search(),
            onSubmitted: (_) {
              _debounce?.cancel();
              _load();
            },
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: 'Tìm cửa hàng, dịch vụ…',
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _filter(
                'Tầng',
                _floor,
                _floors,
                (v) => setState(() => _floor = v),
              ),
              _filter(
                'Danh mục',
                _category,
                _categories,
                (v) => setState(() => _category = v),
              ),
              if (widget.staff)
                _filter('Trạng thái', _status, const [
                  PoiOption('VISIBLE', 'Đang hiển thị'),
                  PoiOption('HIDDEN', 'Đã ẩn'),
                  PoiOption('PENDING_REVIEW', 'Chờ xét duyệt'),
                ], (v) => setState(() => _status = v)),
            ],
          ),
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
            StaffNotice('$_optionsError Danh sách POI vẫn tải độc lập.'),
            TextButton(
              onPressed: _options,
              child: const Text('Tải lại tên tầng / danh mục'),
            ),
          ],
          if (_loading)
            const FlowListSkeleton()
          else ...[
            Text('$_total địa điểm', style: const MapText.button()),
            const SizedBox(height: 12),
            if (_error != null) ...[
              StaffNotice(_error!, error: true),
              TextButton(
                onPressed: () => _load(more: _items.isNotEmpty && _hasMore),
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
            for (final poi in _visibleItems)
              FlowPoiRow(
                title: poi.name,
                subtitle: [
                  _categories
                      .where((c) => c.id == poi.categoryId)
                      .firstOrNull
                      ?.name,
                  poiLocation(poi, _floors),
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
            if (_hasMore) ...[
              const SizedBox(height: 16),
              AppPrimaryButton(
                text: _moreLoading ? 'Đang tải…' : 'Xem thêm địa điểm',
                icon: Icons.expand_more,
                onPressed: _moreLoading ? null : () => _load(more: true),
              ),
            ],
          ],
        ],
      ),
    ),
  );
  List<BuildingPoi> get _visibleItems => _items;
}
