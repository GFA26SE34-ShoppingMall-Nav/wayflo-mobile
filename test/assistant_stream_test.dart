import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_stream.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_assistant_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_flow_ui.dart';

Stream<List<int>> _pieces(String text, int size) async* {
  final bytes = utf8.encode(text);
  for (var i = 0; i < bytes.length; i += size) {
    yield bytes.sublist(i, i + size > bytes.length ? bytes.length : i + size);
  }
}

const _poi = {
  'type': 'POI',
  'poiId': 'p1',
  'buildingId': 'b1',
  'title': 'Highlands Coffee',
  'subtitle': 'Tầng 2',
};

String _sse(List<(String, Object?)> events) => [
  for (final (name, data) in events)
    name == 'ping'
        ? ': ping\n\n'
        : 'event: $name\ndata: ${jsonEncode(data)}\n\n',
].join();

class _Adapter implements HttpClientAdapter {
  _Adapter(this.reply);
  final ResponseBody Function(RequestOptions options) reply;
  final paths = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    paths.add(options.path);
    return reply(options);
  }

  @override
  void close({bool force = false}) {}
}

ApiAssistantSource _source(_Adapter adapter) =>
    ApiAssistantSource(Dio()..httpClientAdapter = adapter);

ResponseBody _events(String text) => ResponseBody(
  _pieces(text, 5).map(Uint8List.fromList),
  200,
  headers: {
    'content-type': ['text/event-stream'],
  },
);

ResponseBody _json(Object body, int status) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    'content-type': ['application/json'],
  },
);

class _Streaming extends AssistantSource implements AssistantStreamSource {
  var controller = StreamController<AssistantStreamEvent>();

  @override
  Future<AssistantReply> chat(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  }) => throw UnimplementedError();

  @override
  Stream<AssistantStreamEvent> chatStream(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  }) => controller.stream;

  @override
  Future<List<AssistantConversationSummary>> conversations({
    int limit = 20,
  }) async => const [];

  @override
  Future<AssistantConversation> conversation(String conversationId) =>
      throw UnimplementedError();
}

