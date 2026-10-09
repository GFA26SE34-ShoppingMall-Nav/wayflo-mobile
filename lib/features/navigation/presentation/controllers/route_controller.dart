import 'package:flutter/foundation.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/navigation/data/datasources/route_remote_data_source.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

class RouteDestination {
  const RouteDestination({
    required this.poiId,
    required this.name,
    this.floorTitle,
  });

  final String poiId;
  final String name;
  final String? floorTitle;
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
    required this.destination,
    required RouteRemoteDataSource dataSource,
    this.mode = RouteMode.fastest,
  }) : _dataSource = dataSource;

  final String buildingId;
  final RouteDestination destination;
  final RouteRemoteDataSource _dataSource;

  StartPoint? start;
  RouteMode mode;
  RouteStatus status = RouteStatus.idle;
  String? errorMessage;
  RouteResult? result;
  RoutePhase phase = RoutePhase.setup;
  int stepIndex = 0;

  bool _disposed = false;
  int _generation = 0;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  bool get canSearch => start != null && status != RouteStatus.loading;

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
    _generation++;
    result = null;
    errorMessage = null;
    status = RouteStatus.idle;
    phase = RoutePhase.setup;
    stepIndex = 0;
  }

  Future<bool> findRoute() async {
    final from = start;
    if (from == null || status == RouteStatus.loading) return false;
    final generation = ++_generation;
    status = RouteStatus.loading;
    errorMessage = null;
    _notify();
    try {
      final found = await _dataSource.findRoute(
        buildingId,
        from: from.endpoint,
        to: PoiEndpoint(destination.poiId),
        mode: mode,
      );
      if (generation != _generation) return false;
      result = found;
      status = RouteStatus.ready;
      phase = RoutePhase.overview;
      stepIndex = 0;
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

  RouteStep? get currentStep {
    final steps = result?.steps;
    if (steps == null || stepIndex < 0 || stepIndex >= steps.length) {
      return null;
    }
    return steps[stepIndex];
  }

  int get stepCount => result?.steps.length ?? 0;
  bool get onLastStep => stepIndex >= stepCount - 1;

  void begin() {
    if (result == null) return;
    stepIndex = 0;
    phase = RoutePhase.guidance;
    _notify();
  }

  /// The next step; after the last the visitor has arrived.
  void next() {
    if (phase != RoutePhase.guidance) return;
    if (onLastStep) {
      phase = RoutePhase.arrived;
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
