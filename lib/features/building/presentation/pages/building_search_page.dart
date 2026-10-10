import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/personalization/data/models/poi_category_model.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/poi_search_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_events_page.dart';

class BuildingSearchPage extends StatefulWidget {
  const BuildingSearchPage({
    required this.initialBuildings,
    required this.isLoading,
    required this.hasLoadError,
    required this.distanceForBuilding,
    super.key,
    this.categoryLoader,
    this.poiLoader,
  });
  final List<BuildingModel> initialBuildings;
  final bool isLoading, hasLoadError;
  final double? Function(BuildingModel building) distanceForBuilding;
  final Future<List<PoiCategoryModel>> Function()? categoryLoader;
  final PoiSearchLoader? poiLoader;
  @override
  State<BuildingSearchPage> createState() => _BuildingSearchPageState();
}

class _BuildingSearchPageState extends State<BuildingSearchPage> {
  final _text = TextEditingController();
  Timer? _debounce;
  int _generation = 0, _page = 0;
  late List<BuildingModel> _buildings;
  bool _buildingsLoading = false, _buildingsFailed = false;
  String _buildingError = 'Chưa tải được tòa nhà.';
  List<PoiCategoryModel> _categories = [];
  PoiCategoryModel? _category;
  bool _categoriesFailed = false;
  List<VisitorPoi> _pois = [];
  bool _poisLoading = false, _hasMore = false;
  String? _poiError;
  bool get _canSearch => _category != null || _text.text.trim().length >= 2;

  @override
  void initState() {
    super.initState();
    _buildings = List.of(widget.initialBuildings);
    _buildingsLoading = widget.isLoading && _buildings.isEmpty;
    _buildingsFailed = widget.hasLoadError && _buildings.isEmpty;
    if (_buildingsLoading && !_buildingsFailed) unawaited(_loadBuildings());
    unawaited(_loadCategories());
  }

