import 'package:wayflo_mobile/features/search/data/search_models.dart';
import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_map_remote_data_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/building/presentation/map3d/indoor_geojson.dart';
import 'package:wayflo_mobile/features/blocks/data/models/block_models.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

enum Building3DStatus { loading, ready, unavailable, error }

enum PoiDetailStatus { idle, loading, ready, error }

/// State of one building's 3D view: floors, shown floor, selection.
class Building3DController extends ChangeNotifier {
  Building3DController({
    required this.buildingId,
    required this.anchor,
    required BuildingMapRemoteDataSource dataSource,
    this.loadMapBlocks,
    this.viewSource,
  }) : _dataSource = dataSource;

  final String buildingId;
  final ViewSource? viewSource;
  ViewSource _poiSource = ViewSource.map;

  /// Where the building sits, centred on its floors once known.
  GeoAnchor anchor;
  final BuildingMapRemoteDataSource _dataSource;
  final Future<MapBlocks> Function(String buildingId)? loadMapBlocks;

  Building3DStatus status = Building3DStatus.loading;
  String? errorMessage;
  List<MapFloor> floors = const [];

  /// The floor shown alone; null is the whole building.
  String? selectedFloorId;
  String? selectedSpaceId;
  String query = '';

  MapBlocks? mapBlocks;
  Timer? _blockTimer;
  Future<String?>? _blockRequest;

  Future<String?> refreshMapBlocks() async {
    final source = loadMapBlocks;
    if (_disposed || source == null) return null;
    final pending = _blockRequest;
    if (pending != null) return pending;
    final generation = _loadGeneration;
    final request = () async {
      try {
        final snapshot = await source(buildingId);
        if (_disposed || generation != _loadGeneration) return null;
        if (mapBlocks?.version != snapshot.version) {
          mapBlocks = snapshot;
          _notify();
        }
        return snapshot.version;
      } on Object {
        return null;
      }
    }();
    _blockRequest = request;
    try {
      return await request;
    } finally {
      if (identical(_blockRequest, request)) _blockRequest = null;
    }
  }

  List<Map<String, dynamic>> get ownerBlocks {
    final blocks = mapBlocks?.blocks;
    if (blocks == null) return const [];
    final result = <Map<String, dynamic>>[];
    for (final b in blocks) {
      if (b.phase != BlockPhase.inForce) continue;
      if (b.floorId != null) {
        final floor = floors.where((f) => f.floorId == b.floorId).firstOrNull;
        if (floor == null ||
            (b.floorVersionId != null &&
                b.floorVersionId != floor.floorVersionId)) {
          continue;
        }
      }
      result.add({
        'blockId': b.blockId,
        'targetType': b.target.code,
        'targetId': b.targetId,
        'floorId': b.floorId,
        'reasonCode': b.reason.code,
        'zone': b.zone,
        'line': b.line,
        'x': b.x,
        'y': b.y,
        'stops': [
          for (final stop in b.stops)
            {'floorId': stop.floorId, 'x': stop.x, 'y': stop.y},
        ],
      });
    }
    return result;
  }

  List<MapUtilityStop> _utilityStops = const [];
  List<Map<String, dynamic>> get elevatorRouteStops => [
    for (final stop in _utilityStops)
      if (stop.kind == 'ELEVATOR' && stop.routable && stop.connectorId != null)
        for (final floor in floors.where((f) => f.floorId == stop.floorId))
          {
            'connectorId': stop.connectorId,
            'floorId': stop.floorId,
            'spaceId': stop.spaceId,
            'point': [stop.x + floor.offsetX, stop.y + floor.offsetY],
          },
  ];
  Set<String> _escalatorTops = const {};

