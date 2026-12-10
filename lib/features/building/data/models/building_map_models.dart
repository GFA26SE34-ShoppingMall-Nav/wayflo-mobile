import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/features/building/data/models/poi_metadata.dart';
import 'package:wayflo_mobile/features/search/data/amenity_kind.dart';

/// The published map of a building as served to visitors.
class BuildingMap {
  const BuildingMap({
    required this.buildingId,
    required this.floors,
    this.utilityStops = const [],
    this.escalatorTops = const {},
  });

  final List<MapUtilityStop> utilityStops;
  final Set<String> escalatorTops;

  final String buildingId;

  final List<MapFloor> floors;

  factory BuildingMap.fromJson(Map<String, dynamic> json) {
    final floors = json['floors'] is List
        ? (json['floors'] as List)
              .whereType<Map>()
              .map((item) => MapFloor.fromJson(Map<String, dynamic>.from(item)))
              .where((floor) => floor.floorId.isNotEmpty)
              .toList()
        : <MapFloor>[];
    floors.sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
    return BuildingMap(
      buildingId: json['buildingId']?.toString() ?? '',
      floors: List.unmodifiable(floors),
      utilityStops: MapUtilityStop.fromConnectors(json['connectors']),
      escalatorTops: _escalatorTops(json['connectors'], floors),
    );
  }

  static Set<String> _escalatorTops(Object? raw, List<MapFloor> floors) {
    if (raw is! List) return const {};
    final order = {
      for (var i = 0; i < floors.length; i++) floors[i].floorId: i,
    };
    final tops = <String>{}, feet = <String>{};
    for (final connector in raw.whereType<Map>()) {
      if (connector['type']?.toString().toLowerCase() != 'escalator') continue;
      final stops = connector['stops'];
      if (stops is! List) continue;
      final placed = [
        for (final stop in stops.whereType<Map>())
          if (order.containsKey(stop['floorId']?.toString()) &&
              (stop['spaceId']?.toString() ?? '').isNotEmpty)
            (
              level: order[stop['floorId'].toString()]!,
              spaceId: stop['spaceId'].toString(),
            ),
      ]..sort((a, b) => a.level.compareTo(b.level));
      if (placed.length < 2) continue;
      feet.add(placed.first.spaceId);
      tops.addAll(placed.skip(1).map((stop) => stop.spaceId));
    }
    return Set.unmodifiable(tops.difference(feet));
  }
}

/// Published connector stops; coordinates remain in the floor CAD frame.
class MapUtilityStop {
  const MapUtilityStop({
    required this.id,
    required this.floorId,
    required this.kind,
    required this.name,
    required this.x,
    required this.y,
    this.spaceId,
    this.routable = true,
    this.connectorId,
  });
  final String id, floorId, kind, name;
  final String? spaceId;
  final String? connectorId;
  final double x, y;
  final bool routable;

  static List<MapUtilityStop> fromConnectors(Object? raw) {
    if (raw is! List) return const [];
    final result = <MapUtilityStop>[];
    for (final connector in raw.whereType<Map>()) {
      final kind = switch (connector['type']?.toString().toLowerCase()) {
        'elevator' => 'ELEVATOR',
        'stairs' => 'STAIRS',
        'escalator' => 'ESCALATOR',
        _ => null,
      };
      final stops = connector['stops'];
      if (kind == null || stops is! List) continue;
      for (final stop in stops.whereType<Map>()) {
        final id = stop['connectorStopId']?.toString() ?? '';
        final floor = stop['floorId']?.toString() ?? '';
        final x = stop['x'], y = stop['y'];
        if (id.isEmpty ||
            floor.isEmpty ||
            x is! num ||
            y is! num ||
            !x.isFinite ||
            !y.isFinite) {
          continue;
        }
        final display = connector['displayName']?.toString().trim();
        final label = connector['label']?.toString().trim();
        result.add(
          MapUtilityStop(
            id: id,
            floorId: floor,
            kind: kind,
            name: display != null && display.isNotEmpty
                ? display
                : label != null && label.isNotEmpty
                ? label
                : amenityLabel(kind),
            spaceId: stop['spaceId']?.toString(),
            connectorId: connector['connectorId']?.toString(),
            x: x.toDouble(),
            y: y.toDouble(),
            routable: connector['routable'] != false,
          ),
        );
      }
    }
    return result;
  }
}

class MapFloor {
  const MapFloor({
    required this.floorId,
    required this.floorVersionId,
    required this.name,
    required this.number,
    required this.displayOrder,
    this.offsetX = 0,
    this.offsetY = 0,
    this.frameBounds,
  });

  final String floorId;

  /// The published version: key of this floor's structure and caches.
  final String floorVersionId;
  final String name;
  final String number;
  final int displayOrder;

  /// Where the plan sits in the building frame (cadToLocal), metres.
  final double offsetX;
  final double offsetY;

  /// [minX, minY, maxX, maxY] of the plan in its own frame, metres.
  final List<double>? frameBounds;

  String get shortLabel => number.isNotEmpty ? number : name;