  @override
  void dispose() {
    _generation++;
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  Future<void> _loadBuildings() async {
    setState(() {
      _buildingsLoading = true;
      _buildingsFailed = false;
    });
    try {
      final items = await AppDependencies.buildingRemoteDataSource
          .getBuildings();
      if (!mounted) return;
      setState(() {
        _buildings = items;
        _buildingsLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _buildingsLoading = false;
        _buildingsFailed = true;
        _buildingError = error is AppException
            ? error.message
            : 'Không thể tải tòa nhà. Vui lòng thử lại.';
      });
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

  void _changed() {
    _generation++;
    _debounce?.cancel();
    setState(() {
      _pois = [];
      _poiError = null;
      _hasMore = false;
      _page = 0;
      _poisLoading = _canSearch;
    });
    if (_canSearch) {
      _debounce = Timer(const Duration(milliseconds: 350), _search);
    }
  }

  Future<void> _search({bool next = false}) async {
    _debounce?.cancel();
    if (!_canSearch) return;
    final generation = ++_generation;
    final query = _text.text.trim();
    final categoryId = _category?.categoryId;
    final page = next ? _page + 1 : 0;
    setState(() {
      _poisLoading = true;
      _poiError = null;
    });
    try {
      final result = widget.poiLoader != null
          ? await widget.poiLoader!(query, page)
          : await VisitorPoiSource(
              AppDependencies.dioClient.dio,
            ).search(query, page, categoryId: categoryId);
      if (!mounted || generation != _generation) return;
      setState(() {
        final items = [if (next) ..._pois, ...result.items];
        _pois = {for (final poi in items) poi.id: poi}.values.toList();
        _page = page;
        _hasMore = result.hasMore;
        _poisLoading = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _poisLoading = false;
        _poiError = error is AppException
            ? error.message
            : 'Không thể tải cửa hàng, tiện ích. Vui lòng thử lại.';
      });
    }
  }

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

  List<BuildingModel> get _buildingResults {
    final query = _normalize(_text.text);
    if (query.isEmpty || _category != null) return [];
    final seen = <String>{};
    return _buildings.where((building) {
      final name = _normalize(building.name),
          address = _normalize(building.address);
      return (name.contains(query) || address.contains(query)) &&
          seen.add('$name|$address');
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final buildings = _buildingResults;
    final query = _normalize(_text.text);
    final events = query.isEmpty || _category != null
        ? <VisitorEvent>[]
        : visitorDemoEvents
              .where(
                (event) => _normalize(
                  '${event.title} ${event.building} ${event.location}',
                ).contains(query),
              )
              .toList();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  const SizedBox(width: 4),
                  const Expanded(
                    child: Text(
                      'Tìm địa điểm',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _text,
                onChanged: (_) => _changed(),
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  hintText: 'Tòa nhà, POI, sự kiện…',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primary,
                  ),
                  suffixIcon: _text.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Xóa tìm kiếm',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _text.clear();
                            _changed();
                          },
                        ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _chip('Tất cả', null),
                  for (final category in _categories)
                    _chip(category.name, category),
                  if (_categoriesFailed)
                    TextButton.icon(
                      onPressed: _loadCategories,
                      icon: const Icon(Icons.refresh, size: 16),
                      label: const Text('Danh mục'),
                    ),
                ],
              ),
            ),
            if (_poisLoading || _buildingsLoading)
              const LinearProgressIndicator(minHeight: 2),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                children: [
                  if (_text.text.trim().isEmpty && _category == null)
                    const VisitorStateCard(
                      icon: Icons.travel_explore_rounded,
                      title: 'Tìm một nơi bạn muốn đến',
                      message:
                          'Nhập tên tòa nhà, cửa hàng, tiện ích hoặc sự kiện.',
                    ),
                  if (buildings.isNotEmpty) ...[
                    _section('Tòa nhà', buildings.length),
                    for (final building in buildings) _buildingTile(building),
                    const SizedBox(height: 16),
                  ],
                  if (_buildingsFailed && _category == null)
                    VisitorStateCard(
                      icon: Icons.cloud_off_rounded,
                      title: 'Chưa tải được tòa nhà',
                      message: _buildingError,
                      action: 'Thử lại',
                      onAction: _loadBuildings,
                    ),
                  if (_pois.isNotEmpty) ...[
                    _section('Cửa hàng & tiện ích', _pois.length),
                    for (final poi in _pois)
                      VisitorPlaceTile(
                        title: poi.name,
                        subtitle: poi.locationLabel,
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => VisitorPoiDetailPage(poi: poi),
                            ),
                          );
                        },
                      ),
                  ],
                  if (events.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _section('Sự kiện', events.length),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Dữ liệu mẫu · Chưa kết nối API sự kiện',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    for (final event in events)
                      VisitorPlaceTile(
                        title: event.title,
                        subtitle: '${event.building} · ${event.schedule}',
                        icon: Icons.event_outlined,
                        onTap: () {
                          FocusScope.of(context).unfocus();
                          showVisitorEventDetails(context, event);
                        },
                      ),
                  ],
                  if (_poiError != null)
                    VisitorStateCard(
                      icon: Icons.wifi_off_rounded,
                      title: 'Chưa tải được cửa hàng, tiện ích',
                      message: _poiError!,
                      action: 'Thử lại',
                      onAction: () => _search(next: _pois.isNotEmpty),
                    ),
                  if (_hasMore && !_poisLoading && _poiError == null)
                    TextButton(
                      onPressed: () => _search(next: true),
                      child: const Text('Xem thêm địa điểm'),
                    ),
                  if (!_poisLoading &&
                      !_buildingsLoading &&
                      _canSearch &&
                      buildings.isEmpty &&
                      events.isEmpty &&
                      _pois.isEmpty &&
                      _poiError == null &&
                      !_buildingsFailed)
                    const VisitorStateCard(
                      icon: Icons.search_off_rounded,
                      title: 'Chưa tìm thấy địa điểm',
                      message: 'Thử từ khóa khác hoặc chọn Tất cả.',
                    ),
                  if (_text.text.trim().length == 1 && _category == null)
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: Text(
                        'Nhập thêm ký tự để tìm cửa hàng và tiện ích.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, PoiCategoryModel? category) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: _category?.categoryId == category?.categoryId,
      onSelected: (_) {
        setState(() => _category = category);
        _changed();
      },
    ),
  );

  Widget _section(String title, int count) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
        ),
        Text(
          '$count',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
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
    return VisitorPlaceTile(
      title: building.name,
      subtitle: subtitle,
      icon: Icons.apartment_rounded,
      onTap: () {
        FocusScope.of(context).unfocus();
        Navigator.of(context).pop(building);
      },
    );
  }
}
