import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/errors/route_notice.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/navigation_log_source.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/route_remote_data_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

class RouteDestination {
  const RouteDestination({
    this.poiId,
    required this.name,
    this.floorTitle,
    this.to,
  }) : assert(poiId != null || to != null, 'A destination is a POI or a place');

  final String? poiId;
  final String name;
  final String? floorTitle;

  final RouteEndpoint? to;

  const RouteDestination.unselected()
    : poiId = null,
      name = 'Chọn điểm đến',
      floorTitle = null,
      to = null;

  bool get isSelected => poiId != null || to != null;

  RouteEndpoint get endpoint => to ?? PoiEndpoint(poiId!);
}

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

enum RoutePhase { setup, overview, guidance, arrived }

class RouteController extends ChangeNotifier {
  RouteController({
    required this.buildingId,
    required RouteDestination destination,
    required RouteRemoteDataSource dataSource,
    this.mode = RouteMode.fastest,
    this.blocksVersion,
    this.blocksPollEvery = const Duration(seconds: 30),
    this.navigationLog,
  }) : _destination = destination,
       _dataSource = dataSource;

  final String buildingId;
  RouteDestination _destination;
  RouteDestination get destination => _destination;
  final RouteRemoteDataSource _dataSource;

  final Future<String?> Function(String buildingId)? blocksVersion;
  final Duration blocksPollEvery;

  final NavigationLogSource? navigationLog;

  Future<String?>? _openLog;

  StartPoint? start;
  RouteMode mode;
  RouteStatus status = RouteStatus.idle;
  String? errorMessage;
  RouteResult? result;
  RoutePhase phase = RoutePhase.setup;
  int stepIndex = 0;

  Set<RouteMode>? availableModes;
  RouteMode? switchingTo;
  String? modeError;

  bool _disposed = false;
  int _generation = 0;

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
    if (log == null || _openLog != null || poiId == null) return;
    _openLog = log.start(
      buildingId,
      from: from.endpoint,
      destinationPoiId: poiId,
      mode: mode,
      distanceM: route.distanceM,
      durationS: route.durationS,
      routeToken: route.routeToken,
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
      } on Object catch (_) {}
    }());
  }

  String? takeChangeMessage() {
    final message = _changeMessage;
    _changeMessage = null;
    return message;
  }

  List<RouteNotice> get notices => result?.notices ?? const [];

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool get canSearch =>
      start != null && destination.isSelected && status != RouteStatus.loading;

  Future<RouteResult> previewRoute(
    StartPoint from,
    RouteDestination to,
    RouteMode selectedMode,
  ) => _dataSource.findRoute(
    buildingId,
    from: from.endpoint,
    to: to.endpoint,
    mode: selectedMode,
  );

  bool isModeAvailable(RouteMode value) =>
      availableModes?.contains(value) ?? true;

  void setDestination(StartPoint point) {
    _destination = _destinationFrom(point);
    availableModes = null;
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
    if (from == null || !canSearch) return;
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
    availableModes = null;
    _forgetRoute();
    _notify();
  }

  void setMode(RouteMode value) {
    if (value == mode) return;
    mode = value;
    _forgetRoute();
    _notify();
  }

  void _forgetRoute() {
    _closeLog(NavigationEnd.cancelled);
    _generation++;
    _watch?.cancel();
    _watch = null;
    result = null;
    errorMessage = null;
    switchingTo = null;
    modeError = null;
    status = RouteStatus.idle;
    phase = RoutePhase.setup;
    stepIndex = 0;
  }

  Future<bool> switchMode(RouteMode value) async {
    final from = start;
    if (_disposed ||
        from == null ||
        result == null ||
        phase != RoutePhase.overview ||
        !isModeAvailable(value)) {
      return false;
    }
    if (value == mode) {
      if (switchingTo != null) {
        _generation++;
        switchingTo = null;
        _notify();
      }
      return false;
    }
    final generation = ++_generation;
    switchingTo = value;
    modeError = null;
    _notify();
    try {
      final found = await _dataSource.findRoute(
        buildingId,
        from: from.endpoint,
        to: destination.endpoint,
        mode: value,
      );
      if (generation != _generation || phase != RoutePhase.overview) {
        return false;
      }
      mode = value;
      result = found;
      availableModes = found.availableModes;
      stepIndex = 0;
      revision++;
      switchingTo = null;
      _notify();
      return true;
    } on RouteModeUnavailableException catch (error) {
      if (generation != _generation || phase != RoutePhase.overview) {
        return false;
      }
      availableModes = error.availableModes;
      modeError = error.message;
    } on AppException catch (error) {
      if (generation != _generation || phase != RoutePhase.overview) {
        return false;
      }
      modeError = error.message;
    } on Object {
      if (generation != _generation || phase != RoutePhase.overview) {
        return false;
      }
      modeError = 'Không thể tìm đường. Vui lòng thử lại.';
    }
    switchingTo = null;
    _notify();
    return false;
  }

  Future<bool> findRoute() async {
    final from = start;
    if (_disposed || from == null || !canSearch) {
      return false;
    }
    final generation = ++_generation;
    status = RouteStatus.loading;
    errorMessage = null;
    _notify();
    _blocksSeen = null;
    unawaited(
      _currentBlocks().then((version) {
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
      availableModes = found.availableModes;
      status = RouteStatus.ready;
      phase = RoutePhase.overview;
      stepIndex = 0;
      revision++;
      _startWatching();
      _notify();
      return true;
    } on RouteModeUnavailableException catch (error) {
      if (generation != _generation) return false;
      availableModes = error.availableModes;
      errorMessage = error.message;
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
      availableModes = found.availableModes;
      switchingTo = null;
      modeError = null;
      revision++;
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
    if (from != null) _openLogFor(route, from);
    switchingTo = null;
    modeError = null;
    stepIndex = 0;
    phase = RoutePhase.guidance;
    _notify();
  }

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
