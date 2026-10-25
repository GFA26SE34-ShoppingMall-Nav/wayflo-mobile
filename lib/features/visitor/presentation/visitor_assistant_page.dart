import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/widgets/visitor_tab_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/core/widgets/app_top_notification.dart';
import 'package:wayflo_mobile/core/widgets/discovery_ui.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/assistant/presentation/assistant_cards.dart';
import 'package:wayflo_mobile/features/assistant/presentation/assistant_history_page.dart';
import 'package:wayflo_mobile/features/assistant/presentation/markdown_text.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'package:wayflo_mobile/features/home/presentation/pages/home_page.dart';
import 'package:wayflo_mobile/features/navigation/presentation/controllers/route_controller.dart';
import 'package:wayflo_mobile/features/start_point/data/parse_start_point_code.dart';
import 'package:wayflo_mobile/features/start_point/data/qr_image_decoder.dart';
import '../data/visitor_poi_source.dart';
import 'visitor_poi_detail_page.dart';

enum _ChatChoice { fresh, earlier }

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

enum _QrWay { camera, gallery, typed }

/// Where the phone is, recent enough to send; [ask] may show the permission prompt. Null when it cannot be had.
typedef AssistantLocator =
    Future<AssistantLocation?> Function({required bool ask});

Future<AssistantLocation?> _deviceLocation({required bool ask}) async {
  try {
    final position = await AppDependencies.locationService.recentPosition(
      requestPermission: ask,
      wait: Duration(seconds: ask ? 10 : 5),
    );
    if (position == null) return null;
    final now = DateTime.now();
    return AssistantLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracyM: position.accuracy.isFinite && position.accuracy > 0
          ? position.accuracy
          : null,
      at: position.timestamp.isAfter(now) ? now : position.timestamp,
    );
  } on Object {
    return null;
  }
}

class VisitorAssistantPage extends StatefulWidget {
  const VisitorAssistantPage({
    super.key,
    this.sender,
    this.source,
    this.buildingId,
    this.qrPhotoPicker = _takeQrPhoto,
    this.qrPhotoReader = decodeQrFromImage,
    this.locator = _deviceLocation,
  });
  final VisitorChatSender? sender;
  final AssistantSource? source;
  final QrPhotoPicker qrPhotoPicker;
  final QrPhotoReader qrPhotoReader;
  final AssistantLocator locator;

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
  bool _typingCode = false;

  /// The options picked so far in a question that allows several, and which question they belong to.
  final List<String> _picked = [];
  String? _pickedFor;
  String? _error, _conversationId;
  int _generation = 0;

  AssistantSource get _source => widget.source ?? AppDependencies.assistant;

  /// The phone's last position, sent with each turn while it is recent; looked for again in the background.
  AssistantLocation? _fix;
  Future<void>? _locating;

  @override
  void initState() {
    super.initState();
    // Without a prompt: only when the visitor already allowed it.
    unawaited(_refreshFix());
  }

  Future<void> _refreshFix() => _locating ??= () async {
    final fix = await widget.locator(ask: false);
    if (fix != null) _fix = fix;
  }().whenComplete(() => _locating = null);

  /// A recent position to send with this turn, waiting a little for one being looked for.
  Future<AssistantLocation?> _currentFix() async {
    bool fresh() => _fix?.freshAt(DateTime.now()) ?? false;
    if (fresh()) return _fix;
    try {
      await _refreshFix().timeout(const Duration(seconds: 2));
    } on TimeoutException {
      // Sent without it; the fix found later goes with the next turn.
    }
    return fresh() ? _fix : null;
  }

  /// The visitor tapped "Chia sẻ vị trí": asks for the position (the prompt may show), then answers with it.
  Future<void> _shareLocation(
    AssistantClarify clarify,
    AssistantClarifyOption option,
  ) async {
    if (_sending) return;
    final fix = await widget.locator(ask: true);
    if (!mounted) return;
    if (fix == null) {
      AppTopNotification.showError(
        context,
        'Chưa lấy được vị trí của bạn. Bạn bật định vị hoặc gõ tên khu vực nhé.',
      );
      return;
    }
    _fix = fix;
    await _send(
      suggestion: option.label,
      replyTo: AssistantReplyTo(clarifyId: clarify.id, value: option.value),
    );
  }

