import 'amenity_kind.dart';
import 'search_models.dart';

/// Presentation grouping only. Endpoints and separate physical locations survive.
class UtilityGroup {
  const UtilityGroup(this.kind, this.items);
  final String kind;
  final List<SearchItem> items;
  String get name => kind == 'KIOSK' ? 'Kiosk' : amenityLabel(kind);
  Set<String> get floorIds =>
      items.map((i) => i.floorId).whereType<String>().toSet();

  static List<UtilityGroup> of(Iterable<SearchItem> items) {
    final groups = <String, Map<String, SearchItem>>{};
    for (final item in items) {
      final kind = item.type == SearchResultType.kiosk
          ? 'KIOSK'
          : item.amenity ?? 'OTHER';
      (groups[kind] ??= {})['${item.type.wire}:${item.id}'] = item;
    }
    final result = [
      for (final entry in groups.entries)
        UtilityGroup(entry.key, List.unmodifiable(entry.value.values)),
    ];
    final order = [...amenityLabels.keys, 'KIOSK'];
    int rank(String kind) {
      final index = order.indexOf(kind);
      return index < 0 ? order.length : index;
    }

    result.sort((a, b) => rank(a.kind).compareTo(rank(b.kind)));
    return result;
  }
}
