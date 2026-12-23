import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/start_point/presentation/qr_scan_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_assistant_page.dart';

class _Assistant extends AssistantSource {
  _Assistant(this.answers);
  final List<AssistantReply> answers;
  final List<
    ({String message, AssistantContext context, AssistantEvent? event})
  >
  turns = [];
  final List<AssistantReplyTo?> replies = [];

  @override
  Future<AssistantReply> chat(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  }) async {
    turns.add((message: message, context: context, event: event));
    replies.add(replyTo);
    return answers[turns.length > answers.length
        ? answers.length - 1
        : turns.length - 1];
  }

  @override
  Future<List<AssistantConversationSummary>> conversations({
    int limit = 20,
  }) async => const [];

  @override
  Future<AssistantConversation> conversation(String conversationId) =>
      throw UnimplementedError();
}

const _ask = AssistantReply(
  reply: 'Bạn đang đứng gần cửa hàng nào?',
  conversationId: 'c-1',
  clarify: AssistantClarify(
    id: 'c_1',
    kind: 'NEED_START',
    question: 'Bạn đang đứng gần cửa hàng nào?',
    options: [
      AssistantClarifyOption(label: 'Zara', value: 'poi:z'),
      AssistantClarifyOption(
        label: 'Gửi ảnh mã QR',
        value: 'SEND_QR',
        action: AssistantClarifyOption.sendQr,
      ),
    ],
  ),
);

const _done = AssistantReply(reply: 'Bạn đang ở sảnh chính.');

final _photo = Uint8List.fromList(List.filled(4, 7));

ScannerBuilder _cameraThatReads(String raw) =>
    (context, onCode) => _ReadsOnce(raw: raw, onCode: onCode);

class _ReadsOnce extends StatefulWidget {
  const _ReadsOnce({required this.raw, required this.onCode});
  final String raw;
  final void Function(String raw) onCode;
  @override
  State<_ReadsOnce> createState() => _ReadsOnceState();
}

class _ReadsOnceState extends State<_ReadsOnce> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.onCode(widget.raw),
    );
  }

  @override
  Widget build(BuildContext context) => const ColoredBox(color: Colors.black);
}

Future<void> _open(
  WidgetTester tester,
  _Assistant assistant, {
  Future<Uint8List?> Function({required bool camera})? picker,
  Future<String?> Function(Uint8List)? reader,
  ScannerBuilder? scanner,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: VisitorAssistantPage(
          source: assistant,
          qrPhotoPicker: picker ?? ({required camera}) async => _photo,
          qrPhotoReader:
              reader ?? (_) async => 'https://wayflo.site/s/K7Q2M9XP',
          qrScannerBuilder: scanner,
        ),
      ),
    ),
  );
}