void main() {
  group('parseSse', () {
    test(
      'reads events split across packets and several in one packet',
      () async {
        const text =
            'event: delta\ndata: {"text":"Phở ở tầng 2"}\n\n: ping\n\n'
            'event: done\ndata: {"reply":"Chào"}\n\n';
        for (final size in [1, 3, 7, 1000]) {
          final events = await parseSse(_pieces(text, size)).toList();
          expect(
            [for (final e in events) '${e.name} ${e.data}'],
            ['delta {"text":"Phở ở tầng 2"}', 'done {"reply":"Chào"}'],
          );
        }
      },
    );

    test('reads CRLF lines and data split on several lines', () async {
      final events = await parseSse(
        _pieces('event: cards\r\ndata: [1,\r\ndata: 2]\r\n\r\n', 4),
      ).toList();
      expect(events.single.name, 'cards');
      expect(events.single.data, '[1,\n2]');
    });
  });

  group('assistantEvents', () {
    test(
      'grows the answer, drops it on reset and ends with the whole one',
      () async {
        final events = await assistantEvents(
          Stream.fromIterable([
            const SseEvent('delta', '{"text":"Highlands "}'),
            SseEvent('cards', jsonEncode([_poi])),
            const SseEvent('reset', '{}'),
            const SseEvent('delta', '{"text":"Có Highlands"}'),
            const SseEvent('suggestions', '["Dẫn mình tới đó"]'),
            const SseEvent(
              'done',
              '{"reply":"Có **Highlands**.","messageId":"m1"}',
            ),
            const SseEvent('delta', '{"text":"bỏ qua"}'),
          ]),
        ).toList();
        expect(events[0], isA<AssistantStreamPartial>());
        final cards = (events[1] as AssistantStreamPartial).reply;
        expect(cards.reply, 'Highlands ');
        expect(cards.cards.single, isA<AssistantPoiCard>());
        expect(events[2], isA<AssistantStreamReset>());
        final after = (events[4] as AssistantStreamPartial).reply;
        expect(after.reply, 'Có Highlands');
        expect(after.cards, isEmpty);
        expect(after.suggestions, ['Dẫn mình tới đó']);
        final done = (events.last as AssistantStreamDone).reply;
        expect(done.reply, 'Có **Highlands**.');
        expect(done.messageId, 'm1');
        expect(events, hasLength(6));
      },
    );

    test('an error event or an early end is a failure', () async {
      await expectLater(
        assistantEvents(
          Stream.fromIterable([
            const SseEvent('error', '{"code":"UPSTREAM_UNAVAILABLE"}'),
          ]),
        ).toList(),
        throwsA(isA<AssistantStreamFailure>()),
      );
      await expectLater(
        assistantEvents(
          Stream.fromIterable([const SseEvent('delta', '{"text":"a"}')]),
        ).toList(),
        throwsA(isA<AssistantStreamFailure>()),
      );
    });
  });

  group('ApiAssistantSource.chatStream', () {
    test('posts to the stream path and relays the answer', () async {
      final adapter = _Adapter(
        (_) => _events(
          _sse([
            ('delta', {'text': 'Chào '}),
            ('ping', null),
            ('done', {'reply': 'Chào bạn', 'conversationId': 'c1'}),
          ]),
        ),
      );
      final events = await _source(adapter).chatStream('hi').toList();
      expect(adapter.paths, ['/api/v1/assistant/chat/stream']);
      expect((events.first as AssistantStreamPartial).reply.reply, 'Chào ');
      expect((events.last as AssistantStreamDone).reply.conversationId, 'c1');
    });

    test('an older backend without the stream falls back to /chat', () async {
      final adapter = _Adapter(
        (options) => options.path.endsWith('/stream')
            ? _json({'success': false}, 404)
            : _json({
                'success': true,
                'data': {'reply': 'Chào bạn'},
              }, 200),
      );
      final events = await _source(adapter).chatStream('hi').toList();
      expect(adapter.paths, [
        '/api/v1/assistant/chat/stream',
        '/api/v1/assistant/chat',
      ]);
      expect((events.single as AssistantStreamDone).reply.reply, 'Chào bạn');
    });

    test(
      'today\'s used-up chat is said before any stream, without a fallback',
      () async {
        final adapter = _Adapter(
          (_) => _json({
            'success': false,
            'error': {
              'code': 'RATE_LIMITED',
              'message': 'used up',
              'details': {
                'reason': 'CHAT_TOKENS_PER_DAY',
                'retryAfterSeconds': 60,
              },
            },
          }, 429),
        );
        await expectLater(
          _source(adapter).chatStream('hi').toList(),
          throwsA(
            isA<RateLimitedException>().having(
              (e) => e.message,
              'message',
              ApiAssistantSource.dailyLimitMessage,
            ),
          ),
        );
        expect(adapter.paths, hasLength(1));
      },
    );

    test(
      'a failure after the stream opened is an error, not a second turn',
      () async {
        final adapter = _Adapter(
          (_) => _events(
            _sse([
              ('delta', {'text': 'Ch'}),
              ('error', {'code': 'UPSTREAM_UNAVAILABLE', 'message': 'quiet'}),
            ]),
          ),
        );
        await expectLater(
          _source(adapter).chatStream('hi').toList(),
          throwsA(isA<ServerException>()),
        );
        expect(adapter.paths, hasLength(1));
      },
    );
  });

  group('chat page', () {
    Future<_Streaming> open(WidgetTester tester) async {
      final source = _Streaming();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: VisitorAssistantPage(source: source)),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Cà phê?');
      await tester.pump();
      await tester.tap(find.byTooltip('Gửi tin nhắn'));
      await tester.pump();
      return source;
    }

    testWidgets('the answer grows in a bubble and the whole one replaces it', (
      tester,
    ) async {
      final source = await open(tester);
      expect(find.byType(VisitorTypingIndicator), findsOneWidget);

      source.controller.add(
        const AssistantStreamPartial(AssistantReply(reply: 'Highlands')),
      );
      await tester.pump();
      expect(find.byType(VisitorTypingIndicator), findsNothing);
      expect(find.textContaining('Highlands'), findsOneWidget);

      source.controller.add(
        const AssistantStreamPartial(
          AssistantReply(
            reply: 'Highlands ở tầng 2',
            suggestions: ['Dẫn mình tới đó'],
          ),
        ),
      );
      await tester.pump();
      final chip = tester.widget<FilterChip>(
        find.ancestor(
          of: find.text('Dẫn mình tới đó'),
          matching: find.byType(FilterChip),
        ),
      );
      expect(chip.onSelected, isNull);

      source.controller.add(const AssistantStreamReset());
      await tester.pump();
      expect(find.textContaining('Highlands ở tầng 2'), findsOneWidget);
      expect(find.byType(VisitorTypingIndicator), findsOneWidget);

      source.controller.add(
        const AssistantStreamPartial(AssistantReply(reply: 'Có')),
      );
      await tester.pump();
      expect(find.textContaining('Highlands ở tầng 2'), findsOneWidget);
      expect(find.byType(VisitorTypingIndicator), findsOneWidget);

      source.controller.add(
        const AssistantStreamPartial(
          AssistantReply(reply: 'Có Highlands Coffee ở'),
        ),
      );
      await tester.pump();
      expect(find.textContaining('Có Highlands Coffee ở'), findsOneWidget);
      expect(find.textContaining('Highlands ở tầng 2'), findsNothing);
      expect(find.byType(VisitorTypingIndicator), findsNothing);

      source.controller.add(
        const AssistantStreamDone(
          AssistantReply(
            reply: 'Highlands Coffee ở tầng 2.',
            conversationId: 'c1',
            messageId: 'm1',
            suggestions: ['Dẫn mình tới đó'],
          ),
        ),
      );
      await source.controller.close();
      await tester.pumpAndSettle();
      expect(find.textContaining('Highlands Coffee ở tầng 2.'), findsOneWidget);
      final ready = tester.widget<FilterChip>(
        find.ancestor(
          of: find.text('Dẫn mình tới đó'),
          matching: find.byType(FilterChip),
        ),
      );
      expect(ready.onSelected, isNotNull);
      expect(find.byType(VisitorTypingIndicator), findsNothing);
    });

    testWidgets('building choice keeps the draft visible across reset', (
      tester,
    ) async {
      final source = await open(tester);
      source.controller.add(
        const AssistantStreamDone(
          AssistantReply(
            reply: 'Bạn muốn lên lộ trình ở tòa nhà nào?',
            clarify: AssistantClarify(
              id: 'building',
              kind: 'CHOOSE_BUILDING',
              question: 'Bạn muốn lên lộ trình ở tòa nhà nào?',
              options: [
                AssistantClarifyOption(label: 'WayFlo Mall', value: 'b1'),
              ],
            ),
          ),
        ),
      );
      await source.controller.close();
      await tester.pumpAndSettle();

      source.controller = StreamController<AssistantStreamEvent>();
      await tester.tap(find.text('WayFlo Mall'));
      await tester.pump();
      source.controller.add(
        const AssistantStreamPartial(AssistantReply(reply: 'Lộ trình nháp')),
      );
      await tester.pump();
      expect(find.textContaining('Lộ trình nháp'), findsOneWidget);
      expect(find.byType(VisitorTypingIndicator), findsNothing);

      source.controller.add(const AssistantStreamReset());
      await tester.pump();
      expect(find.textContaining('Lộ trình nháp'), findsOneWidget);
      expect(find.byType(VisitorTypingIndicator), findsOneWidget);

      source.controller.add(
        const AssistantStreamDone(
          AssistantReply(reply: 'Lộ trình đã sẵn sàng'),
        ),
      );
      await source.controller.close();
      await tester.pumpAndSettle();
      expect(find.textContaining('Lộ trình đã sẵn sàng'), findsOneWidget);
      expect(find.byType(VisitorTypingIndicator), findsNothing);
    });

    testWidgets('a failure mid-way drops the bubble and offers to send again', (
      tester,
    ) async {
      final source = await open(tester);
      source.controller.add(
        const AssistantStreamPartial(AssistantReply(reply: 'Highlands')),
      );
      await tester.pump();
      source.controller.addError(
        const ServerException('Trợ lý chưa trả lời được. Bạn thử lại nhé.'),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Highlands'), findsNothing);
      expect(find.text('Gửi lại'), findsOneWidget);
    });
  });
}
