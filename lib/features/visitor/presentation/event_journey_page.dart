import 'package:wayflo_mobile/features/building/presentation/widgets/building_sky_background.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import '../data/visitor_event.dart';
import '../data/visitor_poi_source.dart';
import 'visitor_event_building_page.dart';
import 'visitor_poi_detail_page.dart';

/// Saves only the hand-off stage, never GPS or an assumed indoor start point.
abstract class EventJourneyStore {
  Future<bool> reachedBuilding(String key);
  Future<void> save(String key, bool reached);
}

class PreferencesEventJourneyStore implements EventJourneyStore {
  final _preferences = SharedPreferencesAsync();
  @override
  Future<bool> reachedBuilding(String key) async =>
      await _preferences.getBool('event-journey:$key') ?? false;
  @override
  Future<void> save(String key, bool reached) async {
    if (reached) {
      await _preferences.setBool('event-journey:$key', true);
    } else {
      await _preferences.remove('event-journey:$key');
    }
  }
}

typedef JourneyStepBuilder =
    Widget Function(BuildingModel building, VoidCallback onDone);

class EventJourneyPage extends StatefulWidget {
  const EventJourneyPage({
    super.key,
    required this.event,
    this.buildingLoader,
    this.store,
    this.outdoorBuilder,
    this.poiBuilder,
    this.indoorBuilder,
  });
  final VisitorEvent event;
  final Future<BuildingModel> Function(String)? buildingLoader;
  final EventJourneyStore? store;
  final JourneyStepBuilder? outdoorBuilder, poiBuilder, indoorBuilder;
  @override
  State<EventJourneyPage> createState() => _EventJourneyPageState();
}

class _EventJourneyPageState extends State<EventJourneyPage> {
  late final _store = widget.store ?? PreferencesEventJourneyStore();
  late Future<BuildingModel> _building = _read();
  bool _atBuilding = false, _completed = false, _opening = false;
  bool _returningToEvent = false;
  VisitorEvent get event => widget.event;
  bool get _hasPoi => event.poiId?.trim().isNotEmpty == true;
  String get _key =>
      '${event.buildingId}/${event.poiId}/${event.id ?? event.title}';
  Future<BuildingModel> _read() async {
    try {
      _atBuilding = await _store.reachedBuilding(_key);
    } catch (_) {
      /* Local storage must not block navigation. */
    }
    final id = event.buildingId;
    if (id == null || id.isEmpty) throw StateError('Missing building');
    BuildingModel building;
    if (widget.buildingLoader != null) {
      building = await widget.buildingLoader!(id);
    } else {
      final response = await AppDependencies.dioClient.dio.get<Object?>(
        '/api/v1/buildings/${Uri.encodeComponent(id)}',
      );
      final body = ApiResponseDecoder.tryDecodeMap(response.data);
      final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
      if (body?['success'] != true || data == null) {
        throw StateError('Invalid building');
      }
      building = BuildingModel.fromJson(data);
    }
    if (building.id != id) throw StateError('Wrong building');
    return building;
  }

  Future<void> _save(bool reached) async {
    try {
      await _store.save(_key, reached);
    } catch (_) {
      /* The current journey remains usable. */
    }
  }

  Future<void> _arrived() async {
    if (!_hasPoi) {
      await _finishBuildingOnly();
      return;
    }
    await _save(true);
    if (mounted) setState(() => _atBuilding = true);
  }

  Future<void> _finishBuildingOnly() async {
    if (_returningToEvent) return;
    _returningToEvent = true;
    await _save(false);
    if (!mounted) return;
    // Return to the event detail that opened this journey, not a second
    // confirmation page. Building arrival does not imply indoor arrival.
    if (Navigator.of(context).canPop()) {
      AppTopNotification.showInfo(
        context,
        'Đã đến tòa nhà. Xem địa điểm tổ chức trong thông tin sự kiện.',
      );
      Navigator.of(context).pop();
    }
  }

