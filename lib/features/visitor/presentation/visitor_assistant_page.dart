import 'package:wayflo_mobile/core/widgets/liquid_glass_surface.dart';
import 'package:wayflo_mobile/core/widgets/trimmed_input.dart';
import 'assistant_glass_ui.dart';
import 'package:wayflo_mobile/core/analytics/view_source.dart';
import 'package:wayflo_mobile/core/widgets/app_back_button.dart';
import 'package:wayflo_mobile/core/widgets/sheet_scroll_content.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_stream.dart';
import 'package:wayflo_mobile/features/assistant/presentation/assistant_cards.dart';
import 'package:wayflo_mobile/features/assistant/presentation/assistant_feedback.dart';
import 'package:wayflo_mobile/features/assistant/presentation/assistant_history_page.dart';
import 'package:wayflo_mobile/features/assistant/presentation/markdown_text.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/start_point/data/parse_start_point_code.dart';
import 'package:wayflo_mobile/features/start_point/data/qr_image_decoder.dart';
import 'package:wayflo_mobile/features/start_point/presentation/qr_scan_page.dart';
import '../data/visitor_poi_source.dart';
import 'assistant_event_navigation.dart';
import 'visitor_event_details_page.dart';
import 'visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/features/visit_plan/presentation/visit_plan_page.dart';
import 'package:wayflo_mobile/features/visit_plan/presentation/visit_plan_entry.dart';
import 'package:wayflo_mobile/features/visit_plan/data/visit_plan_source.dart';
import 'package:wayflo_mobile/features/visit_plan/data/visit_plan_models.dart';

Widget assistantBuildingDetailsDestination(BuildingModel building) =>
    BuildingDetailsPage(
      building: building,
      backLabel: 'Quay lại trợ lý',
      openedFrom: ViewSource.assistant,
    );

class VisitorChatMessage {
  const VisitorChatMessage(
    this.text, {
    required this.isUser,
    this.reply,
    this.picture,
  });
  final String text;
  final bool isUser;

  /// The photo of a QR the visitor sent, kept for this session only.
  final Uint8List? picture;

  /// The assistant's full answer (cards, buttons, follow-up questions) when it came from the service.
  final AssistantReply? reply;
}

/// Replaces the assistant service with plain text, for tests.
typedef VisitorChatSender =
    Future<String> Function(List<VisitorChatMessage> history);

/// Takes (or picks) the photo of a QR; null when the visitor backs out.
typedef QrPhotoPicker = Future<Uint8List?> Function({required bool camera});

/// The text of the QR in a photo, null when there is none.
typedef QrPhotoReader = Future<String?> Function(Uint8List bytes);

Future<Uint8List?> _takeQrPhoto({required bool camera}) async {
  final file = await ImagePicker().pickImage(
    source: camera ? ImageSource.camera : ImageSource.gallery,
  );
  return file?.readAsBytes();
}

class VisitorAssistantPage extends StatefulWidget {
  const VisitorAssistantPage({
    super.key,
    this.sender,
    this.source,
    this.visitPlans,
    this.buildingId,
    this.locationRequester,
    this.buildingLoader,
    this.qrPhotoPicker = _takeQrPhoto,
    this.qrPhotoReader = decodeQrFromImage,
    this.qrScannerBuilder,
  });
  final Future<AssistantDeviceLocation?> Function()? locationRequester;
  final Future<BuildingModel> Function(String buildingId)? buildingLoader;
  final VisitPlanSource? visitPlans;
  final VisitorChatSender? sender;
  final AssistantSource? source;
  final QrPhotoPicker qrPhotoPicker;
  final QrPhotoReader qrPhotoReader;
  final ScannerBuilder? qrScannerBuilder;

  /// The building the visitor is looking at, read when a message is sent.
  final String? Function()? buildingId;
  @override
  State<VisitorAssistantPage> createState() => _VisitorAssistantPageState();
}

class _VisitorAssistantPageState extends State<VisitorAssistantPage> {
  static const _welcome = VisitorChatMessage(
    'Chào bạn 👋 Mình là trợ lý WayFlo. Mình có thể giúp bạn tìm cửa hàng, xem giờ mở cửa, sự kiện và chỉ đường trong tòa nhà.',
    isUser: false,
  );
  static const _starters = [
    'Có quán cà phê nào không?',
    'Hôm nay có sự kiện gì?',
    'Gợi ý chỗ ăn uống',
  ];
  final _text = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  final List<VisitorChatMessage> _messages = [_welcome];
  bool _sending = false;
  AssistantReply? _draft;
  bool _rewriting = false;
  String? _visitRouteMode;
  bool _openedFromHistory = false;
  bool _typingCode = false;
  bool _locationBusy = false;
  String? _locationNotice;

  /// The options picked so far in a question that allows several, and which question they belong to.
  final List<String> _picked = [];
  String? _pickedFor;
  String? _error, _conversationId;
  int _generation = 0;

