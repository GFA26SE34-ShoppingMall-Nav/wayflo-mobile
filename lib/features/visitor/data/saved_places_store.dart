import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'visitor_poi_source.dart';

/// Device-only bookmarks. These are not advertised as account/cloud sync.
class SavedPlacesStore {
  static const buildingKey = 'wayflo_saved_map_buildings';
  static const poiKey = 'wayflo_saved_pois_v1';

  Future<List<VisitorPoi>> readPois() async {
    final prefs = await SharedPreferences.getInstance();
    final items = <VisitorPoi>[];
    for (final raw in prefs.getStringList(poiKey) ?? <String>[]) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final poi = VisitorPoi.fromJson(decoded);
          if (poi.id.isNotEmpty && poi.name.isNotEmpty) items.add(poi);
        }
      } on FormatException {
        // A malformed bookmark must not hide the remaining saved places.
      }
    }
    return items;
  }

  Future<void> setPoi(VisitorPoi poi, bool saved) async {
    final items = await readPois();
    items.removeWhere((item) => item.id == poi.id);
    if (saved) items.add(poi);
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setStringList(
      poiKey,
      items.map((item) => jsonEncode(item.toJson())).toList(),
    )) {
      throw StateError('Cannot save bookmark');
    }
  }
}
