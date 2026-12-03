import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/features/search/data/search_source.dart';

/// The search box of a building's map: from two characters it asks
/// `GET /api/v1/search?buildingId=` (every floor, accents ignored, logged for
/// visitors); below that the map lists the POIs of the floor shown.
class MapSearchController extends ChangeNotifier {
  MapSearchController({required this.buildingId, required SearchSource source})
    : _source = source;

  final String buildingId;
  final SearchSource _source;

  static const debounce = Duration(milliseconds: 350);

  Timer? _debounce;
  CancelToken? _cancel;
  int _generation = 0;
  bool _disposed = false;

  String query = '';
  SearchResult? _result;
  bool loading = false;
  bool loadingMore = false;
  int _amenityPage = 0;
  bool _amenityExhausted = false;
  String? _amenityFloor;
  String? error;

  bool get active => query.trim().length >= 2;
  List<SearchItem> get pois =>
      _result?.items(SearchResultType.poi) ?? const <SearchItem>[];

  /// Restrooms, baby care rooms, info desks, and lifts per floor they stop at.
  List<SearchItem> get _allAmenities =>
      _result?.items(SearchResultType.amenity) ?? const <SearchItem>[];
  List<SearchItem> get amenities => _allAmenities
      .where((item) => _amenityFloor == null || item.floorId == _amenityFloor)
      .toList();
  int get amenityTotal =>
      _amenityFloor == null ? _allAmenityTotal : amenities.length;
  int get _allAmenityTotal =>
      _result?.sections
          .where((s) => s.type == SearchResultType.amenity)
          .fold<int>(0, (sum, s) => sum + s.total) ??
      0;

  void changed(String text) {
    query = text;
    _generation++;
    _debounce?.cancel();
    _cancel?.cancel();
    _result = null;
    _amenityPage = 0;
    _amenityExhausted = false;
    loadingMore = false;
    error = null;
    loading = active;
    _notify();
    if (active) {
      _debounce = Timer(debounce, () => _run(SearchTrigger.typing));
    }
  }

  void submit() {
    if (active) unawaited(_run(SearchTrigger.submit));
  }

  Future<void> retryAmenities() async {
    if (loading || loadingMore) return;
    if (_allAmenities.isNotEmpty && hasMoreAmenities) {
      await loadMoreAmenities();
      await _loadFilteredPages();
    } else {
      await _run(SearchTrigger.submit);
    }
  }

  bool get hasMoreAmenities =>
      !_amenityExhausted && _allAmenities.length < _allAmenityTotal;

  void filterAmenitiesByFloor(String? floorId) {
    _amenityFloor = floorId;
    _notify();
    unawaited(_loadFilteredPages());
  }

  Future<void> _loadFilteredPages() async {
    final generation = _generation;
    while (!_disposed &&
        generation == _generation &&
        _amenityFloor != null &&
        !loading &&
        !loadingMore &&
        hasMoreAmenities &&
        error == null) {
      await loadMoreAmenities();
    }
  }

  Future<void> loadMoreAmenities() async {
    if (!active || loading || loadingMore || !hasMoreAmenities) return;
    final generation = _generation;
    loadingMore = true;
    error = null;
    _notify();
    try {
      final result = await _source.search(
        query.trim(),
        trigger: SearchTrigger.typing,
        buildingId: buildingId,
        types: const [SearchResultType.amenity],
        page: _amenityPage + 1,
        cancelToken: _cancel,
      );
      if (_disposed || generation != _generation) return;
      final merged = <String, SearchItem>{
        for (final item in _allAmenities) item.id: item,
        for (final item in result.items(SearchResultType.amenity))
          item.id: item,
      };
      _amenityExhausted = merged.length == _allAmenities.length;
      _result = SearchResult(
        query: query,
        sections: [
          for (final section in _result!.sections)
            if (section.type == SearchResultType.amenity)
              SearchSection(
                section.type,
                result.section(section.type)?.total ?? section.total,
                merged.values.toList(),
              )
            else
              section,
        ],
      );
      _amenityPage++;
    } catch (e) {
      if (_disposed || generation != _generation) return;
      error = e is AppException
          ? e.message
          : 'Chưa tải được thêm tiện ích. Vui lòng thử lại.';
    } finally {
      if (!_disposed && generation == _generation) {
        loadingMore = false;
        _notify();
      }
    }
  }

  Future<void> _run(SearchTrigger trigger) async {
    _debounce?.cancel();
    final generation = ++_generation;
    _amenityPage = 0;
    _amenityExhausted = false;
    loadingMore = false;
    _cancel?.cancel();
    final cancel = _cancel = CancelToken();
    loading = true;
    error = null;
    _notify();
    try {
      final result = await _source.search(
        query.trim(),
        trigger: trigger,
        buildingId: buildingId,
        types: const [SearchResultType.poi, SearchResultType.amenity],
        cancelToken: cancel,
      );
      if (_disposed || generation != _generation) return;
      _result = result;
      loading = false;
    } catch (e) {
      if (_disposed || generation != _generation) return;
      loading = false;
      error = e is AppException ? e.message : 'Không thể tìm kiếm.';
    }
    _notify();
    if (!_disposed && generation == _generation) {
      await _loadFilteredPages();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    _cancel?.cancel();
    super.dispose();
  }
}
