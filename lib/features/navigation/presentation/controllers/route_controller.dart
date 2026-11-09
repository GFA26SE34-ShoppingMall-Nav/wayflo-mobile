import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/navigation_log_source.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/route_remote_data_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/recommendation/data/recommendation_attribution.dart';

class RouteDestination {
  const RouteDestination({
    this.poiId,
    required this.name,
    this.floorTitle,
    this.to,
  }) : assert(poiId != null || to != null, 'A destination is a POI or a place');

  /// The POI gone to; null for a place that hosts none (a restroom, a lift's stop).
  final String? poiId;
  final String name;
  final String? floorTitle;

  /// Where the route ends when it is not the POI.
  final RouteEndpoint? to;

  RouteEndpoint get endpoint => to ?? PoiEndpoint(poiId!);
}

/// A way-finding the visitor does not have to set up: where they stand and where they go are known already
/// (the assistant worked the route out in chat). The map opens on the route found.
class PreparedRoute {
  const PreparedRoute({
    required this.destination,
    required this.start,
    this.mode = RouteMode.fastest,
  });

  final RouteDestination destination;
  final StartPoint start;
  final RouteMode mode;
}

/// Where the route starts and how to show it.
class StartPoint {
  const StartPoint({
    required this.endpoint,
    required this.title,
    this.subtitle,
  });

  final RouteEndpoint endpoint;
  final String title;
  final String? subtitle;
}

enum RouteStatus { idle, loading, ready, error }

/// Which screen of the way-finding the visitor is on.
enum RoutePhase { setup, overview, guidance, arrived }

/// One way-finding to one destination: choices, the route found, and progress through it.
class RouteController extends ChangeNotifier {
  RouteController({
    required this.buildingId,
    required RouteDestination destination,
    required RouteRemoteDataSource dataSource,
    this.mode = RouteMode.fastest,
    this.blocksVersion,
    this.blocksPollEvery = const Duration(seconds: 30),
    this.navigationLog,
    this.recommendationAttribution,
  }) : _destination = destination,
       _dataSource = dataSource;

  final String buildingId;
  RouteDestination _destination;
  RouteDestination get destination => _destination;
  final RouteRemoteDataSource _dataSource;

  /// Tells which temporary blocks are in force (an opaque version that changes with them); null stops the watching.
  /// While a route is shown it is asked every [blocksPollEvery], and the route is made again when it changes.
  final Future<String?> Function(String buildingId)? blocksVersion;
  final Duration blocksPollEvery;

  /// Logs the way-finding: opened when the guidance begins, closed when the
  /// visitor arrives or gives up (another start or mode, a route closed, the
  /// screen left). Null logs nothing.
  final NavigationLogSource? navigationLog;
  final RecommendationAttribution? recommendationAttribution;

  /// The way-finding logged and not yet closed (its id once the server answers).
  Future<String?>? _openLog;

  StartPoint? start;
  RouteMode mode;
  RouteStatus status = RouteStatus.idle;
  String? errorMessage;
  RouteResult? result;
  RoutePhase phase = RoutePhase.setup;
  int stepIndex = 0;

  bool _disposed = false;
  int _generation = 0;

  /// Counts the routes made for this choice, so a view can redraw when a block made the route be made again.
  int revision = 0;
  String? _blocksSeen;
  Timer? _watch;
  bool _refreshing = false;
  String? _changeMessage;

  @override
  void dispose() {
    _closeLog(NavigationEnd.cancelled);
    _disposed = true;
    _generation++;
    _watch?.cancel();
    super.dispose();
  }

  void _openLogFor(RouteResult route, StartPoint from) {
    final log = navigationLog;
    final poiId = destination.poiId;
    // The log is of way-findings to POIs: a walk to a restroom is not one.
    if (log == null || _openLog != null || poiId == null) return;
    _openLog = log.start(
      buildingId,
      from: from.endpoint,
      destinationPoiId: poiId,
      mode: mode,
      distanceM: route.distanceM,
      durationS: route.durationS,
      recommendationId: recommendationAttribution?.take(poiId),
    );
  }

  void _closeLog(NavigationEnd how) {
    final pending = _openLog;
    final log = navigationLog;
    if (pending == null || log == null) return;
    _openLog = null;
    unawaited(() async {
      try {
        final id = await pending;
        if (id != null) await log.end(id, how);
      } on Object {
        // Telemetry failure must not break guidance or surface an async error.
      }
    }());
  }

  /// What to tell the visitor about a route that changed on its own (once), or null.
  String? takeChangeMessage() {
    final message = _changeMessage;
    _changeMessage = null;
    return message;
  }

  List<RouteNotice> get notices => result?.notices ?? const [];

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool get canSearch => start != null && status != RouteStatus.loading;

  void setDestination(StartPoint point) {
    _destination = _destinationFrom(point);
    _forgetRoute();
    _notify();
  }

  RouteDestination _destinationFrom(StartPoint point) {
    final endpoint = point.endpoint;
    return RouteDestination(
      poiId: endpoint is PoiEndpoint ? endpoint.poiId : null,
      name: point.title,
      floorTitle: point.subtitle,
      to: endpoint,
    );
  }

  void swapEndpoints() {
    final from = start;
    if (from == null || status == RouteStatus.loading) return;
    final previous = destination;
    _destination = _destinationFrom(from);
    setStart(
      StartPoint(
        endpoint: previous.endpoint,
        title: previous.name,
        subtitle: previous.floorTitle,
      ),
    );
  }