  /// The visitor's rating of each answer (by its messageId) and the ones being sent.
  final Map<String, AssistantFeedback> _ratings = {};
  final Set<String> _rating = {};

  AssistantSource get _source => widget.source ?? AppDependencies.assistant;

  @override
  void dispose() {
    _generation++;
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _dropDraft() {
    _draft = null;
    _rewriting = false;
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        unawaited(
          _scroll.animateTo(
            _scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  Future<VisitorChatMessage> _ask(
    List<VisitorChatMessage> conversation, {
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
    AssistantDeviceLocation? location,
    required int generation,
  }) async {
    final sender = widget.sender;
    if (sender != null) {
      return VisitorChatMessage(await sender(conversation), isUser: false);
    }
    final history = [
      for (final m in conversation.sublist(0, conversation.length - 1))
        if (!identical(m, _welcome))
          AssistantTurn(fromVisitor: m.isUser, text: m.text),
    ];
    final message = event is AssistantStartEvent ? '' : conversation.last.text;
    final context = AssistantContext(
      buildingId: widget.buildingId?.call(),
      routeMode: _visitRouteMode,
      location: location,
      capabilities: const [AssistantContext.qrStart, 'LOCATION'],
    );
    final source = _source;
    if (source is! AssistantStreamSource) {
      final answer = await source.chat(
        message,
        history: history,
        conversationId: _conversationId,
        context: context,
        replyTo: replyTo,
        event: event,
      );
      return VisitorChatMessage(answer.reply, isUser: false, reply: answer);
    }
    final events = (source as AssistantStreamSource).chatStream(
      message,
      history: history,
      conversationId: _conversationId,
      context: context,
      replyTo: replyTo,
      event: event,
    );
    void show(AssistantReply draft) {
      if (!mounted || generation != _generation) return;
      final kept = _draft;
      if (_rewriting &&
          kept != null &&
          draft.reply.length < kept.reply.length &&
          draft.cards.isEmpty &&
          draft.suggestions.isEmpty) {
        return;
      }
      setState(() {
        _draft = draft;
        _rewriting = false;
      });
      _scrollDown();
    }

    AssistantReply? done;
    try {
      await for (final update in events) {
        switch (update) {
          case AssistantStreamPartial(:final reply):
            show(reply);
          case AssistantStreamReset():
            if (mounted && generation == _generation && _draft != null) {
              setState(() => _rewriting = true);
              _scrollDown();
            }
          case AssistantStreamDone(:final reply):
            done = reply;
        }
      }
      if (done == null) throw StateError('empty response');
      return VisitorChatMessage(done.reply, isUser: false, reply: done);
    } finally {
      if (mounted && generation == _generation) _dropDraft();
    }
  }

  /// The option tapped, or the QR sent, for the message being sent; kept so that a retry sends the same thing.
  AssistantReplyTo? _replyTo;
  AssistantEvent? _event;

  Future<void> _send({
    String? suggestion,
    bool retry = false,
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
    Uint8List? picture,
  }) async {
    if (_sending || _locationBusy) return;
    final text = event is AssistantStartEvent
        ? 'Mã QR · ${formatStartPointCode(event.code)}'
        : (suggestion ?? _text.text).trim();
    if (!retry && text.isEmpty) return;
    if (!retry) {
      _replyTo = replyTo;
      _event = event;
    }
    final generation = ++_generation;
    setState(() {
      _dropDraft();
      if (!retry) {
        _messages.add(VisitorChatMessage(text, isUser: true, picture: picture));
      }
      _sending = true;
      _error = null;
      _typingCode = false;
      // A photo is not a message: what the visitor was typing stays.
      if (!retry && event == null) _text.clear();
    });
    _scrollDown();
    try {
      final answer = await _ask(
        List.unmodifiable(_messages),
        replyTo: _replyTo,
        event: _event,
        generation: generation,
      );
      if (!mounted || generation != _generation) return;
      if (answer.text.trim().isEmpty) throw StateError('empty response');
      setState(() {
        _conversationId = answer.reply?.conversationId ?? _conversationId;
        _messages.add(answer);
        unawaited(_refreshVisits());
        _sending = false;
      });
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() {
        _sending = false;
        _error = error is AppException
            ? error.message
            : 'Chưa nhận được phản hồi. Bạn thử gửi lại nhé.';
      });
    }
    _scrollDown();
  }

  void _enterArea() {
    _text.text = 'Tìm trung tâm gần ';
    _text.selection = TextSelection.collapsed(offset: _text.text.length);
    _focus.requestFocus();
  }

  Future<void> _requestAssistantLocation() async {
    if (_sending || _locationBusy) return;
    final use = await showAssistantGlassSheet<bool>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: SheetScrollContent(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          header: [
            const Icon(
              Icons.location_on_outlined,
              size: 28,
              color: WayFloTokens.brandBlue,
            ),
            const SizedBox(height: 16),
            Text(
              'Tìm quanh bạn',
              textAlign: TextAlign.center,
              style: WayFloTypography.title2,
            ),
            const SizedBox(height: 12),
          ],
          children: [
            const Text(
              'Dùng vị trí để gợi ý trung tâm gần bạn.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Chỉ dùng khi bạn yêu cầu.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: WayFloButton(
                label: 'Cho phép vị trí',
                onPressed: () => Navigator.pop(sheetContext, true),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(sheetContext, false),
              child: const Text('Nhập khu vực'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || use == null) return;
    if (!use) {
      _enterArea();
      return;
    }
    final generation = _generation;
    setState(() {
      _locationBusy = true;
      _locationNotice = null;
    });
    AssistantDeviceLocation? fix;
    try {
      if (widget.locationRequester != null) {
        fix = await widget.locationRequester!();
      } else if (await Geolocator.isLocationServiceEnabled()) {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.always ||
            permission == LocationPermission.whileInUse) {
          final p = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 15),
            ),
          );
          fix = AssistantDeviceLocation(
            latitude: p.latitude,
            longitude: p.longitude,
            accuracyM: p.accuracy,
            at: p.timestamp,
          );
        }
      }
    } catch (_) {
      /* Area entry remains available; no location logging. */
    }
    if (!mounted || generation != _generation) return;
    setState(() => _locationBusy = false);
    if (fix?.usable != true) {
      setState(
        () =>
            _locationNotice = 'Chưa lấy được vị trí. Bạn có thể nhập khu vực.',
      );
      _enterArea();
      return;
    }
    final lastUser = _messages.lastIndexWhere((m) => m.isUser);
    if (lastUser < 0) return;
    final request = ++_generation;
    setState(() {
      _dropDraft();
      _sending = true;
      _error = null;
    });
    try {
      final answer = await _ask(
        List.unmodifiable(_messages.take(lastUser + 1)),
        replyTo: _replyTo,
        event: _event,
        location: fix,
        generation: request,
      );
      if (!mounted || request != _generation) return;
      if (answer.text.trim().isEmpty) throw StateError('empty response');
      setState(() {
        _conversationId = answer.reply?.conversationId ?? _conversationId;
        _messages.add(answer);
        unawaited(_refreshVisits());
        _sending = false;
      });
    } catch (_) {
      if (mounted && request == _generation) {
        setState(() {
          _sending = false;
          _locationNotice =
              'Chưa gửi được vị trí. Bạn có thể nhập khu vực hoặc thử lại.';
        });
      }
    }
    _scrollDown();
  }

  /// Says where the visitor stands: a photo of the QR sticker (taken now or picked), or its code typed in the box.
  Future<void> _openQrSheet() async {
    if (_sending || _locationBusy) return;
    _focus.unfocus();
    final way = await showAssistantGlassSheet<AssistantQrSource>(
      context: context,
      builder: (_) => const AssistantQrSourceSheet(),
    );
    if (way == null || !mounted) return;
    if (way == AssistantQrSource.typed) {
      setState(() => _typingCode = true);
      _focus.requestFocus();
      return;
    }
    if (way == AssistantQrSource.camera) {
      await _scanQrCamera();
      return;
    }
    await _sendQrPhoto(camera: false);
  }

  /// Opens the live camera QR scanner (works on mobile and web browsers via getUserMedia).
  Future<void> _scanQrCamera() async {
    final code = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => QrScanPage(
          scannerBuilder: widget.qrScannerBuilder,
          pickImage: () => widget.qrPhotoPicker(camera: false),
          readImage: widget.qrPhotoReader,
        ),
      ),
    );
    if (code == null || !mounted) return;
    await _send(
      event: AssistantStartEvent(code: code, via: 'PHOTO'),
    );
  }

