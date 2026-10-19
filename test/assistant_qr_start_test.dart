import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_assistant_page.dart';

class _Assistant implements AssistantSource {
  _Assistant(this.answers);
  final List<AssistantReply> answers;
  final List<
    ({String message, AssistantContext context, AssistantStartEvent? event})
  >
  turns = [];

  @override
  Future<AssistantReply> chat(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantStartEvent? event,
  }) async {
    turns.add((message: message, context: context, event: event));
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

Future<void> _open(
  WidgetTester tester,
  _Assistant assistant, {
  Future<Uint8List?> Function({required bool camera})? picker,
  Future<String?> Function(Uint8List)? reader,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: VisitorAssistantPage(
          source: assistant,
          qrPhotoPicker: picker ?? ({required camera}) async => _photo,
          qrPhotoReader:
              reader ?? (_) async => 'https://wayflo.site/s/K7Q2M9XP',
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
    'A photo of the QR is read on the phone and only its code is sent',
    (tester) async {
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
      await _useSheet(tester, 'Chụp ảnh mã QR');

      final turn = assistant.turns.single;
      expect(cameraUsed, isTrue);
      expect(turn.message, '');
      expect(turn.event!.code, 'K7Q2M9XP');
      expect(turn.event!.via, 'PHOTO');
      expect(turn.event!.toJson(), {
        'type': 'START_SET',
        'code': 'K7Q2M9XP',
        'via': 'PHOTO',
      });
      expect(turn.context.capabilities, ['QR_START']);
      // The visitor's bubble shows the photo and the code, then the answer.
      expect(find.text('Mã QR · K7Q2-M9XP'), findsOneWidget);
      expect(
        find.byWidgetPredicate((w) => w is Image && w.image is MemoryImage),
        findsOneWidget,
      );
      expect(find.text('Bạn đang ở sảnh chính.'), findsOneWidget);
    },
  );

  testWidgets('A picture from the gallery is sent as an upload', (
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
    expect(assistant.turns.single.event!.via, 'UPLOAD');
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
    expect(find.text('Chụp ảnh mã QR'), findsOneWidget);
    await tester.tap(find.text('Chọn ảnh có sẵn'));
    await tester.pumpAndSettle();
    expect(assistant.turns, hasLength(2));
    expect(assistant.turns.last.event!.code, 'K7Q2M9XP');
  });

  testWidgets('A photo without a QR is explained and nothing is sent', (
    tester,
  ) async {
    final assistant = _Assistant([_done]);
    await _open(tester, assistant, reader: (_) async => null);
    await _useSheet(tester, 'Chụp ảnh mã QR');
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
    await _useSheet(tester, 'Chụp ảnh mã QR');
    expect(assistant.turns, isEmpty);
    expect(
      find.textContaining('không phải mã QR điểm bắt đầu'),
      findsOneWidget,
    );
  });

  testWidgets('Backing out of the camera sends nothing', (tester) async {
    final assistant = _Assistant([_done]);
    await _open(tester, assistant, picker: ({required camera}) async => null);
    await _useSheet(tester, 'Chụp ảnh mã QR');
    expect(assistant.turns, isEmpty);
  });

  testWidgets('Typing the code leaves the words to the assistant', (
    tester,
  ) async {
    final assistant = _Assistant([_done]);
    await _open(tester, assistant);
    await _useSheet(tester, 'Nhập mã in dưới tem');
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
}