  String get title => name.isNotEmpty ? name : 'Tầng $number';

  factory MapFloor.fromJson(Map<String, dynamic> json) {
    final offset = json['cadToLocal'];
    final bounds = json['frameBounds'];
    return MapFloor(
      floorId: json['floorId']?.toString() ?? '',
      floorVersionId: json['floorVersionId']?.toString() ?? '',
      name: json['floorName']?.toString() ?? '',
      number: json['floorNumber']?.toString() ?? '',
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      offsetX: offset is List && offset.length >= 2
          ? (offset[0] as num).toDouble()
          : 0,
      offsetY: offset is List && offset.length >= 2
          ? (offset[1] as num).toDouble()
          : 0,
      frameBounds: bounds is List && bounds.length >= 4
          ? [for (final v in bounds.take(4)) (v as num).toDouble()]
          : null,
    );
  }
}

/// Wall bodies and columns of a floor version, GeoJSON in the plan's frame.
class FloorStructure {
  const FloorStructure({
    required this.floorVersionId,
    required this.solids,
    required this.columns,
    this.openings = const [],
  });

  final String floorVersionId;
  final List<Map<String, dynamic>> solids;
  final List<Map<String, dynamic>> columns;
  final List<Map<String, dynamic>> openings;

  factory FloorStructure.fromJson(Map<String, dynamic> json) {
    return FloorStructure(
      floorVersionId: json['floorVersionId']?.toString() ?? '',
      solids: _features(json['solids']),
      columns: _features(json['columns']),
      openings: _features(json['openings']),
    );
  }

  Map<String, dynamic> toJson() => {
    'floorVersionId': floorVersionId,
    'solids': {'type': 'FeatureCollection', 'features': solids},
    'columns': {'type': 'FeatureCollection', 'features': columns},
    'openings': {'type': 'FeatureCollection', 'features': openings},
  };

  static List<Map<String, dynamic>> _features(Object? collection) {
    if (collection is! Map || collection['features'] is! List) return const [];
    return (collection['features'] as List)
        .whereType<Map>()
        .map((feature) => Map<String, dynamic>.from(feature))
        .toList(growable: false);
  }
}

/// A room of a floor, with its POI if any.
class MapSpace {
  const MapSpace({
    required this.spaceId,
    required this.engineKey,
    required this.floorId,
    required this.geometry,
    required this.anchorX,
    required this.anchorY,
    this.name,
    this.spaceType,
    this.category,
    this.areaM2,
    this.poiId,
    this.poiName,
    this.kioskId,
    this.kioskName,
    this.amenityKind,
    this.amenityName,
    this.amenityNote,
    this.routable = true,
    this.landing,
  });

  final String spaceId;
  final String engineKey;
  final String floorId;
  final String? name;
  final String? spaceType;
  final String? category;
  final double? areaM2;
  final Map<String, dynamic> geometry;

  /// A point inside the room: where its POI is shown.
  final double anchorX;
  final double anchorY;
  final String? poiId;
  final String? poiName;

  final String? kioskId;
  final String? kioskName;

  /// What the room is for visitors (RESTROOM, BABY_CARE...); null when none.
  final String? amenityKind;
  final String? amenityName;
  final String? amenityNote;

  /// False: no way-finding to the room (a staff restroom).
  final bool routable;

  final Map<String, dynamic>? landing;

  bool get hasPoi => poiId != null && (poiName ?? '').isNotEmpty;
  bool get hasKiosk => kioskId != null && (kioskName ?? '').isNotEmpty;

  /// An amenity visitors can be routed to (not a store, not a kiosk).
  bool get isAmenity => amenityKind != null && routable && !hasPoi && !hasKiosk;

  String get title {
    if (hasPoi) return poiName!;
    if (hasKiosk) return kioskName!;
    if (amenityKind != null) {
      return (amenityName ?? '').isNotEmpty
          ? amenityName!
          : amenityLabel(amenityKind!);
    }
    if ((name ?? '').isNotEmpty) return name!;
    return 'Phòng ${engineKey.split(':').last}';
  }

  factory MapSpace.fromJson(Map<String, dynamic> json, String floorId) {
    return MapSpace(
      spaceId: json['spaceId']?.toString() ?? '',
      engineKey: json['engineKey']?.toString() ?? '',
      floorId: floorId,
      name: json['name']?.toString(),
      spaceType: json['spaceType']?.toString(),
      category: json['category']?.toString(),
      areaM2: (json['areaM2'] as num?)?.toDouble(),
      geometry: json['geometry'] is Map
          ? Map<String, dynamic>.from(json['geometry'] as Map)
          : const {},
      anchorX: (json['anchorX'] as num?)?.toDouble() ?? 0,
      anchorY: (json['anchorY'] as num?)?.toDouble() ?? 0,
      poiId: json['poiId']?.toString(),
      poiName: json['poiName']?.toString(),
      kioskId: json['kioskId']?.toString(),
      kioskName: json['kioskName']?.toString(),
      amenityKind: json['amenityKind']?.toString(),
      amenityName: json['amenityName']?.toString(),
      amenityNote: json['amenityNote']?.toString(),
      routable: json['routable'] != false,
      landing: json['landing'] is Map
          ? Map<String, dynamic>.from(json['landing'] as Map)
          : null,
    );
  }
}