  /// Reads the QR on the phone and sends only its code: the photo itself never leaves the device.
  Future<void> _sendQrPhoto({required bool camera}) async {
    final Uint8List? bytes;
    try {
      bytes = await widget.qrPhotoPicker(camera: camera);
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(context, 'Không mở được ảnh đã chọn.');
      }
      return;
    }
    if (bytes == null || !mounted) return;
    final raw = await widget.qrPhotoReader(bytes);
    if (!mounted) return;
    final code = parseStartPointCode(raw);
    if (code == null) {
      AppTopNotification.showError(
        context,
        raw == null
            ? 'Không tìm thấy mã QR trong ảnh. Chụp gần hơn, đủ sáng, hoặc gõ mã in dưới tem nhé.'
            : 'Đây không phải mã QR điểm bắt đầu của WayFlo.',
      );
      return;
    }
    await _send(
      event: AssistantStartEvent(code: code, via: camera ? 'PHOTO' : 'UPLOAD'),
      picture: bytes,
    );
  }

  void _newChat() {
    _openedFromHistory = false;
    _generation++;
    setState(() {
      _dropDraft();
      _canonicalVisits.clear();
      _messages
        ..clear()
        ..add(_welcome);
      _sending = false;
      _error = null;
      _conversationId = null;
      _visitRouteMode = null;
      _replyTo = null;
      _event = null;
      _typingCode = false;
      _locationBusy = false;
      _locationNotice = null;
      _ratings.clear();
      _rating.clear();
      _text.clear();
    });
  }

  /// Tap on a thumb: the same one again takes the rating back; thumbs down asks why first.
  Future<void> _rate(String messageId, AssistantRating tapped) async {
    final conversationId = _conversationId;
    if (conversationId == null || _rating.contains(messageId)) return;
    final before = _ratings[messageId];
    AssistantFeedback? next;
    if (before?.rating == tapped) {
      next = null;
    } else if (tapped == AssistantRating.like) {
      next = const AssistantFeedback(AssistantRating.like);
    } else {
      next = await askWhatWentWrong(context);
      if (!mounted || conversationId != _conversationId) return;
    }
    // Lit at once, then sent; put back as it was when sending fails.
    setState(() {
      if (next == null) {
        _ratings.remove(messageId);
      } else {
        _ratings[messageId] = next;
      }
      _rating.add(messageId);
    });
    try {
      await _source.sendFeedback(conversationId, messageId, next);
      if (!mounted) return;
      setState(() => _rating.remove(messageId));
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _rating.remove(messageId);
        if (conversationId != _conversationId) return;
        if (before == null) {
          _ratings.remove(messageId);
        } else {
          _ratings[messageId] = before;
        }
      });
      AppTopNotification.showError(context, 'Chưa gửi được đánh giá');
    }
  }

  /// Lists the earlier conversations; the one picked comes back into the chat, to carry on with it.
  Future<void> _openHistory() async {
    _focus.unfocus();
    final page = AssistantHistoryPage(source: _source);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : WayFloTokens.motionFast;
    // On iOS, fade in the full-width search field instead of sliding it
    // through the edge of the screen.
    final route = Theme.of(context).platform == TargetPlatform.iOS
        ? PageRouteBuilder<Object>(
            pageBuilder: (_, _, _) => page,
            transitionDuration: duration,
            reverseTransitionDuration: duration,
            transitionsBuilder: (_, animation, _, child) =>
                FadeTransition(opacity: animation, child: child),
          )
        : MaterialPageRoute<Object>(builder: (_) => page);
    final picked = await Navigator.of(context).push(route);
    if (picked == null || !mounted) return;
    if (picked == true) {
      _newChat();
      return;
    }
    if (picked is! AssistantConversationSummary) return;
    _openedFromHistory = true;
    final generation = ++_generation;
    setState(() {
      _dropDraft();
      _sending = true;
      _error = null;
    });
    try {
      final conversation = await _source.conversation(picked.conversationId);
      if (!mounted || generation != _generation) return;
      setState(() {
        _canonicalVisits.clear();
        _messages
          ..clear()
          ..add(_welcome)
          ..addAll([
            for (final m in conversation.messages)
              VisitorChatMessage(m.text, isUser: m.fromVisitor, reply: m.reply),
          ]);
        _conversationId = conversation.conversationId;
        _ratings
          ..clear()
          ..addAll({
            for (final m in conversation.messages)
              if (m.reply?.messageId case final id? when m.feedback != null)
                id: m.feedback!,
          });
        _rating.clear();
        _sending = false;
        _text.clear();
      });
      unawaited(_refreshVisits());
      _scrollDown();
    } catch (error) {
      if (!mounted || generation != _generation) return;
      setState(() => _sending = false);
      AppTopNotification.showError(
        context,
        error is AppException
            ? error.message
            : 'Chưa mở được cuộc trò chuyện. Bạn thử lại nhé.',
      );
    }
  }

  Future<void> _openCard(AssistantCard card) async {
    switch (card) {
      case AssistantPoiCard():
        await Navigator.of(context).push<void>(
          MaterialPageRoute(
            builder: (_) => VisitorPoiDetailPage(
              viewSource: ViewSource.assistant,
              poi: VisitorPoi(
                id: card.poiId,
                name: card.title,
                buildingId: card.buildingId,
                buildingName: card.buildingName,
                floorId: card.floorId,
                floorName: card.floorName,
                spaceId: card.spaceId,
                placed: card.spaceId != null,
              ),
              categoryName: card.category,
              imageUrl: card.imageUrl,
              hours: card.hoursToday,
            ),
          ),
        );
      case AssistantEventCard():
        await _openEvent(card);
      case AssistantBuildingCard():
        await _openBuildingDetails(card.buildingId!);
      case AssistantAmenityCard():
        await _openMap(card.buildingId!, spaceId: card.spaceId);
      case AssistantItineraryCard():
        await _openVisit(card);
      case AssistantRouteCard():
        await _openMap(
          card.buildingId!,
          route: PreparedRoute(
            destination: RouteDestination(
              poiId: card.toPoiId,
              name: card.title,
              floorTitle: card.toFloorName,
              to: card.toPoiId == null ? card.to : null,
            ),
            start: StartPoint(
              endpoint: card.from,
              title: card.fromLabel ?? 'Điểm bạn đang đứng',
            ),
            mode: card.mode,
          ),
        );
    }
  }

  /// A building recommendation is informational, so it opens the canonical
  /// detail route. Indoor Map remains the destination of an explicit map or
  /// directions action from that page.
  Future<void> _openBuildingDetails(String buildingId) async {
    try {
      final building = widget.buildingLoader == null
          ? await _loadBuilding(buildingId)
          : await widget.buildingLoader!(buildingId);
      if (building.id != buildingId) throw StateError('Invalid building');
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => assistantBuildingDetailsDestination(building),
        ),
      );
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Chưa mở được chi tiết tòa nhà. Vui lòng thử lại.',
        );
      }
    }
  }

  Future<BuildingModel> _loadBuilding(String buildingId) async {
    final response = await AppDependencies.dioClient.dio
        .get<Map<String, dynamic>>('/api/v1/buildings/$buildingId');
    final data = response.data?['data'];
    if (data is! Map<String, dynamic>) throw StateError('Invalid building');
    return BuildingModel.fromJson(data);
  }

  /// Event cards from chat use the same detail destination as Search and the
  /// event feed. The API enrichment is best-effort so a temporary network
  /// failure never turns a valid assistant card into a dead end.
  Future<void> _openEvent(AssistantEventCard card) async {
    Map<String, dynamic>? detail;
    final buildingId = card.buildingId;
    if (buildingId != null) {
      try {
        final response = await AppDependencies.dioClient.dio
            .get<Map<String, dynamic>>(
              '/api/v1/buildings/$buildingId/events/live/${card.eventId}',
            );
        detail = response.data?['data'] as Map<String, dynamic>?;
      } catch (_) {
        // The card already contains enough information for the canonical page.
      }
    }
    if (!mounted) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => VisitorEventDetailsPage(
          event: visitorEventFromAssistant(card, detail: detail),
          viewSource: ViewSource.assistant,
        ),
      ),
    );
  }

  final Map<String, VisitPlan> _canonicalVisits = {};

  Future<void> _refreshVisits() async {
    if (!_messages.any(
      (m) =>
          m.reply?.cards.whereType<AssistantItineraryCard>().any(
            (c) => c.planId != null,
          ) ??
          false,
    )) {
      return;
    }
    try {
      final generation = _generation;
      final plans =
          await (widget.visitPlans ??
                  ApiVisitPlanSource(AppDependencies.dioClient.dio))
              .list();
      if (mounted && generation == _generation) {
        setState(() {
          _canonicalVisits.clear();
          _canonicalVisits.addEntries(plans.map((p) => MapEntry(p.id, p)));
        });
      }
    } catch (_) {
      /* A failed refresh never replaces a visible plan with stale data. */
    }
  }

  AssistantItineraryCard _currentVisit(AssistantItineraryCard card) {
    final plan = _canonicalVisits[card.planId];
    if (plan == null) return card;
    return AssistantCard.fromJson({
          ...plan.json,
          'type': 'ITINERARY',
          'title': 'Lộ trình hiện tại',
          'subtitle': 'Đã đồng bộ · bản ${plan.version}',
          'planVersion': plan.version,
          if (card.planVersion == plan.version && card.proposalId != null)
            'proposalId': card.proposalId,
        })!
        as AssistantItineraryCard;
  }

  bool _olderVisit(AssistantItineraryCard card) {
    final same = _messages
        .expand((m) => m.reply?.cards ?? <AssistantCard>[])
        .whereType<AssistantItineraryCard>()
        .where(
          (c) =>
              (c.planId ?? c.itineraryId) == (card.planId ?? card.itineraryId),
        );
    return same.isNotEmpty && !identical(same.last, card);
  }

  Future<void> _openVisit(AssistantItineraryCard card) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => VisitPlanPage(
          planId: card.planId ?? card.itineraryId,
          proposalId: card.proposalId,
          assistant: _source,
          source: widget.visitPlans,
        ),
      ),
    );
    await _refreshVisits();
  }

  Future<void> _createVisit() async {
    if (_sending || _locationBusy) return;
    final brief = await showVisitBrief(context);
    if (brief != null && mounted) {
      _visitRouteMode = brief.routeMode;
      await _send(suggestion: brief.message);
    }
  }

  /// Opens the building's map, centred on a place when there is one, or showing a route worked out in chat.
  Future<void> _openMap(
    String buildingId, {
    String? poiId,
    String? spaceId,
    PreparedRoute? route,
  }) async {
    try {
      final building = widget.buildingLoader == null
          ? await _loadBuilding(buildingId)
          : await widget.buildingLoader!(buildingId);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Building3DPage(
            building: building,
            initialPoiId: poiId,
            initialSpaceId: spaceId,
            preparedRoute: route,
            openedFrom: ViewSource.assistant,
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Chưa mở được bản đồ tòa nhà. Vui lòng thử lại.',
        );
      }
    }
  }

  bool get _hasConversation => _messages.length > 1 || _sending || _typingCode;

  void _backToAssistant() {
    FocusScope.of(context).unfocus();
    final returnToHistory = _openedFromHistory;
    _newChat();
    if (returnToHistory) unawaited(_openHistory());
  }

  @override
  Widget build(BuildContext context) {
    final page = _buildChat(context);
    if (!LiquidGlassPerformanceScope.preferFlutterOnly(context)) return page;
    // The chat is a Flutter surface; UIKit interceptors can split its layers
    // while an opaque sheet animates above it.
    return LiquidGlassPerformanceScope(
      allowBackdropBlur: false,
      interceptPointers: false,
      child: page,
    );
  }

  Widget _buildChat(BuildContext context) => PopScope(
    canPop: !_hasConversation,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop && _hasConversation) _backToAssistant();
    },
    child: Scaffold(
      backgroundColor: WayFloTokens.bgPrimary,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              WayFloTokens.selectedFill,
              WayFloTokens.glassTint,
              WayFloTokens.bgPrimary,
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: WayFloTokens.pageInset,
                  vertical: WayFloTokens.space8,
                ),
                child: Row(
                  children: [
                    AppBackButton(
                      onPressed: _hasConversation
                          ? _backToAssistant
                          : () => Navigator.maybePop(context),
                    ),
                    const Expanded(
                      child: Text(
                        'Trợ lý WayFlo',
                        textAlign: TextAlign.center,
                        style: WayFloTypography.headline,
                      ),
                    ),
                    AssistantGlassIconButton(
                      label: 'Buổi đi đã lưu',
                      icon: Icons.route_outlined,
                      size: WayFloTokens.minimumTouchTarget,
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => const SavedVisitPlansPage(),
                        ),
                      ),
                    ),
                    const SizedBox(width: WayFloTokens.space8),
                    AssistantGlassIconButton(
                      label: 'Lịch sử trò chuyện',
                      icon: Icons.history_rounded,
                      size: WayFloTokens.minimumTouchTarget,
                      onPressed: _openHistory,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: _scroll,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  children: [
                    if (_messages.length == 1 &&
                        identical(_messages.first, _welcome) &&
                        !_sending)
                      _welcomePanel(),
                    for (var i = 0; i < _messages.length; i++)
                      if (!identical(_messages[i], _welcome))
                        _bubble(
                          _messages[i],
                          latest: i == _messages.length - 1,
                        ),
                    if (_locationBusy)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(
                          child: WayFloLoading(label: 'Đang xử lý…'),
                        ),
                      ),
                    if (_locationNotice != null)
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_locationNotice!),
                            Wrap(
                              children: [
                                TextButton(
                                  onPressed: _enterArea,
                                  child: const Text('Nhập khu vực'),
                                ),
                                TextButton(
                                  onPressed: () => Geolocator.openAppSettings(),
                                  child: const Text('Mở cài đặt'),
                                ),
                                TextButton(
                                  onPressed: _requestAssistantLocation,
                                  child: const Text('Thử lại'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    if (_draft case final draft? when _sending)
                      _bubble(
                        VisitorChatMessage(
                          draft.reply,
                          isUser: false,
                          reply: draft,
                        ),
                        latest: true,
                        partial: true,
                      ),
                    if (_sending && (_draft == null || _rewriting))
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: VisitorTypingIndicator(),
                      ),
                    if (_error != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(_error!, style: WayFloTypography.footnote),
                          TextButton.icon(
                            onPressed: () => _send(retry: true),
                            icon: const Icon(Icons.refresh, size: 16),
                            label: const Text('Gửi lại'),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: WayFloTokens.bgPrimary,
                  border: Border(
                    top: BorderSide(color: WayFloTokens.borderSubtle),
                  ),
                ),
                child: Padding(
                  key: const ValueKey('assistant-composer'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: WayFloTokens.space12,
                    vertical: WayFloTokens.space8,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      AssistantGlassIconButton(
                        label: 'Gửi ảnh mã QR',
                        icon: Icons.qr_code_2_rounded,
                        size: WayFloTokens.minimumTouchTarget,
                        onPressed: _sending || _locationBusy
                            ? null
                            : _openQrSheet,
                      ),
                      const SizedBox(width: WayFloTokens.space8),
                      Expanded(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: WayFloTokens.bgPrimary,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: WayFloTokens.borderSubtle,
                            ),
                          ),
                          child: TrimmedInput(
                            child: TextField(
                              controller: _text,
                              focusNode: _focus,
                              minLines: 1,
                              maxLines: 4,
                              maxLength: 2000,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _send(),
                              style: WayFloTypography.body,
                              decoration: InputDecoration(
                                hintText: _typingCode
                                    ? 'Gõ mã in dưới tem, ví dụ K7Q2-M9XP'
                                    : 'Hỏi Trợ lý WayFlo…',
                                hintMaxLines: 1,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: WayFloTokens.space16,
                                  vertical: WayFloTokens.space12,
                                ),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                filled: false,
                                counterText: '',
                                hintStyle: WayFloTypography.subheadline
                                    .copyWith(
                                      color: WayFloTokens.textSecondary,
                                    ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: WayFloTokens.space8),
                      SizedBox.square(
                        dimension: WayFloTokens.minimumTouchTarget,
                        child: IconButton.filled(
                          tooltip: 'Gửi tin nhắn',
                          style: IconButton.styleFrom(
                            backgroundColor: WayFloTokens.actionBlue,
                            foregroundColor: WayFloTokens.bgPrimary,
                            padding: EdgeInsets.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: const CircleBorder(),
                          ),
                          onPressed: _sending || _locationBusy
                              ? null
                              : () => _send(),
                          icon: const Icon(Icons.arrow_upward_rounded),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _welcomePanel() => Column(
    children: [
      const SizedBox(height: WayFloTokens.space40),
      const Icon(
        Icons.auto_awesome_rounded,
        size: WayFloTokens.space32,
        color: WayFloTokens.brandBlue,
      ),
      const SizedBox(height: WayFloTokens.space24),
      const Text(
        'Bạn muốn khám phá gì?',
        textAlign: TextAlign.center,
        style: WayFloTypography.title2,
      ),
      const SizedBox(height: WayFloTokens.space8),
      const Text(
        'Tìm địa điểm, sự kiện và đường đi',
        textAlign: TextAlign.center,
        style: WayFloTypography.subheadline,
      ),
      const SizedBox(height: WayFloTokens.space24),
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: _sending ? null : _createVisit,
          icon: const Icon(Icons.route_outlined),
          label: const Text('Lên lộ trình'),
        ),
      ),
      const SizedBox(height: WayFloTokens.space32),
      WayFloGroupedSection(
        children: [
          for (final (index, icon, label) in [
            (0, Icons.local_cafe_outlined, 'Tìm quán cà phê'),
            (2, Icons.restaurant_rounded, 'Gợi ý chỗ ăn uống'),
            (1, Icons.calendar_month_outlined, 'Hôm nay có sự kiện gì?'),
          ])
            WayFloListRow(
              icon: icon,
              title: label,
              onTap: () => _send(suggestion: _starters[index]),
            ),
        ],
      ),
    ],
  );

  Widget _chips(List<String> labels, {bool enabled = true}) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final label in labels)
        WayFloFilterChip(
          label: MarkdownText.plain(label),
          selected: false,
          onSelected: enabled
              ? (_) => _send(suggestion: MarkdownText.plain(label))
              : null,
        ),
    ],
  );

  Widget _bubble(
    VisitorChatMessage message, {
    required bool latest,
    bool partial = false,
  }) {
    final reply = message.reply;
    final places = [
      for (final card in reply?.cards ?? const <AssistantCard>[])
        if (card is! AssistantRouteCard && card is! AssistantItineraryCard)
          card,
    ];
    final clarify = partial || (latest && !_sending) ? reply?.clarify : null;
    final options = clarify?.options ?? const <AssistantClarifyOption>[];
    // The question's options are its own buttons: a suggestion saying the same is not shown twice.
    final suggestions = [
      for (final s in reply?.suggestions ?? const <String>[])
        if (!options.any((o) => o.label == s)) s,
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: message.isUser
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      children: [
        if (!message.isUser) ...[
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Icon(
              Icons.auto_awesome_outlined,
              size: 18,
              color: WayFloTokens.brandBlue,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Flexible(
          fit: message.isUser ? FlexFit.loose : FlexFit.tight,
          child: Container(
            margin: const EdgeInsets.only(bottom: 14),
            constraints: BoxConstraints(
              maxWidth: message.isUser
                  ? MediaQuery.sizeOf(context).width * 0.82
                  : 560,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: message.isUser
                        ? WayFloTokens.actionBlue
                        : Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(message.isUser ? 18 : 4),
                      bottomRight: Radius.circular(message.isUser ? 4 : 18),
                    ),
                    border: message.isUser
                        ? null
                        : Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                  ),
                  child: message.isUser
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (message.picture != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.memory(
                                    message.picture!,
                                    width: 120,
                                    height: 120,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            Text(message.text, style: _bubbleStyle(true)),
                          ],
                        )
                      : MarkdownText(message.text, style: _bubbleStyle(false)),
                ),
                if (reply != null) ...[
                  // A route is the answer itself: shown whole, with its button, before the other cards.
                  for (final route
                      in reply.cards.whereType<AssistantRouteCard>())
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: AssistantRouteTile(
                        card: route,
                        onOpen: () => unawaited(_openCard(route)),
                      ),
                    ),
                  for (final visit
                      in reply.cards.whereType<AssistantItineraryCard>())
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: visit.planId != null
                          ? VisitPlanSummary(
                              card: _currentVisit(visit),
                              compact: _olderVisit(visit),
                              onOpen: () =>
                                  unawaited(_openVisit(_currentVisit(visit))),
                            )
                          : AssistantItineraryTile(
                              card: visit,
                              onOpenStop: (stop) => unawaited(
                                _openMap(visit.buildingId!, poiId: stop.poiId),
                              ),
                              // Only the latest card changes the plan; an older one shows how it was.
                              onAction: latest && !_sending
                                  ? (action) => _send(
                                      suggestion: action.label,
                                      event: AssistantVisitAction(action.value),
                                    )
                                  : null,
                            ),
                    ),
                  if (places.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: AssistantCardShelf(
                        cards: places,
                        onTap: (card) => unawaited(_openCard(card)),
                      ),
                    ),
                  if (reply.messageId case final id?
                      when _conversationId != null)
                    AssistantFeedbackBar(
                      value: _ratings[id],
                      busy: _rating.contains(id),
                      onTap: (rating) => unawaited(_rate(id, rating)),
                    ),
                  if (clarify != null &&
                      clarify.multi &&
                      options.isNotEmpty &&
                      !partial)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _multiChoice(clarify),
                    ),
                  if (clarify != null && !clarify.multi && options.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final option in options)
                            FilledButton.tonal(
                              style:
                                  FilledButton.styleFrom(
                                    backgroundColor: option.opensQrSheet
                                        ? WayFloTokens.actionBlue
                                        : WayFloTokens.selectedFill,
                                    foregroundColor: option.opensQrSheet
                                        ? WayFloTokens.bgPrimary
                                        : WayFloTokens.brandBlue,
                                    side: option.opensQrSheet
                                        ? BorderSide.none
                                        : const BorderSide(
                                            color: WayFloTokens.lightAccent,
                                          ),
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 10,
                                    ),
                                    shape: const StadiumBorder(),
                                  ).copyWith(
                                    backgroundBuilder:
                                        (context, states, child) =>
                                            child ?? const SizedBox.shrink(),
                                  ),
                              onPressed: partial
                                  ? null
                                  : option.action == 'REQUEST_LOCATION'
                                  ? (_locationBusy
                                        ? null
                                        : _requestAssistantLocation)
                                  : option.opensQrSheet
                                  ? _openQrSheet
                                  : option.action ==
                                        AssistantClarifyOption.visit
                                  ? () => _send(
                                      suggestion: option.label,
                                      event: AssistantVisitAction(option.value),
                                    )
                                  : () => _send(
                                      suggestion: option.label,
                                      replyTo: AssistantReplyTo(
                                        clarifyId: clarify.id,
                                        value: option.value,
                                      ),
                                    ),
                              child: option.opensQrSheet
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.qr_code_scanner_rounded,
                                          size: 18,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(option.label),
                                      ],
                                    )
                                  : Text(option.label),
                            ),
                        ],
                      ),
                    ),
                  if ((partial || (latest && !_sending)) &&
                      suggestions.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _chips(suggestions, enabled: !partial),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Keep activity, company and time choices separate; the CTA says what will happen.
  Widget _multiChoice(AssistantClarify clarify) {
    if (_pickedFor != clarify.id) {
      _pickedFor = clarify.id;
      _picked.clear();
    }
    void toggle(AssistantClarifyOption option) => setState(() {
      if (_picked.remove(option.value)) return;
      // One answer per group, except for the wishes.
      if (option.group != null && option.group != 'want') {
        _picked.removeWhere(
          (v) => clarify.options.any(
            (o) => o.value == v && o.group == option.group,
          ),
        );
      }
      _picked.add(option.value);
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final group in clarify.options.map((o) => o.group).toSet()) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 6),
            child: Text(switch (group) {
              'want' => 'Bạn muốn làm gì?',
              'budget' || 'time' => 'Bạn có bao lâu?',
              'company' => 'Bạn đi cùng ai?',
              'accessibility' => 'Nhu cầu di chuyển',
              _ => 'Tùy chọn cho lộ trình',
            }, style: WayFloTypography.headline),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final option in clarify.options.where(
                (o) => o.group == group,
              ))
                WayFloFilterChip(
                  label: option.label,
                  selected: _picked.contains(option.value),
                  onSelected: (_) => toggle(option),
                ),
            ],
          ),
        ],
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _picked.isEmpty
              ? null
              : () {
                  final picked = [
                    for (final o in clarify.options)
                      if (_picked.contains(o.value)) o,
                  ];
                  _send(
                    suggestion: picked.map((o) => o.label).join(', '),
                    replyTo: AssistantReplyTo(
                      clarifyId: clarify.id,
                      values: [for (final o in picked) o.value],
                    ),
                  );
                },
          child: const Text('Lên lộ trình'),
        ),
      ],
    );
  }

  TextStyle _bubbleStyle(bool fromVisitor) => WayFloTypography.body.copyWith(
    color: fromVisitor
        ? WayFloTokens.bgPrimary
        : Theme.of(context).colorScheme.onSurface,
  );
}
