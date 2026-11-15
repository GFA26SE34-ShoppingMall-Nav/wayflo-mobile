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
  String? error;

  bool get active => query.trim().length >= 2;
  List<SearchItem> get pois =>
      _result?.items(SearchResultType.poi) ?? const <SearchItem>[];

  /// Restrooms, baby care rooms, info desks, and lifts per floor they stop at.
  List<SearchItem> get amenities =>
      _result?.items(SearchResultType.amenity) ?? const <SearchItem>[];

  void changed(String text) {
    query = text;
    _generation++;
    _debounce?.cancel();
    _cancel?.cancel();
    _result = null;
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

  /// Tells the server the visitor picked [item] from the search shown.
  void picked(SearchItem item) {
    final searchId = _result?.searchId;
    if (searchId != null) {
      unawaited(_source.select(searchId, item.type, item.id));
    }
  }

  Future<void> _run(SearchTrigger trigger) async {
    _debounce?.cancel();
    final generation = ++_generation;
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
