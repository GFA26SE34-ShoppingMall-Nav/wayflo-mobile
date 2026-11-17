import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/network/api_response_decoder.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/notifications/data/notification_source.dart';
import '../data/visitor_offer_source.dart';
import '../data/visitor_event_source.dart';
import 'offer_detail_page.dart';
import 'visitor_event_details_page.dart';
import 'visitor_flow_ui.dart';

/// Resolves only public live content, never management endpoints or guessed IDs.
class NotificationContentPage extends StatefulWidget {
  const NotificationContentPage({
    super.key,
    required this.notification,
    this.loader,
  });
  final WayfloNotification notification;
  final Future<Widget> Function(WayfloNotification)? loader;
  @override
  State<NotificationContentPage> createState() =>
      _NotificationContentPageState();
}

class _NotificationContentPageState extends State<NotificationContentPage> {
  late Future<Widget> _content;
  @override
  void initState() {
    super.initState();
    _content = _load();
  }

  Future<Widget> _load() async {
    if (widget.loader != null) return widget.loader!(widget.notification);
    final n = widget.notification;
    if (n.buildingId?.isNotEmpty != true || n.targetId?.isNotEmpty != true) {
      throw StateError('Missing content context');
    }
    final dio = AppDependencies.dioClient.dio;
    final response = await dio.get<Object?>(
      '/api/v1/buildings/${Uri.encodeComponent(n.buildingId!)}',
    );
    final body = ApiResponseDecoder.tryDecodeMap(response.data);
    final data = ApiResponseDecoder.tryDecodeMap(body?['data']);
    if (body?['success'] != true || data == null) {
      throw StateError('Building unavailable');
    }
    final building = BuildingModel.fromJson(data);
    if (n.targetType == 'PROMOTION') {
      final items = await ApiVisitorOfferSource(dio).live(building);
      final matches = items.where((e) => e.id == n.targetId);
      if (matches.isEmpty) throw StateError('Promotion unavailable');
      return OfferDetailPage(
        offer: matches.first,
        viewSource: ViewSource.notification,
      );
    }
    if (n.targetType == 'BUILDING_EVENT') {
      final items = await ApiVisitorEventSource(dio).live(building);
      final matches = items.where((e) => e.id == n.targetId);
      if (matches.isEmpty) throw StateError('Event unavailable');
      return VisitorEventDetailsPage(
        event: matches.first,
        viewSource: ViewSource.notification,
      );
    }
    throw StateError('Unsupported notification');
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Widget>(
    future: _content,
    builder: (context, snapshot) {
      if (snapshot.hasData) return snapshot.data!;
      return VisitorFlowPage(
        title: 'Nội dung thông báo',
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: snapshot.hasError
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.info_outline,
                        color: WayFloTokens.brandBlue,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Nội dung không còn khả dụng hoặc chưa tải được.',
                        textAlign: TextAlign.center,
                      ),
                      TextButton(
                        onPressed: () => setState(() => _content = _load()),
                        child: const Text('Thử lại'),
                      ),
                    ],
                  )
                : const WayFloLoading(label: 'Đang tải thông báo…'),
          ),
        ),
      );
    },
  );
}