Future<void> _useSheet(WidgetTester tester, String way) async {
  await tester.tap(find.byTooltip('Gửi ảnh mã QR'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(way));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'iOS QR sheet keeps all choices visible with Flutter-only glass',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
      addTearDown(tester.view.reset);
      await _open(tester, _Assistant([_done]));
      await tester.enterText(find.byType(TextField), 'Tin nhắn đang soạn');
      final composerFocus = tester
          .widget<EditableText>(find.byType(EditableText))
          .focusNode;

      await tester.tap(find.byTooltip('Gửi ảnh mã QR'));
      await tester.pumpAndSettle();

      expect(composerFocus.hasFocus, isFalse);
      for (final label in [
        'Chọn điểm bắt đầu',
        'Quét mã QR',
        'Chọn ảnh có sẵn',
        'Nhập mã dưới tem',
      ]) {
        expect(find.text(label).hitTestable(), findsOneWidget);
      }
      expect(
        find.byWidgetPredicate(
          (widget) => widget is PointerInterceptor && widget.intercepting,
        ),
        findsNothing,
      );
      expect(
        find.byWidgetPredicate(
          (widget) => widget is BackdropFilter && widget.enabled,
        ),
        findsNothing,
      );
      await tester.tap(find.text('Nhập mã dưới tem'));
      await tester.pumpAndSettle();
      expect(composerFocus.hasFocus, isTrue);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'Quét mã QR opens the live camera scanner and sends only the scanned code',
    (tester) async {
      final assistant = _Assistant([_done]);
      var pickerCalled = false;
      await _open(
        tester,
        assistant,
        scanner: _cameraThatReads('https://wayflo.site/s/K7Q2M9XP'),
        picker: ({required camera}) async {
          pickerCalled = true;
          return _photo;
        },
      );
      await _useSheet(tester, 'Quét mã QR');

      final turn = assistant.turns.single;
      expect(pickerCalled, isFalse);
      expect(turn.message, '');
      expect((turn.event! as AssistantStartEvent).code, 'K7Q2M9XP');
      expect((turn.event! as AssistantStartEvent).via, 'PHOTO');
      expect(turn.event!.toJson(), {
        'type': 'START_SET',
        'code': 'K7Q2M9XP',
        'via': 'PHOTO',
      });
      expect(turn.context.capabilities, ['QR_START', 'LOCATION']);
      expect(find.text('Mã QR · K7Q2-M9XP'), findsOneWidget);
      expect(find.text('Bạn đang ở sảnh chính.'), findsOneWidget);
    },
  );

  testWidgets('A picture from the gallery is sent as an upload with preview', (
    tester,
  ) async {
    final assistant = _Assistant([_done]);
    bool? cameraUsed;
    await _open(
      tester,
      assistant,
      picker: ({required camera}) async {
        cameraUsed = camera;
        return _photo;
      },
    );
    await _useSheet(tester, 'Chọn ảnh có sẵn');
    expect(cameraUsed, isFalse);
    expect(
      (assistant.turns.single.event! as AssistantStartEvent).via,
      'UPLOAD',
    );
    expect(
      find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage),
      findsOneWidget,
    );
  });

  testWidgets('The photo button under the question opens the same sheet', (
    tester,
  ) async {
    final assistant = _Assistant([_ask, _done]);
    await _open(tester, assistant);
    await tester.enterText(find.byType(TextField), 'Chỉ đường tới Uniqlo');
    await tester.tap(find.byTooltip('Gửi tin nhắn'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Zara'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Gửi ảnh mã QR'));
    await tester.pumpAndSettle();
    // It opens the sheet, it does not answer the question with its value.
    expect(assistant.turns, hasLength(1));
    expect(find.text('Quét mã QR'), findsOneWidget);
    await tester.tap(find.text('Chọn ảnh có sẵn'));
    await tester.pumpAndSettle();
    expect(assistant.turns, hasLength(2));
    expect(
      (assistant.turns.last.event! as AssistantStartEvent).code,
      'K7Q2M9XP',
    );
  });

  testWidgets('A photo without a QR is explained and nothing is sent', (
    tester,
  ) async {
    final assistant = _Assistant([_done]);
    await _open(tester, assistant, reader: (_) async => null);
    await _useSheet(tester, 'Chọn ảnh có sẵn');
    expect(assistant.turns, isEmpty);
    expect(
      find.textContaining('Không tìm thấy mã QR trong ảnh'),
      findsOneWidget,
    );
  });

  testWidgets('A QR that is not a start point is refused on the phone', (
    tester,
  ) async {
    final assistant = _Assistant([_done]);
    await _open(
      tester,
      assistant,
      reader: (_) async => 'https://wayflo.site/kiosk/go?share=abc',
    );
    await _useSheet(tester, 'Chọn ảnh có sẵn');
    expect(assistant.turns, isEmpty);
    expect(
      find.textContaining('không phải mã QR điểm bắt đầu'),
      findsOneWidget,
    );
  });

  testWidgets('Backing out of the camera scanner sends nothing', (
    tester,
  ) async {
    final assistant = _Assistant([_done]);
    await _open(
      tester,
      assistant,
      scanner: (context, onCode) => const ColoredBox(color: Colors.black),
    );
    await _useSheet(tester, 'Quét mã QR');
    expect(find.byType(QrScanPage), findsOneWidget);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.byType(QrScanPage), findsNothing);
    expect(assistant.turns, isEmpty);
  });

  testWidgets('Typing the code leaves the words to the assistant', (
    tester,
  ) async {
    final assistant = _Assistant([_done]);
    await _open(tester, assistant);
    await _useSheet(tester, 'Nhập mã dưới tem');
    expect(find.text('Gõ mã in dưới tem, ví dụ K7Q2-M9XP'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'K7Q2-M9XP');
    await tester.tap(find.byTooltip('Gửi tin nhắn'));
    await tester.pumpAndSettle();
    expect(assistant.turns.single.message, 'K7Q2-M9XP');
    expect(assistant.turns.single.event, isNull);
  });

  test('The request carries the event and what the app can do', () async {
    final calls = <RequestOptions>[];
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (r, h) {
            calls.add(r);
            h.resolve(
              Response(
                requestOptions: r,
                data: {
                  'success': true,
                  'data': {'reply': 'Ok', 'conversationId': 'c-1'},
                },
              ),
            );
          },
        ),
      );
    await ApiAssistantSource(dio).chat(
      '',
      context: const AssistantContext(
        buildingId: 'b-1',
        capabilities: [AssistantContext.qrStart],
      ),
      event: const AssistantStartEvent(code: 'K7Q2M9XP', via: 'UPLOAD'),
    );
    final body = calls.single.data as Map;
    expect(body['event'], {
      'type': 'START_SET',
      'code': 'K7Q2M9XP',
      'via': 'UPLOAD',
    });
    expect((body['context'] as Map)['capabilities'], ['QR_START']);
    expect(body['message'], '');

    await ApiAssistantSource(dio).chat('xin chào');
    final plain = calls.last.data as Map;
    expect(plain.containsKey('event'), isFalse);
    expect((plain['context'] as Map).containsKey('capabilities'), isFalse);
  });

  test('A reply option can carry an action', () {
    final reply = AssistantReply.fromJson({
      'reply': 'Bạn ở đâu?',
      'clarify': {
        'id': 'c',
        'kind': 'NEED_START',
        'question': 'Bạn ở đâu?',
        'options': [
          {'label': 'Zara', 'value': 'poi:z'},
          {'label': 'Gửi ảnh mã QR', 'value': 'SEND_QR', 'action': 'SEND_QR'},
        ],
      },
    });
    final options = reply.clarify!.options;
    expect(options.map((o) => o.opensQrSheet), [false, true]);
  });

  testWidgets(
    'A question with several answers is answered with all the picks at once',
    (tester) async {
      const ask = AssistantReply(
        reply: 'Bạn có mong muốn gì cho buổi đi không?',
        conversationId: 'c-1',
        clarify: AssistantClarify(
          id: 'c_v',
          kind: 'VISIT_PREFS',
          question: 'Bạn có mong muốn gì cho buổi đi không?',
          multi: true,
          options: [
            AssistantClarifyOption(
              label: 'Gợi ý giúp mình',
              value: 'pref:auto',
              group: 'want',
            ),
            AssistantClarifyOption(
              label: 'Có bé đi cùng',
              value: 'pref:kids',
              group: 'want',
            ),
            AssistantClarifyOption(
              label: '1–2 tiếng',
              value: 'budget:120',
              group: 'time',
            ),
            AssistantClarifyOption(
              label: '3 tiếng',
              value: 'budget:180',
              group: 'time',
            ),
          ],
        ),
      );
      final assistant = _Assistant([ask, _done]);
      await _open(tester, assistant);
      await tester.enterText(find.byType(TextField), 'Lên lộ trình cho mình');
      await tester.tap(find.byTooltip('Gửi tin nhắn'));
      await tester.pumpAndSettle();

      final done = find.widgetWithText(FilledButton, 'Lên lộ trình');
      expect(tester.widget<FilledButton>(done).onPressed, isNull);
      await tester.tap(find.widgetWithText(FilterChip, 'Có bé đi cùng'));
      await tester.tap(find.widgetWithText(FilterChip, '1–2 tiếng'));
      await tester.pump();
      // One answer per group for the time: picking another replaces it.
      await tester.tap(find.widgetWithText(FilterChip, '3 tiếng'));
      await tester.pump();
      await tester.tap(done);
      await tester.pumpAndSettle();

      final reply = assistant.replies.last!;
      expect(reply.clarifyId, 'c_v');
      expect(reply.values, ['pref:kids', 'budget:180']);
      expect(reply.toJson()['values'], ['pref:kids', 'budget:180']);
      expect(assistant.turns.last.message, 'Có bé đi cùng, 3 tiếng');
    },
  );

  test('A question allowing several answers is read with its groups', () {
    final clarify = AssistantClarify.fromJson({
      'id': 'c',
      'kind': 'VISIT_PREFS',
      'question': 'Bạn muốn gì?',
      'multi': true,
      'options': [
        {'label': 'Có bé đi cùng', 'value': 'pref:kids', 'group': 'want'},
      ],
    })!;
    expect(clarify.multi, isTrue);
    expect(clarify.options.single.group, 'want');
    expect(
      const AssistantReplyTo(
        clarifyId: 'c',
        value: 'x',
      ).toJson().containsKey('values'),
      isFalse,
    );
  });

  testWidgets(
    'The quick changes under the latest plan send their value as an event',
    (tester) async {
      const planned = AssistantReply(
        reply: 'Lộ trình nè.',
        conversationId: 'c-1',
        cards: [
          AssistantItineraryCard(
            itineraryId: 'v1',
            title: 'Lộ trình 2 điểm',
            buildingId: 'b1',
            stops: [
              AssistantItineraryStop(poiId: 'p1', title: 'Kichi Kichi'),
              AssistantItineraryStop(poiId: 'p2', title: 'Uniqlo'),
            ],
            actions: [
              AssistantCardAction(label: 'Rút ngắn', value: 'visit:remove:2@1'),
              AssistantCardAction(label: 'Thêm điểm', value: 'visit:add@1'),
            ],
          ),
        ],
      );
      const ask = AssistantReply(
        reply: 'Bạn muốn thêm loại nơi nào?',
        conversationId: 'c-1',
        clarify: AssistantClarify(
          id: 'c_a',
          kind: 'VISIT_ADD',
          question: 'Bạn muốn thêm loại nơi nào?',
          options: [
            AssistantClarifyOption(
              label: 'Cà phê',
              value: 'visit:add:DRINK@1',
              action: AssistantClarifyOption.visit,
            ),
          ],
        ),
      );
      final assistant = _Assistant([planned, ask, _done]);
      await _open(tester, assistant);
      await tester.enterText(find.byType(TextField), 'Lên lộ trình');
      await tester.tap(find.byTooltip('Gửi tin nhắn'));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, 'Thêm điểm'));
      await tester.pumpAndSettle();
      final tap = assistant.turns.last;
      expect(tap.message, 'Thêm điểm');
      expect(tap.event!.toJson(), {
        'type': 'VISIT_ACTION',
        'value': 'visit:add@1',
      });
      // The plan's card is no longer the latest answer: its buttons are gone.
      expect(find.widgetWithText(OutlinedButton, 'Rút ngắn'), findsNothing);

      final clarifyButton = find.widgetWithText(FilledButton, 'Cà phê');
      final buttonWidget = tester.widget<FilledButton>(clarifyButton);
      const probe = SizedBox();
      expect(
        buttonWidget.style!.backgroundBuilder!(
          tester.element(clarifyButton),
          {},
          probe,
        ),
        same(probe),
      );
      expect(
        buttonWidget.style!.backgroundColor!.resolve({}),
        WayFloTokens.selectedFill,
      );
      expect(
        buttonWidget.style!.foregroundColor!.resolve({}),
        WayFloTokens.brandBlue,
      );

      await tester.tap(clarifyButton);
      await tester.pumpAndSettle();
      expect(assistant.turns.last.event!.toJson(), {
        'type': 'VISIT_ACTION',
        'value': 'visit:add:DRINK@1',
      });
      expect(assistant.replies.last, isNull);
    },
  );

  test('A plan card reads its quick changes', () {
    final card =
        AssistantCard.fromJson({
              'type': 'ITINERARY',
              'itineraryId': 'v',
              'title': 'Lộ trình',
              'stops': [
                {'poiId': 'p', 'title': 'Zara'},
              ],
              'actions': [
                {'label': 'Hoàn tác', 'value': 'visit:undo@2'},
                {'label': '', 'value': 'x'},
              ],
            })!
            as AssistantItineraryCard;
    expect(card.actions.map((a) => a.value), ['visit:undo@2']);
  });
}