  List<SearchItem> get utilityItems => [
    for (final floor in floors)
      for (final space in _spaces[floor.floorId] ?? const <MapSpace>[])
        if ((space.isAmenity || space.hasKiosk) &&
            !_utilityStops.any(
              (stop) =>
                  stop.spaceId == space.spaceId &&
                  stop.kind == space.amenityKind,
            ))
          SearchItem(
            type: space.hasKiosk
                ? SearchResultType.kiosk
                : SearchResultType.amenity,
            id: space.kioskId ?? space.spaceId,
            name: space.title,
            buildingId: buildingId,
            floorId: floor.floorId,
            floorName: floor.title,
            spaceId: space.spaceId,
            amenity: space.amenityKind,
            note: space.hasKiosk
                ? kiosks[space.kioskId]?.note
                : space.amenityNote,
          ),
    for (final stop in _utilityStops)
      if (floors.any((f) => f.floorId == stop.floorId))
        SearchItem(
          type: SearchResultType.amenity,
          id: stop.id,
          name: stop.name,
          buildingId: buildingId,
          floorId: stop.floorId,
          floorName: floors.firstWhere((f) => f.floorId == stop.floorId).title,
          spaceId: stop.spaceId,
          amenity: stop.kind,
          connectorStopId: stop.id,
          routable: stop.routable,
        ),
  ];

  /// No inferred coordinates: pin only a known published stop or room anchor.
  Map<String, dynamic>? utilityPin(SearchItem item) {
    final floor = floors.where((f) => f.floorId == item.floorId).firstOrNull;
    if (floor == null) return null;
    final stop = _utilityStops
        .where((s) => s.id == item.connectorStopId)
        .firstOrNull;
    final space = spaceById(item.spaceId);
    if (stop == null && space == null) return null;
    return {
      'id': '${item.type.wire}:${item.id}',
      'floorId': floor.floorId,
      'kind': item.type == SearchResultType.kiosk ? 'KIOSK' : item.amenity,
      'x': (stop?.x ?? space!.anchorX) + floor.offsetX,
      'y': (stop?.y ?? space!.anchorY) + floor.offsetY,
    };
  }

  final _spaces = <String, List<MapSpace>>{};
  final _structures = <String, FloorStructure>{};
  Map<String, String> _poiColors = const {};
  Map<String, String> _poiLogoUrls = const {};
  Map<String, String> _poiBrands = const {};
  Map<String, String> _poiPhotos = const {};

  String? get logoFloorId => selectedFloorId ?? floors.firstOrNull?.floorId;

  Map<String, ({String? url, String? brandId, String? photo})>
  get visiblePoiLogos => {
    for (final space in _spaces[logoFloorId] ?? const <MapSpace>[])
      if (space.poiId case final id?)
        if (_poiLogoUrls.containsKey(id) ||
            _poiBrands.containsKey(id) ||
            _poiPhotos.containsKey(id))
          id: (
            url: _poiLogoUrls[id],
            brandId: _poiBrands[id],
            photo: _poiPhotos[id],
          ),
  };

  ({String? url, String? brandId}) poiBrand(String poiId) =>
      (url: _poiLogoUrls[poiId], brandId: _poiBrands[poiId]);

  Future<String?> getBrandLogo(String brandId) =>
      _dataSource.getBrandLogo(brandId);

  Future<void> _loadPoiPaint(int generation) async {
    try {
      final paint = await _dataSource.getPoiPaint(buildingId);
      if (!_disposed && generation == _loadGeneration) {
        _poiColors = paint.colors;
        _poiLogoUrls = paint.logos;
        _poiBrands = paint.brands;
        _poiPhotos = paint.photos;
        _geoCache = null;
        _ownerModelsCache = null;
        if (status == Building3DStatus.ready) _notify();
      }
    } catch (_) {
      // A missing category API must not hide an otherwise valid published map.
    }
  }

  /// Bumped to fit the camera to the drawing again.
  int fitCount = 0;

  bool view2D = false;

  /// Incremented to toggle the WebGL camera tour for the active route.
  int routeTourSignal = 0;
  bool routeTouring = false;

  void setView2D(bool value) {
    if (view2D == value) return;
    view2D = value;
    if (value && routeTouring) {
      routeTourSignal++;
      routeTouring = false;
    }
    fitCount++;
    _notify();
  }

