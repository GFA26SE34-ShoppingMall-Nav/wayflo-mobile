import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/features/building/data/datasources/building_map_remote_data_source.dart';
import 'package:wayflo_mobile/features/building/data/models/building_map_models.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_location.dart';

class IncidentLocationPickerPage extends StatefulWidget {
  const IncidentLocationPickerPage({
    super.key,
    required this.buildingId,
    this.buildingName,
    this.initialFloorId,
    this.initialFloorName,
    this.initialLocation,
    this.focusPoiId,
    this.dataSource,
  });

  final String buildingId;
  final String? buildingName, initialFloorId, initialFloorName, focusPoiId;
  final IncidentLocation? initialLocation;
  final BuildingMapRemoteDataSource? dataSource;

  @override
  State<IncidentLocationPickerPage> createState() =>
      _IncidentLocationPickerPageState();
}

class _IncidentLocationPickerPageState
    extends State<IncidentLocationPickerPage> {
  late final _source =
      widget.dataSource ?? AppDependencies.buildingMapRemoteDataSource;
  late Future<BuildingMap> _map = _loadMap();
  Future<IncidentFloorPlan>? _plan;
  MapFloor? _floor;
  IncidentLocation? _location;

  Future<BuildingMap> _loadMap() async {
    final map = await _source.getMap(widget.buildingId);
    final published = map.floors
        .where((floor) => floor.floorVersionId.isNotEmpty)
        .toList();
    final initial = widget.initialLocation;
    final initialId = initial?.buildingId == widget.buildingId
        ? initial?.floorId
        : widget.initialFloorId;
    final floor =
        published.where((floor) => floor.floorId == initialId).firstOrNull ??
        published
            .where((floor) => floor.name == widget.initialFloorName)
            .firstOrNull ??
        published.firstOrNull;
    if (floor != null) {
      _floor = floor;
      _location =
          initial?.buildingId == widget.buildingId &&
              initial?.floorId == floor.floorId &&
              initial!.isValid
          ? initial
          : null;
      _plan = null;
    }
    return BuildingMap(buildingId: map.buildingId, floors: published);
  }

  Future<IncidentFloorPlan> _loadPlan(MapFloor floor) async {
    final result = await Future.wait<Object>([
      _source.getSpaces(widget.buildingId, floor),
      _source.getStructure(widget.buildingId, floor),
    ]);
    final plan = IncidentFloorPlan(
      spaces: result[0] as List<MapSpace>,
      structure: result[1] as FloorStructure,
    );
    final store = widget.focusPoiId == null
        ? null
        : plan.spaceOfPoi(widget.focusPoiId!);
    if (store != null && _location == null && _floor == floor) {
      _location = IncidentLocation(
        buildingId: widget.buildingId,
        floorId: floor.floorId,
        floorName: floor.title,
        x: store.anchorX,
        y: store.anchorY,
      );
    }
    return plan;
  }

  void _selectFloor(MapFloor floor) {
    if (_floor?.floorId == floor.floorId) return;
    setState(() {
      _floor = floor;
      _location = null;
      _plan = null;
    });
  }

  Widget _notice(String message, {VoidCallback? retry}) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.map_outlined,
            size: 36,
            color: WfDashColors.textSecondary,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: WayFloTypography.body,
          ),
          if (retry != null)
            TextButton(onPressed: retry, child: const Text('Thử lại')),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: WayFloTokens.transparent,
    appBar: AppBar(
      backgroundColor: WayFloTokens.transparent,
      title: const Text(
        'Chọn điểm xảy ra sự cố',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      leading: const AppBackButton(),
    ),
    body: SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final canvasHeight = (constraints.maxHeight - 260).clamp(
            240.0,
            650.0,
          );
          return SingleChildScrollView(
            child: FutureBuilder<BuildingMap>(
              future: _map,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const WayFloLoading(label: 'Đang tải các tầng…');
                }
                if (snapshot.hasError) {
                  return _notice(
                    'Không tải được bản đồ. Vui lòng thử lại.',
                    retry: () => setState(() => _map = _loadMap()),
                  );
                }
                final floors = snapshot.data?.floors ?? [];
                if (floors.isEmpty) {
                  return _notice(
                    'Tòa nhà chưa có bản đồ được công bố để chọn điểm.',
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.buildingName?.isNotEmpty == true)
                            Text(
                              widget.buildingName!,
                              style: WayFloTypography.headline,
                            ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            key: ValueKey(_floor!.floorId),
                            initialValue: _floor!.floorId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Tầng xảy ra sự cố',
                            ),
                            items: [
                              for (final floor in floors)
                                DropdownMenuItem(
                                  value: floor.floorId,
                                  child: Text(
                                    floor.title,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                            ],
                            onChanged: (id) => _selectFloor(
                              floors.firstWhere((floor) => floor.floorId == id),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Chạm để đặt ghim. Dùng hai ngón để phóng to, kéo để xem bản đồ.',
                            style: WayFloTypography.caption,
                          ),
                        ],
                      ),
                    ),
                    FutureBuilder<IncidentFloorPlan>(
                      future: _plan ??= _loadPlan(_floor!),
                      builder: (context, planSnapshot) {
                        final plan =
                            planSnapshot.connectionState == ConnectionState.done
                            ? planSnapshot.data
                            : null;
                        final bounds = plan?.bounds;
                        final ready = bounds != null;
                        final selected = _location;
                        final hasPoint =
                            selected != null &&
                            bounds != null &&
                            selected.x >= bounds.left &&
                            selected.x <= bounds.right &&
                            selected.y >= bounds.top &&
                            selected.y <= bounds.bottom;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: canvasHeight,
                              child:
                                  planSnapshot.connectionState !=
                                      ConnectionState.done
                                  ? const WayFloLoading(
                                      label: 'Đang tải mặt bằng…',
                                    )
                                  : planSnapshot.hasError
                                  ? _notice(
                                      'Không tải được mặt bằng tầng này.',
                                      retry: () => setState(() => _plan = null),
                                    )
                                  : !ready
                                  ? _notice(
                                      'Tầng này chưa có mặt bằng để chọn điểm. Vui lòng chọn tầng khác.',
                                    )
                                  : IncidentPlanView(
                                      key: ValueKey(
                                        '${_floor!.floorId}:${_floor!.floorVersionId}',
                                      ),
                                      plan: plan!,
                                      focus: widget.focusPoiId == null
                                          ? null
                                          : plan.spaceOfPoi(widget.focusPoiId!),
                                      point: _location == null
                                          ? null
                                          : Offset(_location!.x, _location!.y),
                                      onPick: (point) => setState(
                                        () => _location = IncidentLocation(
                                          buildingId: widget.buildingId,
                                          floorId: _floor!.floorId,
                                          floorName: _floor!.title,
                                          x: point.dx,
                                          y: point.dy,
                                        ),
                                      ),
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    _location == null
                                        ? 'Chưa chọn điểm trên ${_floor!.title}'
                                        : 'Đã chọn điểm trên ${_floor!.title}',
                                    style: WayFloTypography.body,
                                  ),
                                  const SizedBox(height: 10),
                                  AppPrimaryButton(
                                    text: 'Xác nhận vị trí',
                                    icon: Icons.location_on_outlined,
                                    onPressed: ready && hasPoint
                                        ? () =>
                                              Navigator.pop(context, _location)
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    ),
  );
}

class IncidentPlanView extends StatefulWidget {
  const IncidentPlanView({
    super.key,
    required this.plan,
    required this.onPick,
    this.point,
    this.focus,
    this.transformationController,
  });
  final IncidentFloorPlan plan;
  final ValueChanged<Offset> onPick;
  final Offset? point;

  final MapSpace? focus;
  final TransformationController? transformationController;

  @override
  State<IncidentPlanView> createState() => _IncidentPlanViewState();
}

class _IncidentPlanViewState extends State<IncidentPlanView> {
  late final TransformationController _controller =
      widget.transformationController ?? TransformationController();
  bool _focused = false;

  @override
  void dispose() {
    if (widget.transformationController == null) _controller.dispose();
    super.dispose();
  }

  void _zoomTo(MapSpace space, IncidentPlanProjection projection, Size size) {
    final corners = [
      for (final ring in incidentGeometryRings(space.geometry))
        for (final point in ring) projection.toCanvas(point),
    ];
    if (corners.isEmpty) return;
    var area = Rect.fromPoints(corners.first, corners.first);
    for (final corner in corners.skip(1)) {
      area = area.expandToInclude(Rect.fromPoints(corner, corner));
    }
    final fit = [
      size.width / area.width.clamp(1, double.infinity),
      size.height / area.height.clamp(1, double.infinity),
    ].reduce((a, b) => a < b ? a : b);
    final scale = (fit * .6).clamp(1.0, 8.0);
    final dx = (size.width / 2 - area.center.dx * scale).clamp(
      size.width - size.width * scale,
      0.0,
    );
    final dy = (size.height / 2 - area.center.dy * scale).clamp(
      size.height - size.height * scale,
      0.0,
    );
    _controller.value = Matrix4.diagonal3Values(scale, scale, 1)
      ..setTranslationRaw(dx, dy, 0);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final size = Size(constraints.maxWidth, constraints.maxHeight);
      final projection = IncidentPlanProjection(widget.plan.bounds!, size);
      if (!_focused && widget.focus != null) {
        _focused = true;
        _zoomTo(widget.focus!, projection, size);
      }
      return ColoredBox(
        color: WayFloTokens.mapCanvas,
        child: ClipRect(
          child: Stack(
            children: [
              InteractiveViewer(
                transformationController: _controller,
                minScale: 1,
                maxScale: 8,
                child: GestureDetector(
                  key: const ValueKey('incident-plan-canvas'),
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (event) {
                    final point = projection.toPlan(event.localPosition);
                    if (point != null) widget.onPick(point);
                  },
                  child: CustomPaint(
                    size: size,
                    painter: _IncidentPlanPainter(widget.plan, projection),
                  ),
                ),
              ),
              if (widget.point case final point?)
                IgnorePointer(
                  child: CustomPaint(
                    key: const ValueKey('incident-plan-pin'),
                    size: size,
                    painter: _IncidentPinPainter(
                      projection.toCanvas(point),
                      _controller,
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _IncidentPlanPainter extends CustomPainter {
  _IncidentPlanPainter(this.plan, this.projection);
  final IncidentFloorPlan plan;
  final IncidentPlanProjection projection;

  void _geometry(Canvas canvas, Map<String, dynamic> geometry, Color color) {
    final path = Path()..fillType = PathFillType.evenOdd;
    for (final ring in incidentGeometryRings(geometry)) {
      final first = projection.toCanvas(ring.first);
      path.moveTo(first.dx, first.dy);
      for (final point in ring.skip(1)) {
        final position = projection.toCanvas(point);
        path.lineTo(position.dx, position.dy);
      }
      path.close();
    }
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = WfDashColors.cardBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = .7,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final space in plan.spaces) {
      _geometry(canvas, space.geometry, WfDashColors.tint50);
    }
    for (final feature in plan.structure.solids) {
      if (feature['geometry'] is Map) {
        _geometry(
          canvas,
          Map<String, dynamic>.from(feature['geometry'] as Map),
          WfDashColors.textSecondary,
        );
      }
    }
    for (final feature in plan.structure.openings) {
      if (feature['geometry'] is Map) {
        _geometry(
          canvas,
          Map<String, dynamic>.from(feature['geometry'] as Map),
          WayFloTokens.mapCanvas,
        );
      }
    }
    for (final feature in plan.structure.columns) {
      if (feature['geometry'] is Map) {
        _geometry(
          canvas,
          Map<String, dynamic>.from(feature['geometry'] as Map),
          WfDashColors.textSecondary,
        );
      }
    }
    for (final space in plan.spaces) {
      if (!space.hasPoi && !space.isAmenity) continue;
      final text = TextPainter(
        text: TextSpan(
          text: space.title,
          style: const TextStyle(fontSize: 10, color: WfDashColors.text),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: 90);
      final anchor = projection.toCanvas(Offset(space.anchorX, space.anchorY));
      text.paint(canvas, anchor - Offset(text.width / 2, text.height / 2));
    }
  }

  @override
  bool shouldRepaint(_IncidentPlanPainter old) =>
      old.plan != plan || old.projection.size != projection.size;
}

class _IncidentPinPainter extends CustomPainter {
  _IncidentPinPainter(this.point, this.transform) : super(repaint: transform);
  final Offset point;
  final TransformationController transform;

  @override
  void paint(Canvas canvas, Size size) {
    final center = MatrixUtils.transformPoint(transform.value, point);
    canvas.drawCircle(
      center,
      15,
      Paint()..color = WfDashColors.danger.withValues(alpha: .18),
    );
    canvas.drawCircle(center, 8, Paint()..color = WfDashColors.danger);
    canvas.drawCircle(
      center,
      8,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawLine(
      center - const Offset(0, 23),
      center - const Offset(0, 12),
      Paint()
        ..color = WfDashColors.danger
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_IncidentPinPainter old) =>
      old.point != point || old.transform != transform;
}
