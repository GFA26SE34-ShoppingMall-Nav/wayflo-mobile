import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_network_image.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/indoor_map_ui.dart';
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
  late final _poiPaint = _source.getPoiPaint(widget.buildingId);
  Future<IncidentFloorPlan>? _plan;
  MapFloor? _floor;
  bool _floorOptionsOpen = false;
  final _planViewKey = GlobalKey<_IncidentPlanViewState>();
  final _brandLogos = <String, Future<String?>>{};

  Future<String?> _brandLogo(String id) =>
      _brandLogos.putIfAbsent(id, () async {
        try {
          return await _source.getBrandLogo(id);
        } on Object {
          return null;
        }
      });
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
    setState(() {
      _floorOptionsOpen = false;
      if (_floor?.floorId == floor.floorId) return;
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

  Widget _floorPicker(List<MapFloor> floors, double height) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      LiquidGlassSurface(
        borderRadius: BorderRadius.circular(24),
        child: Tooltip(
          message: 'Chọn tầng',
          child: Semantics(
            button: true,
            expanded: _floorOptionsOpen,
            child: Material(
              color: WayFloTokens.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () =>
                    setState(() => _floorOptionsOpen = !_floorOptionsOpen),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: WayFloTokens.space12,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.layers_outlined,
                          color: WfDashColors.primary,
                          size: 22,
                        ),
                        const SizedBox(width: WayFloTokens.space8),
                        Flexible(
                          child: Text(
                            '2D · ${_floor!.title}',
                            style: WayFloTypography.button,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: WayFloTokens.space4),
                        Icon(
                          _floorOptionsOpen
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: WfDashColors.primary,
                          size: 20,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      if (_floorOptionsOpen) ...[
        const SizedBox(height: WayFloTokens.space8),
        LiquidGlassSurface(
          borderRadius: WayFloTokens.radiusCard,
          blurSigma: 22,
          child: SizedBox(
            width: 120,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: (height * .45).clamp(0.0, 320.0),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(WayFloTokens.space8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Tầng',
                      style: WayFloTypography.caption.copyWith(
                        color: WfDashColors.textSecondary,
                      ),
                    ),
                    for (final floor in floors) ...[
                      const SizedBox(height: WayFloTokens.space4),
                      IndoorMapDisplayOption(
                        key: ValueKey(
                          'incident-display-floor-${floor.floorId}',
                        ),
                        label: floor.shortLabel,
                        selected: _floor?.floorId == floor.floorId,
                        onTap: () => _selectFloor(floor),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );

  Widget _confirmation(IncidentLocation? point, double maxHeight) => Material(
    color: WayFloTokens.bgPrimary,
    borderRadius: WayFloTokens.radiusSheet,
    child: SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight * .48),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Chọn điểm xảy ra sự cố',
                style: WayFloTypography.headline,
              ),
              const SizedBox(height: 4),
              Text(
                point == null
                    ? 'Chạm để đặt ghim · Kéo để di chuyển, hai ngón để thu phóng'
                    : 'Đã chọn điểm trên ${_floor!.title}',
                style: WayFloTypography.caption,
              ),
              const SizedBox(height: 12),
              AppPrimaryButton(
                text: 'Xác nhận vị trí',
                onPressed: point == null
                    ? null
                    : () => Navigator.pop(context, point),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark.copyWith(
      statusBarColor: Colors.transparent,
    ),
    child: Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) => CustomPaint(
          painter: const _IncidentMapGrid(),
          child: FutureBuilder<BuildingMap>(
            future: _map,
            builder: (context, snapshot) {
              final floors = snapshot.data?.floors ?? [];
              final loaded = snapshot.connectionState == ConnectionState.done;
              final hasFloors =
                  loaded && !snapshot.hasError && floors.isNotEmpty;
              return Stack(
                fit: StackFit.expand,
                children: [
                  if (!loaded)
                    const WayFloLoading(label: 'Đang tải các tầng…')
                  else if (snapshot.hasError)
                    _notice(
                      'Không tải được bản đồ. Vui lòng thử lại.',
                      retry: () => setState(() => _map = _loadMap()),
                    )
                  else if (!hasFloors)
                    _notice('Tòa nhà chưa có bản đồ được công bố để chọn điểm.')
                  else
                    _floorMap(constraints.maxHeight),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: SafeArea(
                      bottom: false,
                      minimum: const EdgeInsets.symmetric(horizontal: 16),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const AppBackButton(),
                            const SizedBox(width: 16),
                            if (hasFloors)
                              Expanded(
                                child: Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: _floorPicker(
                                    floors,
                                    constraints.maxHeight,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _floorMap(double height) => FutureBuilder<IncidentFloorPlan>(
    future: _plan ??= _loadPlan(_floor!),
    builder: (context, snapshot) {
      final loaded = snapshot.connectionState == ConnectionState.done;
      final plan = loaded ? snapshot.data : null;
      final bounds = plan?.bounds;
      final selected = _location;
      final point = selected == null ? null : Offset(selected.x, selected.y);
      final validPoint =
          point != null &&
          bounds != null &&
          point.dx >= bounds.left &&
          point.dx <= bounds.right &&
          point.dy >= bounds.top &&
          point.dy <= bounds.bottom;
      return Stack(
        fit: StackFit.expand,
        children: [
          if (!loaded)
            const WayFloLoading(label: 'Đang tải mặt bằng…')
          else if (snapshot.hasError)
            _notice(
              'Không tải được mặt bằng tầng này.',
              retry: () => setState(() => _plan = null),
            )
          else if (bounds == null)
            _notice(
              'Tầng này chưa có mặt bằng để chọn điểm. Vui lòng chọn tầng khác.',
            )
          else
            FutureBuilder(
              future: _poiPaint,
              builder: (context, paint) => IncidentPlanView(
                key: _planViewKey,
                plan: plan!,
                showRecenter: false,
                poiColors: paint.data?.colors ?? const {},
                poiLogos: paint.data?.logos ?? const {},
                poiPhotos: paint.data?.photos ?? const {},
                poiBrands: paint.data?.brands ?? const {},
                loadBrandLogo: _brandLogo,
                focus: widget.focusPoiId == null
                    ? null
                    : plan.spaceOfPoi(widget.focusPoiId!),
                point: validPoint ? point : null,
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
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (bounds != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 16, bottom: 12),
                    child: _recenterButton(
                      () => _planViewKey.currentState?._animateTo(
                        Matrix4.identity(),
                      ),
                    ),
                  ),
                _confirmation(validPoint ? selected : null, height),
              ],
            ),
          ),
        ],
      );
    },
  );
}

class _IncidentMapGrid extends CustomPainter {
  const _IncidentMapGrid();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawColor(const Color(0xFFF4F6FB), BlendMode.src);
    const step = 16.0;
    final minor = Paint()
      ..color = const Color(0xFFE3EAF4)
      ..strokeWidth = .5;
    final major = Paint()
      ..color = const Color(0xFFCDD9E9)
      ..strokeWidth = .7;
    for (var i = 0; i * step < size.width; i++) {
      final x = i * step;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        i % 5 == 0 ? major : minor,
      );
    }
    for (var i = 0; i * step < size.height; i++) {
      final y = i * step;
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        i % 5 == 0 ? major : minor,
      );
    }
  }

  @override
  bool shouldRepaint(_IncidentMapGrid oldDelegate) => false;
}

class IncidentPlanView extends StatefulWidget {
  const IncidentPlanView({
    super.key,
    required this.plan,
    required this.onPick,
    this.point,
    this.focus,
    this.transformationController,
    this.showRecenter = true,
    this.poiColors = const {},
    this.poiLogos = const {},
    this.poiPhotos = const {},
    this.poiBrands = const {},
    this.loadBrandLogo,
  });
  final IncidentFloorPlan plan;
  final ValueChanged<Offset> onPick;
  final Offset? point;

  final MapSpace? focus;
  final TransformationController? transformationController;
  final bool showRecenter;
  final Map<String, String> poiColors, poiLogos, poiPhotos, poiBrands;
  final Future<String?> Function(String)? loadBrandLogo;

  @override
  State<IncidentPlanView> createState() => _IncidentPlanViewState();
}

class _IncidentPlanViewState extends State<IncidentPlanView>
    with SingleTickerProviderStateMixin {
  static const _maxZoom = 3.0;
  late final TransformationController _controller =
      widget.transformationController ?? TransformationController();
  late final AnimationController _motion;
  Matrix4Tween? _motionTween;
  final _labelWidths = <String, double>{};
  final _badges = <String, Widget>{};
  TextScaler? _labelScaler;
  TextDirection? _labelDirection;

  @override
  void initState() {
    super.initState();
    _motion =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 380),
        )..addListener(() {
          final tween = _motionTween;
          if (tween != null) {
            _controller.value = tween.transform(
              Curves.easeOutCubic.transform(_motion.value),
            );
          }
        });
  }

  void _animateTo(Matrix4 target) {
    _motion.stop();
    _motionTween = Matrix4Tween(begin: _controller.value.clone(), end: target);
    _motion.forward(from: 0);
  }

  void _endGesture(ScaleEndDetails details) {
    _gestureStart = null;
    final velocity = details.velocity.pixelsPerSecond;
    if (velocity.distance < 80) return;
    final target = _controller.value.clone();
    target.setTranslationRaw(
      target.storage[12] + velocity.dx.clamp(-1500.0, 1500.0) * .12,
      target.storage[13] + velocity.dy.clamp(-1500.0, 1500.0) * .12,
      0,
    );
    _animateTo(target);
  }

  bool _focused = false;
  Matrix4? _gestureStart;
  Offset _gestureFocalPoint = Offset.zero;
  double _gestureScale = 1;

  void _startGesture(ScaleStartDetails details) {
    _motion.stop();
    _gestureStart = _controller.value.clone();
    _gestureScale = _controller.value.getMaxScaleOnAxis();
    _gestureFocalPoint = details.localFocalPoint;
  }

  void _updateGesture(ScaleUpdateDetails details, Size size) {
    final start = _gestureStart;
    if (start == null) return;
    final zoom = (_gestureScale * details.scale).clamp(1.0, _maxZoom);
    final ratio = zoom / _gestureScale;
    final focal = details.localFocalPoint;
    final delta = Matrix4.identity()
      ..setTranslationRaw(focal.dx, focal.dy, 0)
      ..multiply(Matrix4.diagonal3Values(ratio, ratio, 1))
      ..multiply(
        Matrix4.identity()..setTranslationRaw(
          -_gestureFocalPoint.dx,
          -_gestureFocalPoint.dy,
          0,
        ),
      )
      ..multiply(start);
    if (details.pointerCount == 1) {
      final bounds = MatrixUtils.transformRect(delta, Offset.zero & size);
      final dx = bounds.width >= size.width
          ? bounds.left.clamp(size.width - bounds.width, 0.0) - bounds.left
          : (size.width - bounds.width) / 2 - bounds.left;
      final dy = bounds.height >= size.height
          ? bounds.top.clamp(size.height - bounds.height, 0.0) - bounds.top
          : (size.height - bounds.height) / 2 - bounds.top;
      delta.setTranslationRaw(
        delta.storage[12] + dx,
        delta.storage[13] + dy,
        0,
      );
    }
    _controller.value = delta;
  }

  @override
  void didUpdateWidget(covariant IncidentPlanView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.plan != widget.plan) {
      _motion.stop();
      _focused = false;
      _controller.value = Matrix4.identity();
      _labelWidths.clear();
      _badges.clear();
    }
    if (oldWidget.poiLogos != widget.poiLogos ||
        oldWidget.poiPhotos != widget.poiPhotos ||
        oldWidget.poiBrands != widget.poiBrands ||
        oldWidget.loadBrandLogo != widget.loadBrandLogo) {
      _badges.clear();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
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
    _centerOn(area.center, (fit * .6).clamp(1.0, _maxZoom), size);
  }

  void _centerOn(Offset point, double scale, Size size) {
    final dx = (size.width / 2 - point.dx * scale).clamp(
      size.width - size.width * scale,
      0.0,
    );
    final dy = (size.height / 2 - point.dy * scale).clamp(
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
      return ClipRect(
        child: GestureDetector(
          key: const ValueKey('incident-plan-canvas'),
          behavior: HitTestBehavior.opaque,
          onScaleStart: _startGesture,
          onScaleUpdate: (details) => _updateGesture(details, size),
          onScaleEnd: _endGesture,
          onTapUp: (event) {
            final point = projection.toPlan(
              _controller.toScene(event.localPosition),
            );
            if (point != null) widget.onPick(point);
          },
          child: ValueListenableBuilder<Matrix4>(
            valueListenable: _controller,
            child: RepaintBoundary(
              child: CustomPaint(
                size: size,
                painter: _IncidentPlanPainter(
                  widget.plan,
                  projection,
                  widget.poiColors,
                ),
              ),
            ),
            builder: (context, transform, drawing) => Stack(
              fit: StackFit.expand,
              children: [
                Transform(
                  key: const ValueKey('incident-plan-transform'),
                  transform: transform,
                  child: drawing,
                ),
                IgnorePointer(child: _poiLabels(projection, size, transform)),
                if (widget.showRecenter)
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: _recenterButton(
                      () => _animateTo(Matrix4.identity()),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _poiLabels(
    IncidentPlanProjection projection,
    Size size,
    Matrix4 transform,
  ) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    if (_labelScaler != scaler || _labelDirection != direction) {
      _labelWidths.clear();
      _labelScaler = scaler;
      _labelDirection = direction;
    }
    final viewport = Offset.zero & size;
    final marker = widget.point;
    final pinCenter = marker == null
        ? null
        : MatrixUtils.transformPoint(transform, projection.toCanvas(marker));
    final pin = pinCenter == null
        ? null
        : Rect.fromLTWH(pinCenter.dx - 12, pinCenter.dy - 18, 24, 30);
    final labels = <Widget>[];
    final textStyle = WayFloTypography.caption.copyWith(
      color: WfDashColors.text,
    );
    const badgeSize = 20.0;
    final showNames = transform.getMaxScaleOnAxis() >= 2.2;
    final labelHeight = MediaQuery.textScalerOf(context).scale(13) * 1.4 + 8;
    final height = labelHeight.clamp(28.0, double.infinity);
    for (final space in widget.plan.spaces) {
      if (!space.hasPoi && !space.hasKiosk) continue;
      final kiosk = space.hasKiosk;
      final id = kiosk ? 'kiosk-${space.kioskId}' : space.poiId!;
      final name = kiosk ? space.kioskName! : space.poiName!;
      final anchor = MatrixUtils.transformPoint(
        transform,
        projection.toCanvas(Offset(space.anchorX, space.anchorY)),
      );
      final width = _labelWidths.putIfAbsent(name, () {
        final measurement = TextPainter(
          text: TextSpan(text: name, style: textStyle),
          textDirection: direction,
          textScaler: scaler,
          maxLines: 1,
        )..layout(maxWidth: 104);
        final width = measurement.width + badgeSize + 16;
        measurement.dispose();
        return width;
      });
      var rect = Rect.fromCenter(
        center: anchor,
        width: showNames ? width : badgeSize + 8,
        height: showNames ? height : badgeSize + 8,
      );
      if (pin != null && pin.overlaps(rect.inflate(2))) {
        rect = rect.shift(Offset(0, pin.bottom - rect.top + 4));
      }
      // Keep every store label while zooming; only cull fully offscreen labels.
      if (!viewport.overlaps(rect)) continue;
      labels.add(
        Positioned.fromRect(
          key: ValueKey('incident-poi-$id'),
          rect: rect,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: WayFloTokens.bgPrimary,
              border: Border.all(color: WfDashColors.cardBorder),
              borderRadius: WayFloTokens.radiusControl,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: WayFloTokens.space4,
              ),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: badgeSize,
                    child: kiosk
                        ? const Icon(
                            Icons.touch_app_outlined,
                            size: 18,
                            color: WfDashColors.primary,
                          )
                        : _badges.putIfAbsent(id, () => _poiBadge(id)),
                  ),
                  if (showNames) ...[
                    const SizedBox(width: WayFloTokens.space4),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textStyle,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        ...labels,
        if (pin != null)
          Positioned.fromRect(
            rect: pin,
            child: const CustomPaint(
              key: ValueKey('incident-plan-pin'),
              painter: _IncidentPinPainter(),
            ),
          ),
      ],
    );
  }

  Widget _poiBadge(String id) {
    final photo = widget.poiPhotos[id];
    final placeholder = Icon(
      Icons.place_outlined,
      size: 16,
      color: WfDashColors.primary,
    );
    Widget fallback() => photo == null
        ? placeholder
        : WayFloNetworkImage(
            photo,
            cacheWidth: 64,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => placeholder,
          );
    Widget logo(String url) => WayFloNetworkImage(
      url,
      isLogo: true,
      cacheWidth: 64,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => fallback(),
    );

    final url = widget.poiLogos[id];
    if (url != null) return logo(url);
    final brand = widget.poiBrands[id];
    final load = widget.loadBrandLogo;
    if (brand == null || load == null) return fallback();
    return FutureBuilder<String?>(
      future: load(brand),
      builder: (context, snapshot) =>
          snapshot.data == null ? fallback() : logo(snapshot.data!),
    );
  }
}

class _IncidentPlanPainter extends CustomPainter {
  _IncidentPlanPainter(this.plan, this.projection, this.poiColors);
  final IncidentFloorPlan plan;
  final IncidentPlanProjection projection;

  final Map<String, String> poiColors;

  // Match the floor types and POI colors used by the main 2D map.
  Color _spaceFill(MapSpace space) {
    if (space.hasKiosk) return const Color(0xFF7DD3FC);
    if (poiColors[space.poiId] case final hex?) {
      final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
      if (value != null) return Color(0xFF000000 | value);
    }
    return switch (space.spaceType) {
      'corridor' || 'lobby' => const Color(0xFFF6F2E9),
      'restroom' => const Color(0xFFC4B5FD),
      'stair' || 'lift_shaft' || 'escalator' => const Color(0xFFF7CDD6),
      'counter' || 'column' => const Color(0xFF9AA3AF),
      _ when space.hasPoi => const Color(0xFF93B8F8),
      'room' => const Color(0xFFDBE1EA),
      _ => const Color(0xFFC4CBD6),
    };
  }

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
        ..color = const Color(0xFF64748B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .7,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    for (final space in plan.spaces) {
      _geometry(canvas, space.geometry, _spaceFill(space));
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
          const Color(0xFFD87B16),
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
  }

  @override
  bool shouldRepaint(_IncidentPlanPainter old) =>
      old.plan != plan ||
      old.projection.size != projection.size ||
      old.poiColors != poiColors;
}

class _IncidentPinPainter extends CustomPainter {
  const _IncidentPinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const center = Offset(12, 18);
    final blue = Paint()..color = WfDashColors.primary;
    canvas.drawCircle(
      center,
      11,
      Paint()..color = WfDashColors.primary.withValues(alpha: .18),
    );
    canvas.drawCircle(center, 7, Paint()..color = WayFloTokens.bgPrimary);
    canvas.drawCircle(center, 5.5, blue);
  }

  @override
  bool shouldRepaint(_IncidentPinPainter oldDelegate) => false;
}

Widget _recenterButton(VoidCallback onPressed) => LiquidGlassSurface(
  borderRadius: BorderRadius.circular(26),
  child: Material(
    color: WayFloTokens.transparent,
    shape: const CircleBorder(),
    child: IconButton(
      key: const ValueKey('incident-recenter-control'),
      tooltip: 'Vừa màn hình',
      constraints: const BoxConstraints(minWidth: 52, minHeight: 52),
      onPressed: onPressed,
      icon: const Icon(
        Icons.center_focus_strong_rounded,
        color: WfDashColors.primary,
        size: 22,
      ),
    ),
  ),
);
