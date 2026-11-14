import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';
import 'package:wayflo_mobile/features/search/presentation/search_discovery_ui.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/widgets/reference_ui.dart';
import '../data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/data/search_source.dart';
import 'visitor_poi_detail_page.dart';
import 'visitor_widgets.dart';

typedef PoiSearchLoader =
    Future<VisitorPoiPage> Function(String query, int page);

class PoiSearchPage extends StatefulWidget {
  const PoiSearchPage({
    super.key,
    this.loader,
    this.initialQuery = '',
    this.categoryId,
    this.categoryName,
    this.showHeader = true,
  });
  final PoiSearchLoader? loader;
  final String initialQuery;
  final String? categoryId, categoryName;
  final bool showHeader;
  @override
  State<PoiSearchPage> createState() => _PoiSearchPageState();
}

class _PoiSearchPageState extends State<PoiSearchPage> {
  late final TextEditingController _text;
  late final PoiSearchLoader _loader;
  Timer? _debounce;
  int _generation = 0, _page = 0;
  bool _loading = false, _more = false;
  String? _error;
  List<VisitorPoi> _items = [];
  String? _searchId;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.initialQuery);
    _loader =
        widget.loader ??
        (query, page) => VisitorPoiSource(
          AppDependencies.dioClient.dio,
        ).search(query, page, categoryId: widget.categoryId);
    if (_canSearch) unawaited(_search());
  }

  @override
  void dispose() {
    _generation++;
    _debounce?.cancel();
    _text.dispose();
    super.dispose();
  }

  void _changed(String value) {
    _debounce?.cancel();
    _generation++;
    setState(() {
      _items = [];
      _error = null;
      _more = false;
      _loading = _canSearch;
    });
    if (_canSearch) {
      _debounce = Timer(const Duration(milliseconds: 350), _search);
    }
  }

  Future<void> _search({bool next = false}) async {
    _debounce?.cancel();
    final query = _text.text.trim();
    if (!_canSearch) return;
    final request = ++_generation;
    final page = next ? _page + 1 : 0;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await _loader(query, page);
      if (!mounted || request != _generation) return;
      setState(() {
        final all = [if (next) ..._items, ...result.items];
        _items = {for (final item in all) item.id: item}.values.toList();
        _page = page;
        if (!next) _searchId = result.searchId;
        _more = result.hasMore;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || request != _generation) return;
      setState(() {
        _loading = false;
        _error = error is AppException
            ? error.message
            : 'Không thể tìm địa điểm. Vui lòng thử lại.';
      });
    }
  }

  void _suggest(String query) {
    _text.text = query;
    _changed(query);
  }

  bool get _canSearch =>
      widget.categoryId != null || _text.text.trim().length >= 2;

  @override
  Widget build(BuildContext context) => widget.showHeader
      ? BuildingSkyBackground(
          child: DashVisitorScaffold(
            background: null,
            backgroundColor: WayFloTokens.transparent,
            appBar: AppBar(
              leading: Navigator.canPop(context) ? const AppBackButton() : null,
              toolbarHeight: 76,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tìm địa điểm',
                    style: WayFloTypography.title1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Cửa hàng và tiện ích',
                    style: WayFloTypography.body.copyWith(
                      color: WfDashColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            body: _buildContent(context),
          ),
        )
      : _buildContent(context);

  Widget _buildContent(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: DiscoverySearchField(
          controller: _text,
          hint: widget.categoryName == null
              ? 'Tên cửa hàng, tiện ích…'
              : 'Tìm trong ${widget.categoryName}',
          onChanged: _changed,
          onSubmitted: (_) => _search(),
          onClear: _text.text.isEmpty
              ? null
              : () {
                  _text.clear();
                  _changed('');
                },
        ),
      ),
      const SizedBox(height: 16),
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            for (final entry in const [
              ('Cà phê', Icons.local_cafe_outlined),
              ('Nhà hàng', Icons.restaurant_outlined),
              ('Siêu thị', Icons.shopping_cart_outlined),
            ])
              ReferenceChip(
                label: entry.$1,
                icon: entry.$2,
                selected: _text.text.toLowerCase() == entry.$1.toLowerCase(),
                solid: true,
                onTap: () => _suggest(entry.$1),
              ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      if (_loading) const WayFloLoading(label: 'Đang tìm địa điểm…'),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          children: [
            if (!_canSearch) ...[
              const VisitorStateCard(
                icon: Icons.travel_explore_rounded,
                title: 'Bạn muốn tìm gì?',
                message:
                    'Nhập ít nhất 2 ký tự để tìm địa điểm trên nhiều tòa nhà. Tìm tên tòa nhà tại ô tìm kiếm trên bản đồ.',
              ),
              const SizedBox(height: 20),
              const Text('Gợi ý từ khóa', style: WayFloTypography.button),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final label in ['Cà phê', 'Nhà hàng', 'Siêu thị'])
                    ActionChip(
                      label: Text(label),
                      onPressed: () => _suggest(label),
                    ),
                ],
              ),
            ] else ...[
              if (_items.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    '${_items.length} địa điểm${_more ? ' · Còn kết quả' : ''}',
                    style: WayFloTypography.title1.copyWith(
                      color: WfDashColors.text,
                    ),
                  ),
                ),
              for (final poi in _items)
                VisitorPlaceTile(
                  title: poi.name,
                  imageUrl: poi.metadata.images.firstOrNull,
                  subtitle: poi.locationLabel,
                  onTap: () {
                    FocusScope.of(context).unfocus();
                    final searchId = _searchId;
                    if (searchId != null) {
                      unawaited(
                        ApiSearchSource(
                          AppDependencies.dioClient.dio,
                        ).select(searchId, SearchResultType.poi, poi.id),
                      );
                    }
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => VisitorPoiDetailPage(poi: poi),
                      ),
                    );
                  },
                ),
              if (_error != null)
                VisitorStateCard(
                  icon: Icons.wifi_off_rounded,
                  title: 'Chưa tải được địa điểm',
                  message: _error!,
                  action: 'Thử lại',
                  onAction: () => _search(next: _items.isNotEmpty),
                ),
              if (!_loading && _error == null && _items.isEmpty)
                const VisitorStateCard(
                  icon: Icons.search_off_rounded,
                  title: 'Chưa tìm thấy địa điểm',
                  message: 'Thử tên ngắn hơn hoặc một từ khóa khác.',
                ),
              if (_more && !_loading && _error == null)
                FilledButton.icon(
                  onPressed: () => _search(next: true),
                  icon: const Icon(Icons.arrow_forward_rounded),
                  iconAlignment: IconAlignment.end,
                  label: const Text('Xem thêm địa điểm'),
                ),
            ],
          ],
        ),
      ),
    ],
  );
}