class MapKiosk {
  const MapKiosk({required this.kioskId, required this.name, this.note});

  final String kioskId;
  final String name;
  final String? note;

  factory MapKiosk.fromJson(Map<String, dynamic> json) {
    final note = json['note']?.toString().trim();
    return MapKiosk(
      kioskId: json['kioskId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      note: note == null || note.isEmpty ? null : note,
    );
  }
}

/// A POI as a visitor is shown it.
class PoiDetail {
  const PoiDetail({
    required this.poiId,
    required this.name,
    required this.floorId,
    this.description,
    this.logoUrl,
    this.brandId,
    this.categoryName,
    this.floorName,
    this.floorNumber,
    this.googleMapsUrl,
    this.googleRating,
    this.googleReviewCount,
    this.openingHours = const {},
    this.images = const [],
    this.closure,
  });

  final String poiId;
  final String name;
  final String floorId;
  final String? description;
  final String? logoUrl, brandId;
  final List<String> images;
  final String? categoryName;
  final String? floorName;
  final String? floorNumber;
  final String? googleMapsUrl;
  final double? googleRating;
  final int? googleReviewCount;

  /// Day -> periods [["09:00", "22:00"], ...]; keys are the owner's, read by [hoursOn] as English day names or 1-7.
  final Map<String, List<List<String>>> openingHours;

  /// Why visitors cannot be taken there now (a block on it or its room); null when it is open.
  final RouteNotice? closure;

  String get floorTitle {
    if ((floorName ?? '').isNotEmpty) return floorName!;
    if ((floorNumber ?? '').isNotEmpty) return 'Tầng $floorNumber';
    return '';
  }

  factory PoiDetail.fromJson(Map<String, dynamic> json) {
    final hours = <String, List<List<String>>>{};
    final raw = json['openingHours'];
    if (raw is Map) {
      raw.forEach((day, periods) {
        if (periods is! List) return;
        final list = <List<String>>[];
        for (final period in periods) {
          if (period is List && period.length >= 2) {
            list.add([period[0].toString(), period[1].toString()]);
          }
        }
        hours[day.toString()] = list;
      });
    }
    return PoiDetail(
      poiId: json['poiId']?.toString() ?? '',
      name: json['poiName']?.toString() ?? '',
      floorId: json['floorId']?.toString() ?? '',
      description: json['description']?.toString(),
      logoUrl: PoiMetadata.fromJson(json).logoUrl,
      brandId: json['brandId']?.toString(),
      categoryName: json['categoryName']?.toString(),
      floorName: json['floorName']?.toString(),
      floorNumber: json['floorNumber']?.toString(),
      googleMapsUrl: json['googleMapsUrl']?.toString(),
      googleRating: double.tryParse(json['googleRating']?.toString() ?? ''),
      googleReviewCount: num.tryParse(
        json['googleReviewCount']?.toString() ?? '',
      )?.toInt(),
      openingHours: hours,
      images: PoiMetadata.fromJson(json).images,
      closure: json['closure'] is Map
          ? RouteNotice.fromJson(
              Map<String, dynamic>.from(json['closure'] as Map),
            )
          : null,
    );
  }

  static const _dayNames = [
    'mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun', //
  ];

  /// Periods of [weekday], or null when none were given (unknown, not closed).
  List<List<String>>? hoursOn(int weekday) {
    List<List<String>>? every;
    for (final entry in openingHours.entries) {
      final key = entry.key.trim().toLowerCase();
      if (key == 'all' || key == 'daily' || key == 'everyday' || key == '*') {
        every = entry.value;
        continue;
      }
      final index =
          int.tryParse(key) ??
          _dayNames.indexOf(key.length >= 3 ? key.substring(0, 3) : key) + 1;
      if (index == weekday) return entry.value;
    }
    return every;
  }

  bool? isOpenAt(DateTime now) {
    final periods = hoursOn(now.weekday);
    if (periods == null) return null;
    final minutes = now.hour * 60 + now.minute;
    for (final period in periods) {
      final from = _minutes(period[0]);
      final to = _minutes(period[1]);
      if (from == null || to == null) continue;
      // A period past midnight ("18:00"-"02:00") runs into the next day.
      if (to > from
          ? (minutes >= from && minutes < to)
          : (minutes >= from || minutes < to)) {
        return true;
      }
    }
    return false;
  }

  String hoursTextOn(DateTime now) {
    final periods = hoursOn(now.weekday);
    if (periods == null) return '';
    if (periods.isEmpty) return 'Đóng cửa';
    return periods.map((p) => '${p[0]} – ${p[1]}').join(', ');
  }

  static int? _minutes(String value) {
    final parts = value.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    return h == null || m == null ? null : h * 60 + m;
  }
}