  void setStart(StartPoint? value) {
    start = value;
    _forgetRoute();
    _notify();
  }

  void setMode(RouteMode value) {
    if (value == mode) return;
    mode = value;
    _forgetRoute();
    _notify();
  }

  /// A route belongs to the start and the mode it was found for.
  void _forgetRoute() {
    // a new start or mode is another way-finding: the one under way was given up
    _closeLog(NavigationEnd.cancelled);
    _generation++;
    _watch?.cancel();
    _watch = null;
    result = null;
    errorMessage = null;
    status = RouteStatus.idle;
    phase = RoutePhase.setup;
    stepIndex = 0;
  }

  Future<bool> findRoute() async {
    final from = start;
    if (_disposed || from == null || status == RouteStatus.loading) {
      return false;
    }
    final generation = ++_generation;
    status = RouteStatus.loading;
    errorMessage = null;
    _notify();
    _blocksSeen = null;
    unawaited(
      _currentBlocks().then((version) {
        // If the snapshot finishes after the route, the first poll revalidates
        // the route instead of assuming it used that newer snapshot.
        if (!_disposed &&
            generation == _generation &&
            status == RouteStatus.loading) {
          _blocksSeen = version;
        }
      }),
    );
    try {
      final found = await _dataSource.findRoute(
        buildingId,
        from: from.endpoint,
        to: destination.endpoint,
        mode: mode,
      );
      if (generation != _generation) return false;
      result = found;
      status = RouteStatus.ready;
      phase = RoutePhase.overview;
      stepIndex = 0;
      revision++;
      _startWatching();
      _notify();
      return true;
    } on AppException catch (error) {
      if (generation != _generation) return false;
      errorMessage = error.message;
    } on Object {
      if (generation != _generation) return false;
      errorMessage = 'Không thể tìm đường. Vui lòng thử lại.';
    }
    status = RouteStatus.error;
    _notify();
    return false;
  }

  Future<String?> _currentBlocks() async {
    final source = blocksVersion;
    if (source == null) return null;
    try {
      return await source(buildingId);
    } on Object {
      return null;
    }
  }

  void _startWatching() {
    _watch?.cancel();
    if (blocksVersion == null) return;
    _watch = Timer.periodic(blocksPollEvery, (_) => unawaited(checkBlocks()));
  }

  /// Makes the route again when the blocks in force changed since it was made: a lift closed, or a way opened.
  Future<void> checkBlocks() async {
    if (_disposed || _refreshing || result == null || start == null) return;
    final version = await _currentBlocks();
    if (version == null || version == _blocksSeen || _disposed) return;
    _refreshing = true;
    _blocksSeen = version;
    final generation = _generation;
    try {
      final found = await _dataSource.findRoute(
        buildingId,
        from: start!.endpoint,
        to: destination.endpoint,
        mode: mode,
      );
      if (generation != _generation) return;
      final before = result;
      result = found;
      revision++;
      // The visitor is shown the new route from its overview: where they are in the old one means nothing in the new.
      phase = RoutePhase.overview;
      stepIndex = 0;
      _changeMessage = found.notices.isNotEmpty
          ? 'Đường đi đã đổi: ${found.notices.first.sentence}'
          : before != null && before.notices.isNotEmpty
          ? 'Đường đi đã đổi vì lối vừa mở lại.'
          : 'Đường đi đã được cập nhật.';
    } on AppException catch (error) {
      if (generation != _generation) return;
      _stopWithError(error.message);
    } on Object {
      return;
    } finally {
      _refreshing = false;
    }
    _notify();
  }

  void _stopWithError(String message) {
    _closeLog(NavigationEnd.cancelled);
    _watch?.cancel();
    _watch = null;
    result = null;
    revision++;
    status = RouteStatus.error;
    errorMessage = message;
    phase = RoutePhase.setup;
    _changeMessage = message;
  }

  RouteStep? get currentStep {
    final steps = result?.steps;
    if (steps == null || stepIndex < 0 || stepIndex >= steps.length) {
      return null;
    }
    return steps[stepIndex];
  }

  int get stepCount => result?.steps.length ?? 0;
  bool get onLastStep => stepIndex >= stepCount - 1;

  void goToStep(int index) {
    if (_disposed ||
        phase != RoutePhase.guidance ||
        index == stepIndex ||
        index < 0 ||
        index >= stepCount) {
      return;
    }
    stepIndex = index;
    _notify();
  }

  void begin() {
    if (_disposed ||
        status != RouteStatus.ready ||
        phase == RoutePhase.guidance ||
        phase == RoutePhase.arrived) {
      return;
    }
    final route = result;
    final from = start;
    if (route == null) return;
    // beginning again after looking at the overview is the same way-finding
    if (from != null) _openLogFor(route, from);
    stepIndex = 0;
    phase = RoutePhase.guidance;
    _notify();
  }

  /// The next step; after the last the visitor has arrived.
  void next() {
    if (phase != RoutePhase.guidance) return;
    if (onLastStep) {
      phase = RoutePhase.arrived;
      _closeLog(NavigationEnd.completed);
      _watch?.cancel();
      _watch = null;
    } else {
      stepIndex++;
    }
    _notify();
  }

  void previous() {
    if (phase == RoutePhase.arrived) {
      phase = RoutePhase.guidance;
    } else if (phase == RoutePhase.guidance && stepIndex > 0) {
      stepIndex--;
    } else {
      return;
    }
    _notify();
  }

  void backToOverview() {
    if (result == null) return;
    phase = RoutePhase.overview;
    stepIndex = 0;
    _notify();
  }
}