  Future<void> toggleRouteTour() async {
    if (route == null || view2D) return;
    // The walkthrough needs all route floors mounted in the 3D scene.
    if (!routeTouring && selectedFloorId != null) await selectFloor(null);
    routeTourSignal++;
    _notify();
  }

  void setRouteTouring(bool value) {
    if (routeTouring == value) return;
    routeTouring = value;
    _notify();
  }

  /// Bumped with [focusTarget] to fly the camera to a room.
  int focusCount = 0;
  List<double>? focusTarget;
  double focusZoom = _roomZoom;

  /// Bearing to face when flying to [focusTarget]; null keeps the current one.
  double? focusBearing;

  /// Bumped when the view buttons turn or tilt the map.
  int cameraCount = 0;
  double cameraRotate = 0;
  double cameraTilt = 0;
  bool cameraNorth = false;

  void rotateBy(double degrees) {
    cameraRotate = degrees;
    cameraTilt = 0;
    cameraNorth = false;
    cameraCount++;
    _notify();
  }

  void tiltBy(double degrees) {
    cameraRotate = 0;
    cameraTilt = degrees;
    cameraNorth = false;
    cameraCount++;
    _notify();
  }

  void faceNorth() {
    cameraRotate = 0;
    cameraTilt = 0;
    cameraNorth = true;
    cameraCount++;
    _notify();
  }

  static const _roomZoom = 20.5;
  static const _legZoom = 20.0;

  /// The open POI and what the backend said about it.
  String? detailPoiId;
  PoiDetail? poiDetail;
  PoiDetailStatus poiDetailStatus = PoiDetailStatus.idle;
  String? poiDetailError;

  /// The route on the map; while set, one floor is shown at a time.
  RouteResult? route;

  Map<String, MapKiosk> kiosks = const {};

  bool _disposed = false;
  int _generation = 0;
  int _loadGeneration = 0;