  @override
  void dispose() {
    _generation++;
    _text.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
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
    final answer = await _source.chat(
      event is AssistantStartEvent ? '' : conversation.last.text,
      history: history,
      conversationId: _conversationId,
      context: AssistantContext(
        buildingId: widget.buildingId?.call(),
        capabilities: const [
          AssistantContext.qrStart,
          AssistantContext.locationCapability,
        ],
        location: await _currentFix(),
      ),
      replyTo: replyTo,
      event: event,
    );
    _conversationId = answer.conversationId ?? _conversationId;
    return VisitorChatMessage(answer.reply, isUser: false, reply: answer);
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
    if (_sending) return;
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
      );
      if (!mounted || generation != _generation) return;
      if (answer.text.trim().isEmpty) throw StateError('empty response');
      setState(() {
        _messages.add(answer);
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

  /// Says where the visitor stands: a photo of the QR sticker (taken now or picked), or its code typed in the box.
  Future<void> _openQrSheet() async {
    if (_sending) return;
    final way = await showModalBottomSheet<_QrWay>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Chụp ảnh mã QR'),
              subtitle: const Text('Mã QR WayFlo dán gần chỗ bạn đứng'),
              onTap: () => Navigator.of(context).pop(_QrWay.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Chọn ảnh có sẵn'),
              onTap: () => Navigator.of(context).pop(_QrWay.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.keyboard_outlined),
              title: const Text('Nhập mã in dưới tem'),
              subtitle: const Text('Ví dụ K7Q2-M9XP'),
              onTap: () => Navigator.of(context).pop(_QrWay.typed),
            ),
          ],
        ),
      ),
    );
    if (way == null || !mounted) return;
    if (way == _QrWay.typed) {
      setState(() => _typingCode = true);
      _focus.requestFocus();
      return;
    }
    await _sendQrPhoto(camera: way == _QrWay.camera);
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
    _generation++;
    setState(() {
      _messages
        ..clear()
        ..add(_welcome);
      _sending = false;
      _error = null;
      _conversationId = null;
      _replyTo = null;
      _event = null;
      _typingCode = false;
      _text.clear();
    });
  }

  /// Lists the earlier conversations; the one picked comes back into the chat, to carry on with it.
  Future<void> _openHistory() async {
    final picked = await Navigator.of(context)
        .push<AssistantConversationSummary>(
          MaterialPageRoute(
            builder: (_) => AssistantHistoryPage(source: _source),
          ),
        );
    if (picked == null || !mounted) return;
    final generation = ++_generation;
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      final conversation = await _source.conversation(picked.conversationId);
      if (!mounted || generation != _generation) return;
      setState(() {
        _messages
          ..clear()
          ..add(_welcome)
          ..addAll([
            for (final m in conversation.messages)
              VisitorChatMessage(m.text, isUser: m.fromVisitor, reply: m.reply),
          ]);
        _conversationId = conversation.conversationId;
        _sending = false;
        _text.clear();
      });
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
        await showAssistantEventSheet(
          context,
          card,
          onOpenMap: card.buildingId == null || card.poiId == null
              ? null
              : () => unawaited(_openMap(card.buildingId!, poiId: card.poiId)),
        );
      case AssistantBuildingCard():
        await _openBuilding(card);
      case AssistantAmenityCard():
        await _openMap(card.buildingId!, spaceId: card.spaceId);
      case AssistantItineraryCard():
        await _openMap(card.buildingId!, poiId: card.stops.first.poiId);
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

  Future<BuildingModel> _loadBuilding(String buildingId) async {
    final response = await AppDependencies.dioClient.dio
        .get<Map<String, dynamic>>('/api/v1/buildings/$buildingId');
    final data = response.data?['data'];
    if (data is! Map<String, dynamic>) throw StateError('Invalid building');
    return BuildingModel.fromJson(data);
  }

  /// A building the assistant suggested: its details, with the way there by road ("Chỉ đường").
  Future<void> _openBuilding(AssistantBuildingCard card) async {
    final BuildingModel building;
    try {
      building = await _loadBuilding(card.buildingId!);
    } catch (_) {
      if (mounted) {
        AppTopNotification.showError(
          context,
          'Chưa mở được thông tin tòa nhà. Vui lòng thử lại.',
        );
      }
      return;
    }
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (detailsContext) => BuildingDetailsPage(
          building: building,
          distanceMeters: card.distanceM?.toDouble(),
          backLabel: 'Về trợ lý',
          onStartDirections: () => Navigator.of(detailsContext).push<void>(
            MaterialPageRoute(
              builder: (_) => HomePage.buildingPreview(
                building: building,
                startDirections: true,
                previewBackLabel: 'Quay lại chi tiết',
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Opens the building's map, centred on a place when there is one, or showing a route worked out in chat.
  Future<void> _openMap(
    String buildingId, {
    String? poiId,
    String? spaceId,
    PreparedRoute? route,
  }) async {
    try {
      final building = await _loadBuilding(buildingId);
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Building3DPage(
            building: building,
            initialPoiId: poiId,
            initialSpaceId: spaceId,
            preparedRoute: route,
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

  @override
  Widget build(BuildContext context) => DashVisitorTheme(
    modern: true,
    background: 'app-soft-blue-portrait.png',
    child: DashAssetBackdrop(
      background: 'app-soft-blue-portrait.png',
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: WfDashColors.primary,
                    size: 26,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Trợ lý WayFlo',
                          style: WfDashTextStyle.pageTitle(),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Tìm địa điểm, sự kiện và đường đi',
                          style: WfDashTextStyle.caption(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuButton<_ChatChoice>(
                    tooltip: 'Cuộc trò chuyện',
                    icon: const Icon(Icons.edit_square),
                    onSelected: (choice) => switch (choice) {
                      _ChatChoice.fresh => _newChat(),
                      _ChatChoice.earlier => unawaited(_openHistory()),
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: _ChatChoice.fresh,
                        child: ListTile(
                          leading: Icon(Icons.add_comment_outlined),
                          title: Text('Cuộc trò chuyện mới'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem(
                        value: _ChatChoice.earlier,
                        child: ListTile(
                          leading: Icon(Icons.history_rounded),
                          title: Text('Cuộc trò chuyện cũ'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                children: [
                  if (_messages.length == 1 &&
                      identical(_messages.first, _welcome) &&
                      !_sending)
                    _welcomePanel(),
                  for (var i = 0; i < _messages.length; i++)
                    if (!identical(_messages[i], _welcome))
                      _bubble(_messages[i], latest: i == _messages.length - 1),
                  if (_sending)
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Padding(
                        padding: EdgeInsets.all(WfDashSpace.cardPadding),
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    ),
                  if (_error != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _error!,
                          style: const WfDashTextStyle.caption(
                            color: WfDashColors.textSecondary,
                          ),
                        ),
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: WfDashRadius.all,
                  border: Border.all(color: WfDashColors.cardBorder),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: 'Gửi ảnh mã QR',
                        onPressed: _sending ? null : _openQrSheet,
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _text,
                          focusNode: _focus,
                          minLines: 1,
                          maxLines: 3,
                          maxLength: 2000,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          decoration: InputDecoration(
                            hintText: _typingCode
                                ? 'Gõ mã in dưới tem, ví dụ K7Q2-M9XP'
                                : 'Nhắn cho WayFlo…',
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            counterText: '',
                          ),
                        ),
                      ),
                      IconButton.filled(
                        tooltip: 'Gửi tin nhắn',
                        style: IconButton.styleFrom(
                          backgroundColor: WfDashColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(48, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: WfDashRadius.all,
                          ),
                        ),
                        onPressed: _sending ? null : () => _send(),
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  Widget _welcomePanel() => Column(
    children: [
      const SizedBox(height: 28),
      const VisitorTabArtwork(kind: VisitorArtworkKind.assistant, width: 120),
      const SizedBox(height: 20),
      const Text(
        'Bạn muốn khám phá gì?',
        textAlign: TextAlign.center,
        style: WfDashTextStyle.pageTitle(),
      ),
      const SizedBox(height: 10),
      ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 290),
        child: const Text(
          'Mình giúp bạn tìm địa điểm và đường đi trong tòa nhà.',
          textAlign: TextAlign.center,
          style: WfDashTextStyle.body(color: WfDashColors.textSecondary),
        ),
      ),
      const SizedBox(height: 28),
      const Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Gợi ý để bắt đầu',
          style: WfDashTextStyle.cardTitle(color: WfDashColors.textSecondary),
        ),
      ),
      const SizedBox(height: 12),
      for (final (index, icon, label) in [
        (0, Icons.local_cafe_outlined, 'Tìm quán cà phê'),
        (2, Icons.restaurant_rounded, 'Gợi ý chỗ ăn uống'),
        (1, Icons.calendar_month_outlined, 'Hôm nay có sự kiện gì?'),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: WfDashColors.cardBorder),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 2,
              ),
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: WfDashColors.tint50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: WfDashColors.primary, size: 23),
              ),
              title: Text(label, style: const WfDashTextStyle.body()),
              trailing: const Icon(
                Icons.chevron_right,
                color: WfDashColors.textSecondary,
              ),
              onTap: () => _send(suggestion: _starters[index]),
            ),
          ),
        ),
    ],
  );

  Widget _chips(List<String> labels) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final label in labels)
        ActionChip(
          label: Text(MarkdownText.plain(label)),
          onPressed: () => _send(suggestion: MarkdownText.plain(label)),
        ),
    ],
  );

  Widget _bubble(VisitorChatMessage message, {required bool latest}) {
    final reply = message.reply;
    final places = [
      for (final card in reply?.cards ?? const <AssistantCard>[])
        if (card is! AssistantRouteCard && card is! AssistantItineraryCard)
          card,
    ];
    final clarify = latest && !_sending ? reply?.clarify : null;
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
          const DiscoveryIcon(icon: Icons.smart_toy_outlined, size: 32),
          const SizedBox(width: 8),
        ],
        Flexible(
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.86,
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
                    color: message.isUser ? WfDashColors.primary : Colors.white,
                    borderRadius: WfDashRadius.all,
                    border: message.isUser
                        ? null
                        : Border.all(color: WfDashColors.cardBorder),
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
                      child: AssistantItineraryTile(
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
                      child: SizedBox(
                        height: assistantCardRowHeight,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: places.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (_, i) => AssistantCardTile(
                            card: places[i],
                            onTap: () => unawaited(_openCard(places[i])),
                          ),
                        ),
                      ),
                    ),
                  if (clarify != null && clarify.multi && options.isNotEmpty)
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
                              onPressed: option.opensQrSheet
                                  ? _openQrSheet
                                  : option.asksLocation
                                  ? () => _shareLocation(clarify, option)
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
                              child: option.opensQrSheet || option.asksLocation
                                  ? Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          option.asksLocation
                                              ? Icons.my_location_rounded
                                              : Icons.qr_code_scanner_rounded,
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
                  if (latest && !_sending && suggestions.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: _chips(suggestions),
                    ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// A question that takes several answers (what the visitor wants from a visit, how long): chips, then "Xong".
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
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final option in clarify.options)
              FilterChip(
                label: Text(option.label),
                selected: _picked.contains(option.value),
                onSelected: (_) => toggle(option),
              ),
          ],
        ),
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
          child: const Text('Xong'),
        ),
      ],
    );
  }

  TextStyle _bubbleStyle(bool fromVisitor) => WfDashTextStyle.body(
    color: fromVisitor ? Colors.white : WfDashColors.text,
  );
}