  Future<void> _outdoor(BuildingModel building) async {
    if (_opening) return;
    setState(() => _opening = true);
    final arrived = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (routeContext) =>
            widget.outdoorBuilder?.call(
              building,
              () => Navigator.pop(routeContext, true),
            ) ??
            HomePage.buildingPreview(
              building: building,
              startDirections: true,
              autoStartNavigation: true,
              journeyTitle: event.title,
              onBuildingArrived: () => Navigator.pop(routeContext, true),
            ),
      ),
    );
    if (!mounted) return;
    setState(() => _opening = false);
    if (arrived == true) await _arrived();
  }

  Future<void> _indoor(BuildingModel building) async {
    if (_opening) return;
    setState(() => _opening = true);
    final completed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (routeContext) =>
            widget.indoorBuilder?.call(
              building,
              () => Navigator.pop(routeContext, true),
            ) ??
            VisitorEventBuildingPage(
              buildingId: building.id,
              poiId: event.poiId,
              loader: (_) async => building,
              openDirections: true,
              journeyTitle: event.title,
              onJourneyCompleted: () => Navigator.pop(routeContext, true),
            ),
      ),
    );
    if (!mounted) return;
    setState(() => _opening = false);
    if (completed == true) {
      await _save(false);
      if (mounted) setState(() => _completed = true);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<BuildingModel>(
    future: _building,
    builder: (context, snapshot) {
      final building = snapshot.data;
      if (building != null && _atBuilding && !_hasPoi) {
        if (!_returningToEvent) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) unawaited(_finishBuildingOnly());
          });
        }
        return const SizedBox.shrink();
      }
      if (building != null && _atBuilding && _hasPoi && !_completed) {
        return widget.poiBuilder?.call(building, () => _indoor(building)) ??
            VisitorPoiDetailPage(
              poi: VisitorPoi(
                id: event.poiId!,
                name: event.location.split(' · ').first,
                buildingId: building.id,
                buildingName: building.name,
              ),
              building: building,
              journeyTitle: event.title,
              onDirections: () => _indoor(building),
              directionsLabel: 'Chỉ đường đến sự kiện',
            );
      }
      return BuildingSkyBackground(
        child: DashVisitorScaffold(
          background: null,
          backgroundColor: Colors.transparent,
          modern: true,
          appBar: AppBar(title: const Text('Hành trình đến sự kiện')),
          body: snapshot.hasError
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Chưa tải được tòa nhà tổ chức.'),
                      TextButton(
                        onPressed: () => setState(() {
                          _building = _read();
                        }),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  ),
                )
              : building == null
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        _completed
                            ? 'Đã hoàn thành hành trình'
                            : _atBuilding
                            ? 'Bạn đã đến ${building.name}'
                            : 'Đến sự kiện',
                        style: const TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        event.title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        '${building.name}\n${event.location}',
                        style: const TextStyle(height: 1.6),
                      ),
                      const SizedBox(height: 24),
                      if (_completed) ...[
                        FilledButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Xem thông tin sự kiện'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Kết thúc chỉ đường'),
                        ),
                      ] else ...[
                        Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(
                                    Icons.apartment_outlined,
                                    color: WfDashColors.primary,
                                    size: 22,
                                  ),
                                  title: const Text('1. Đến trung tâm'),
                                  subtitle: Text(building.name),
                                ),
                                const Divider(indent: 48),
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: const Icon(
                                    Icons.location_on_outlined,
                                    color: WfDashColors.primary,
                                    size: 22,
                                  ),
                                  title: const Text('2. Đến sự kiện'),
                                  subtitle: Text(event.location),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: _opening || !building.hasCoordinates
                              ? null
                              : () => _outdoor(building),
                          icon: const Icon(Icons.directions_outlined),
                          label: const Text('Chỉ đường đến tòa nhà'),
                        ),
                        if (!building.hasCoordinates)
                          const Text(
                            'Tòa nhà chưa có tọa độ chỉ đường ngoài trời.',
                          ),
                        TextButton(
                          onPressed: _opening
                              ? null
                              : () async {
                                  final yes = await showDialog<bool>(
                                    context: context,
                                    builder: (c) => AlertDialog(
                                      title: const Text(
                                        'Bạn đã ở trong tòa nhà?',
                                      ),
                                      content: Text(building.name),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(c, false),
                                          child: const Text('Chưa đến nơi'),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(c, true),
                                          child: const Text('Tôi đã ở đây'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (yes == true && mounted) await _arrived();
                                },
                          child: const Text('Tôi đã ở trong tòa nhà'),
                        ),
                      ],
                      const SizedBox(height: 16),
                      const Text(
                        'Vào trong nhà? Hãy chọn điểm bắt đầu hoặc quét QR.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: WfDashColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      );
    },
  );
}