  Future<void> _loadKiosks(int generation) async {
    try {
      final found = await _dataSource.getKiosks(buildingId);
      if (!_disposed && generation == _loadGeneration) {
        kiosks = found;
        _notify();
      }
    } on Object {
      // Kiosk notes are optional; the map spaces already include kiosk markers.
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _blockTimer?.cancel();
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    final generation = ++_generation;
    final loadGeneration = ++_loadGeneration;
    _blockTimer?.cancel();
    _blockRequest = null;
    status = Building3DStatus.loading;
    errorMessage = null;
    _notify();
    try {
      final map = await _dataSource.getMap(buildingId, source: viewSource);
      if (generation != _generation) return;
      floors = map.floors;
      _utilityStops = map.utilityStops;
      _escalatorTops = map.escalatorTops;
      anchor = anchor.centredOn(floors);
      _geoCache = null;
      _ownerModelsCache = null;
      if (floors.isEmpty) {
        status = Building3DStatus.unavailable;
        _notify();
        return;
      }
      final mapFloors = floors;
      final rooms = Future.wait(
        mapFloors.map((floor) => _dataSource.getSpaces(buildingId, floor)),
      );
      // Fetch rooms and walls together before starting optional metadata requests.
      await Future.wait([rooms, _loadStructures(_shownFloors)]);
      if (generation != _generation) return;
      final loaded = await rooms;
      for (var i = 0; i < mapFloors.length; i++) {
        _spaces[mapFloors[i].floorId] = loaded[i];
      }
      _ownerModelsCache = null;
      status = Building3DStatus.ready;
      fitCount++;
      unawaited(_loadPoiPaint(loadGeneration));
      unawaited(_loadKiosks(loadGeneration));
      if (loadMapBlocks != null) {
        unawaited(refreshMapBlocks());
        _blockTimer = Timer.periodic(const Duration(seconds: 30), (_) {
          if (route == null) unawaited(refreshMapBlocks());
        });
      }
    } on AppException catch (error) {
      if (generation != _generation) return;
      status = Building3DStatus.error;
      errorMessage = error.message;
    } on Object {
      if (generation != _generation) return;
      status = Building3DStatus.error;
      errorMessage = 'Không thể tải bản đồ tòa nhà.';
    }
    _notify();
  }

  Future<void> _loadStructures(List<MapFloor> shown) async {
    final missing = shown
        .where((floor) => !_structures.containsKey(floor.floorId))
        .toList();
    final loaded = await Future.wait(
      missing.map((floor) => _dataSource.getStructure(buildingId, floor)),
    );
    for (var i = 0; i < missing.length; i++) {
      _structures[missing[i].floorId] = loaded[i];
    }
    if (missing.isNotEmpty) _ownerModelsCache = null;
  }

  List<MapFloor> get _shownFloors => selectedFloorId == null
      ? floors
      : floors.where((floor) => floor.floorId == selectedFloorId).toList();

  MapFloor? get selectedFloor => selectedFloorId == null
      ? null
      : floors.where((f) => f.floorId == selectedFloorId).firstOrNull;

  Future<void> selectFloor(String? floorId, {bool fit = true}) async {
    floorId = route?.singleFloorId ?? floorId;
    if (floorId == selectedFloorId) return;
    final generation = ++_generation;
    selectedFloorId = floorId;
    if (selectedSpaceId != null && floorId != null) {
      final inFloor = _spaces[floorId]?.any(
        (s) => s.spaceId == selectedSpaceId,
      );
      if (inFloor != true) selectedSpaceId = null;
    }
    if (_shownFloors.every((floor) => _structures.containsKey(floor.floorId))) {
      if (fit) fitCount++;
      _notify();
      return;
    }
    _notify();
    try {
      await _loadStructures(_shownFloors);
    } on AppException catch (error) {
      if (generation != _generation) return;
      errorMessage = error.message;
    } on Object {
      if (generation != _generation) return;
      errorMessage = 'Không thể tải bản đồ tòa nhà.';
    }
    if (generation != _generation) return;
    if (fit) fitCount++;
    _notify();
  }

  List<MapSpace> get pois {
    final needle = query.trim().toLowerCase();
    final result = <MapSpace>[];
    for (final floor in floors) {
      if (selectedFloorId != null && floor.floorId != selectedFloorId) continue;
      for (final space in _spaces[floor.floorId] ?? const <MapSpace>[]) {
        if (!space.hasPoi && !space.hasKiosk) continue;
        if (needle.isNotEmpty && !space.title.toLowerCase().contains(needle)) {
          continue;
        }
        result.add(space);
      }
    }
    return result;
  }

  MapSpace? get selectedSpace => spaceById(selectedSpaceId);

  /// Floors stack this many metres apart in floor order, as on the web.
  static const double _floorGapM = 4.0;

  /// Local-metre geometry for the bundled Owner Three.js renderer.
  /// No credentials or API URLs enter the WebView.
  List<Map<String, dynamic>>? _ownerModelsCache;
  List<Map<String, dynamic>> get ownerFloorModels => _ownerModelsCache ??= [
    for (var i = 0; i < floors.length; i++)
      if (_structures.containsKey(floors[i].floorId))
        {
          'floorId': floors[i].floorId,
          'label': floors[i].shortLabel,
          'elevation': i * _floorGapM,
          'bounds': floors[i].frameBounds,
          'offset': [floors[i].offsetX, floors[i].offsetY],
          'structure': _structures[floors[i].floorId]!.toJson(),
          'spaces': [
            for (final s in _spaces[floors[i].floorId] ?? <MapSpace>[])
              {
                'spaceId': s.spaceId,
                'engineKey': s.engineKey,
                'name': s.name,
                'spaceType': s.spaceType,
                'category': s.category,
                'areaM2': s.areaM2,
                'amenityKind': s.amenityKind,
                'amenityName': s.amenityName,
                'amenityNote': s.amenityNote,
                'routable': s.routable,
                'landing': s.landing,
                'landingAtTop': _escalatorTops.contains(s.spaceId),
                'geometry': s.geometry,
                'anchorX': s.anchorX,
                'anchorY': s.anchorY,
                'poiId': s.poiId,
                'poiName': s.poiName,
                'kioskId': s.kioskId,
                'kioskName': s.kioskName,
                'poiColor': _poiColors[s.poiId],
              },
          ],
        },
  ];

  /// A room of any loaded floor.
  MapSpace? spaceById(String? id) {
    if (id == null) return null;
    for (final list in _spaces.values) {
      for (final space in list) {
        if (space.spaceId == id) return space;
      }
    }
    return null;
  }

  MapFloor? floorOf(MapSpace space) =>
      floors.where((f) => f.floorId == space.floorId).firstOrNull;

  void setQuery(String value) {
    query = value;
    _notify();
  }

  Future<void> selectSpace(String? spaceId, {bool fly = true}) async {
    selectedSpaceId = spaceId;
    final space = selectedSpace;
    if (space == null || !fly) {
      _notify();
      return;
    }
    await selectFloor(space.floorId);
    final floor = floorOf(space);
    if (floor != null) {
      focusTarget = spaceLngLat(space, floor, anchor);
      focusZoom = _roomZoom;
      focusBearing = null;
      focusCount++;
    }
    _notify();
  }

  Future<void> openPoi(MapSpace space, {ViewSource? source}) async {
    final poiId = space.poiId;
    if (poiId == null) return;
    if (source != null) {
      _poiSource = source;
    }
    detailPoiId = poiId;
    poiDetail = null;
    poiDetailError = null;
    poiDetailStatus = PoiDetailStatus.loading;
    _notify();
    try {
      final detail = await _dataSource.getPoi(
        buildingId,
        poiId,
        source: _poiSource,
      );
      if (detailPoiId != poiId) return;
      poiDetail = detail;
      poiDetailStatus = PoiDetailStatus.ready;
    } on AppException catch (error) {
      if (detailPoiId != poiId) return;
      poiDetailStatus = PoiDetailStatus.error;
      poiDetailError = error.message;
    } on Object {
      if (detailPoiId != poiId) return;
      poiDetailStatus = PoiDetailStatus.error;
      poiDetailError = 'Không tải được thông tin địa điểm.';
    }
    _notify();
  }

  void closePoi() {
    detailPoiId = null;
    poiDetail = null;
    poiDetailError = null;
    poiDetailStatus = PoiDetailStatus.idle;
    selectedSpaceId = null;
    _notify();
  }

  MapSpace? get detailSpace {
    final id = detailPoiId;
    if (id == null) return null;
    for (final list in _spaces.values) {
      for (final space in list) {
        if (space.poiId == id) return space;
      }
    }
    return null;
  }

  /// Every room with a POI, whatever floor is shown.
  List<MapSpace> get allPois => [
    for (final floor in floors)
      for (final space in _spaces[floor.floorId] ?? const <MapSpace>[])
        if (space.hasPoi) space,
  ];

  Future<void> showRoute(
    RouteResult result, {
    bool wholeBuilding = false,
  }) async {
    focusTarget = null;
    focusBearing = null;
    route = result;
    routeTouring = false;
    focusedStep = null;
    _routeKey = null;
    selectedSpaceId = null;
    final nextFloor =
        result.singleFloorId ??
        (wholeBuilding ? null : result.floorIds.firstOrNull);
    if (selectedFloorId == nextFloor) {
      resetCamera();
    } else {
      await selectFloor(nextFloor);
    }
  }

  void clearRoute() {
    if (route == null) return;
    route = null;
    routeTouring = false;
    focusedStep = null;
    _routeKey = null;
    _notify();
  }

  Future<void> showRouteFloor(String floorId) async {
    focusedStep = null;
    focusTarget = null;
    focusBearing = null;
    await selectFloor(floorId);
    resetCamera();
  }

  int? focusedStep;

  List<double>? get routeMilestone {
    final step = focusedStep;
    final milestone = step == null ? null : route?.stepMilestone(step);
    final floor = selectedFloor;
    if (milestone == null ||
        floor == null ||
        milestone.floorId != floor.floorId) {
      return null;
    }
    return [
      milestone.point[0] + floor.offsetX,
      milestone.point[1] + floor.offsetY,
    ];
  }

  Future<void> focusStep(int stepIndex) async {
    final r = route;
    final legIndex = r?.legIndexOfStep(stepIndex);
    final line = r?.stepLine(stepIndex);
    if (r == null || stepIndex < 0 || stepIndex >= r.steps.length) return;
    final milestone = r.stepMilestone(stepIndex);
    final leg = legIndex == null ? null : r.legs[legIndex];
    final floorId =
        milestone?.floorId ?? leg?.floorId ?? r.steps[stepIndex].floorId;
    if (floorId == null || !floors.any((floor) => floor.floorId == floorId)) {
      return;
    }
    final floor = floors.firstWhere((floor) => floor.floorId == floorId);
    final view = leg == null || line == null || leg.floorId != floorId
        ? null
        : legView(
            RouteLeg(
              floorId: floorId,
              distanceM: leg.distanceM,
              coordinates: line,
            ),
            floor,
            anchor,
          );
    final point = milestone?.point;
    focusedStep = stepIndex;
    focusTarget =
        view?.target ??
        (point == null
            ? null
            : anchor.toLngLat(
                point[0] + floor.offsetX,
                point[1] + floor.offsetY,
              ));
    focusBearing = view?.bearing;
    focusZoom = _legZoom;
    focusCount++;
    if (selectedFloorId == floorId) {
      _notify();
    } else {
      await selectFloor(floorId, fit: false);
    }
  }

  Object? _routeKey;
  Map<String, dynamic>? _routeCache;

  /// The route on the floor shown; the same object until it changes.
  Map<String, dynamic>? get routeGeoJson {
    final r = route;
    final floor = selectedFloor;
    if (r == null || floor == null) return null;
    final key = '${identityHashCode(r)}|${floor.floorId}|$focusedStep';
    if (key != _routeKey || _routeCache == null) {
      _routeKey = key;
      _routeCache = buildRouteGeoJson(
        route: r,
        floor: floor,
        anchor: anchor,
        stepIndex: focusedStep,
      );
    }
    return _routeCache;
  }

  void showWholeBuilding() {
    if (route?.singleFloorId case final floorId?) {
      unawaited(showRouteFloor(floorId));
      return;
    }
    focusedStep = null;
    focusTarget = null;
    focusBearing = null;
    selectedSpaceId = null;
    selectFloor(null);
    _notify();
  }

  void resetCamera() {
    fitCount++;
    _notify();
  }

  String? _geoKey;
  Map<String, dynamic>? _geoCache;

  /// What the map draws now; the same object until the picture changes.
  Map<String, dynamic> get geoJson {
    final key = '$selectedFloorId|$selectedSpaceId|${_structures.length}';
    if (key != _geoKey || _geoCache == null) {
      _geoKey = key;
      _geoCache = _buildGeoJson();
    }
    return _geoCache!;
  }

  Map<String, dynamic> _buildGeoJson() {
    final shown = _shownFloors.where((f) => _structures.containsKey(f.floorId));
    final bases = selectedFloorId == null
        ? floorBases(floors)
        : List<double>.filled(floors.length, 0);
    final layers = <FloorLayer>[];
    for (final floor in shown) {
      final index = floors.indexOf(floor);
      final structure = _structures[floor.floorId]!;
      layers.add(
        FloorLayer(
          floor: floor,
          // Columns are small and many: only a single floor shows them.
          structure: selectedFloorId == null
              ? FloorStructure(
                  floorVersionId: structure.floorVersionId,
                  solids: structure.solids,
                  columns: const [],
                )
              : structure,
          spaces: _spaces[floor.floorId] ?? const [],
          baseM: bases[index],
        ),
      );
    }
    return buildIndoorGeoJson(
      layers: layers,
      anchor: anchor,
      selectedSpaceId: selectedSpaceId,
      poiColors: _poiColors,
    );
  }
}
