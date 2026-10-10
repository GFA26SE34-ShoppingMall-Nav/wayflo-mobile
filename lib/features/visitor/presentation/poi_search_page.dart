import 'dart:async';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import '../data/visitor_poi_source.dart';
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
      ? VisitorPage(
          title: 'Tìm địa điểm',
          subtitle: 'Cửa hàng và tiện ích trong các tòa nhà',
          child: _buildContent(context),
        )
      : _buildContent(context);

  Widget _buildContent(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: TextField(
          controller: _text,
          onChanged: _changed,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
          decoration: InputDecoration(
            hintText: widget.categoryName == null
                ? 'Tên cửa hàng, tiện ích…'
                : 'Tìm trong ${widget.categoryName}',
            prefixIcon: const Icon(
              Icons.search_rounded,
              color: AppColors.primary,
            ),
            suffixIcon: _text.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Xóa tìm kiếm',
                    onPressed: () {
                      _text.clear();
                      _changed('');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
            fillColor: Colors.white,
          ),
        ),
      ),
      const SizedBox(height: 12),
      if (_loading) const LinearProgressIndicator(minHeight: 2),
      Expanded(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
              const Text(
                'Gợi ý từ khóa',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final label in [
                    'Cà phê',
                    'Nhà hàng',
                    'Siêu thị',
                    'Nhà vệ sinh',
                  ])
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
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              for (final poi in _items)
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
                TextButton(
                  onPressed: () => _search(next: true),
                  child: const Text('Xem thêm địa điểm'),
                ),
            ],
          ],
        ),
      ),
    ],
  );
}
