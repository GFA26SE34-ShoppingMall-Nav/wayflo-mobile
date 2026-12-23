import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_assistant_page.dart';

class _FakeAssistant implements AssistantSource {
  _FakeAssistant(this.answer);
  final AssistantReply answer;
  String? message;
  List<AssistantTurn>? history;
  String? conversationId;
  AssistantContext? context;
  AssistantReplyTo? replyTo;
  AssistantEvent? event;

  @override
  Future<AssistantReply> chat(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  }) async {
    this.message = message;
    this.event = event;
    this.replyTo = replyTo;
    this.history = history;
    this.conversationId = conversationId;
    this.context = context;
    return answer;
  }

  List<AssistantConversationSummary> earlier = const [];
  Future<List<AssistantConversationSummary>>? historyRequest;
  AssistantConversation? opened;
  String? openedId;

  @override
  Future<List<AssistantConversationSummary>> conversations({int limit = 20}) =>
      historyRequest ?? Future.value(earlier);

  @override
  Future<AssistantConversation> conversation(String conversationId) async {
    openedId = conversationId;
    return opened!;
  }

  @override
  Future<List<Map<String, dynamic>>> visitedPlaces({
    String? buildingId,
    int limit = 5,
  }) async => const [];

  @override
  Future<Map<String, dynamic>> nearest(
    String buildingId,
    Map<String, dynamic> request,
  ) async => const {};

  @override
  Future<Map<String, dynamic>> costs(
    String buildingId,
    Map<String, dynamic> request,
  ) async => const {};

  @override
  Future<void> sendFeedback(
    String conversationId,
    String messageId,
    AssistantFeedback? feedback,
  ) async {}
}

void main() {
  testWidgets('iOS history search fits from the first transition frames', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 47);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.reset);
    final pending = Completer<List<AssistantConversationSummary>>();
    final source = _FakeAssistant(const AssistantReply(reply: 'Chào bạn'))
      ..historyRequest = pending.future;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light.copyWith(platform: TargetPlatform.iOS),
        home: VisitorAssistantPage(source: source),
      ),
    );
    await tester.enterText(find.byType(TextField), 'Tin nhắn đang soạn');
    final composerFocus = tester
        .widget<EditableText>(find.byType(EditableText))
        .focusNode;
    expect(composerFocus.hasFocus, isTrue);

    await tester.tap(find.byTooltip('Lịch sử trò chuyện'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final search = find.widgetWithText(TextField, 'Tìm cuộc trò chuyện');
    final searchRect = tester.getRect(search);
    expect(searchRect.left, closeTo(16, .1));
    expect(searchRect.right, closeTo(374, .1));
    expect(find.text('Đang tải lịch sử…'), findsOneWidget);
    expect(composerFocus.hasFocus, isFalse);

    pending.complete(const []);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(search.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('multiline composer keeps send outside input at scale $scale', (
      t,
    ) async {
      t.view.physicalSize = const Size(320, 740);
      t.view.devicePixelRatio = 1;
      t.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.view.resetViewInsets);
      String? sent;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: VisitorAssistantPage(
            sender: (history) async {
              sent = history.last.text;
              return 'Received';
            },
          ),
        ),
      );
      await t.enterText(
        find.byType(TextField),
        'A long multiline message\nwith a second line\nand a third line',
      );
      await t.pumpAndSettle();
      final button = find.widgetWithIcon(
        IconButton,
        Icons.arrow_upward_rounded,
      );
      final sendRect = t.getRect(button);
      final inputRect = t.getRect(find.byType(TextField));
      final composerRect = t.getRect(
        find.byKey(const ValueKey('assistant-composer')),
      );
      expect(sendRect.width, 44);
      expect(sendRect.height, 44);
      expect(sendRect.left, greaterThanOrEqualTo(inputRect.right + 8));
      expect(sendRect.right, lessThanOrEqualTo(composerRect.right - 12));
      expect(sendRect.bottom, lessThanOrEqualTo(740 - 280));
      expect(button.hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.tap(button);
      await t.pumpAndSettle();
      expect(sent, contains('second line'));
      expect(find.text('Received'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pumpAndSettle();
    });
  }

  testWidgets(
    'Back returns from conversation to assistant before leaving for map',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        VisitorAssistantPage(sender: (_) async => 'Xin chào'),
                  ),
                ),
                child: const Text('Mở trợ lý'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Mở trợ lý'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Chào');
      await tester.tap(find.byTooltip('Gửi tin nhắn'));
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Bạn muốn khám phá gì?'), findsOneWidget);
      expect(find.text('Mở trợ lý'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Mở trợ lý'), findsOneWidget);
    },
  );

  testWidgets('Chat sends a message, shows reply and does not open search', (
    tester,
  ) async {
    List<VisitorChatMessage>? sent;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VisitorAssistantPage(
            sender: (history) async {
              sent = history;
              return 'Phản hồi kiểm thử';
            },
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), ' Chào bạn ');
    await tester.tap(find.byTooltip('Gửi tin nhắn'));
    await tester.pumpAndSettle();
    expect(sent!.last.text, 'Chào bạn');
    expect(find.text('Phản hồi kiểm thử'), findsOneWidget);
    expect(find.text('Tìm địa điểm'), findsNothing);
    expect(find.text('Tìm địa điểm, sự kiện và đường đi'), findsNothing);
  });

  testWidgets(
    'Retry does not duplicate user messages and new chat ignores old reply',
    (tester) async {
      var calls = 0;
      final pending = Completer<String>();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VisitorAssistantPage(
              source: _FakeAssistant(const AssistantReply(reply: '')),
              sender: (_) async {
                if (++calls == 1) throw StateError('unavailable');
                return pending.future;
              },
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Xin chào');
      await tester.tap(find.byTooltip('Gửi tin nhắn'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gửi lại'));
      await tester.pump();
      expect(find.text('Xin chào'), findsOneWidget);
      final button = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.arrow_upward_rounded),
      );
      expect(button.onPressed, isNull);
      // A request is still running (its spinner never settles): the menu is given time to open and close.
      await tester.tap(find.byTooltip('Lịch sử trò chuyện'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Cuộc trò chuyện mới'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      pending.complete('Phản hồi cũ');
      await tester.pumpAndSettle();
      expect(find.text('Phản hồi cũ'), findsNothing);
      expect(find.text('Xin chào'), findsNothing);
    },
  );

  testWidgets('Assistant answer shows cards, buttons and follow-up questions', (
    tester,
  ) async {
    final assistant = _FakeAssistant(
      const AssistantReply(
        reply: 'Có Highlands Coffee ở tầng 3.',
        conversationId: 'conv-1',
        intent: 'FIND',
        cards: [
          AssistantPoiCard(
            poiId: 'poi-1',
            title: 'Highlands Coffee',
            subtitle: 'Wayflo Demo Mall · Tầng 3',
            rating: 4.2,
            openNow: true,
          ),
        ],
        actions: [
          AssistantAction(
            type: AssistantActionType.startRoute,
            label: 'Chỉ đường tới Highlands',
            buildingId: 'b-1',
            poiId: 'poi-1',
          ),
        ],
        suggestions: ['Quán nào mở khuya?'],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VisitorAssistantPage(
            source: assistant,
            buildingId: () => 'b-1',
          ),
        ),
      ),
    );
    await tester.tap(find.text('Tìm quán cà phê'));
    await tester.pumpAndSettle();
    expect(assistant.message, 'Có quán cà phê nào không?');
    expect(assistant.history, isEmpty);
    expect(assistant.context!.buildingId, 'b-1');
    expect(find.text('Có Highlands Coffee ở tầng 3.'), findsOneWidget);
    expect(find.text('Highlands Coffee'), findsOneWidget);
    expect(find.textContaining('★ 4.2'), findsOneWidget);
    expect(find.text('Chỉ đường tới Highlands'), findsNothing);

    await tester.tap(find.text('Quán nào mở khuya?'));
    await tester.pumpAndSettle();
    expect(assistant.message, 'Quán nào mở khuya?');
    expect(assistant.conversationId, 'conv-1');
    expect(assistant.history!.map((t) => t.fromVisitor), [true, false]);
  });

  testWidgets(
    'The chat button offers a new chat or an earlier one, which comes back to carry on',
    (tester) async {
      final assistant =
          _FakeAssistant(
              const AssistantReply(
                reply: 'Mở đến 22h nhé.',
                conversationId: 'c-1',
              ),
            )
            ..earlier = [
              AssistantConversationSummary(
                conversationId: 'c-1',
                title: 'Highlands ở đâu?',
                preview: 'Highlands Coffee ở tầng 2.',
                updatedAt: DateTime.now(),
                turns: 1,
              ),
            ]
            ..opened = const AssistantConversation(
              conversationId: 'c-1',
              title: 'Highlands ở đâu?',
              messages: [
                AssistantStoredMessage(
                  fromVisitor: true,
                  text: 'Highlands ở đâu?',
                ),
                AssistantStoredMessage(
                  fromVisitor: false,
                  text: 'Highlands Coffee ở tầng 2.',
                  reply: AssistantReply(
                    reply: 'Highlands Coffee ở tầng 2.',
                    cards: [
                      AssistantPoiCard(poiId: 'p1', title: 'Highlands Coffee'),
                    ],
                  ),
                ),
              ],
            );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: VisitorAssistantPage(source: assistant)),
        ),
      );
      await tester.tap(find.byTooltip('Lịch sử trò chuyện'));
      await tester.pumpAndSettle();
      expect(find.text('Cuộc trò chuyện mới'), findsOneWidget);
      expect(find.text('Highlands Coffee ở tầng 2.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'không có kết quả');
      await tester.pumpAndSettle();
      expect(
        find.text('Không tìm thấy cuộc trò chuyện phù hợp.'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), 'Highlands');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Highlands ở đâu?'));
      await tester.pumpAndSettle();
      expect(assistant.openedId, 'c-1');
      expect(find.text('Highlands ở đâu?'), findsOneWidget);
      expect(find.text('Highlands Coffee'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Mấy giờ đóng cửa?');
      await tester.testTextInput.receiveAction(TextInputAction.send);
      await tester.pumpAndSettle();
      expect(assistant.conversationId, 'c-1');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Lịch sử trò chuyện'), findsOneWidget);
      expect(find.text('Highlands ở đâu?'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Bạn muốn khám phá gì?'), findsOneWidget);

      expect(assistant.history!.map((t) => t.text), [
        'Highlands ở đâu?',
        'Highlands Coffee ở tầng 2.',
      ]);
    },
  );

  testWidgets('A question asked back is answered by tapping one of its options', (
    tester,
  ) async {
    final assistant = _FakeAssistant(
      const AssistantReply(
        reply: 'Bạn đang ở toà nào?',
        conversationId: 'conv-2',
        suggestions: ['Wayflo Demo Mall', 'Gợi ý chỗ ăn'],
        clarify: AssistantClarify(
          id: 'c_1',
          kind: 'CHOOSE_BUILDING',
          question: 'Bạn đang ở toà nào?',
          options: [
            AssistantClarifyOption(
              label: 'Wayflo Demo Mall',
              value: 'building:b-1',
            ),
            AssistantClarifyOption(
              label: 'Wayflo Plaza',
              value: 'building:b-2',
            ),
          ],
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: VisitorAssistantPage(source: assistant)),
      ),
    );
    await tester.tap(find.text('Gợi ý chỗ ăn uống'));
    await tester.pumpAndSettle();
    expect(assistant.replyTo, isNull);
    // The option is a button; the suggestion saying the same is not shown again.
    expect(
      find.widgetWithText(FilledButton, 'Wayflo Demo Mall'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(WayFloFilterChip, 'Wayflo Demo Mall'),
      findsNothing,
    );
    expect(
      find.widgetWithText(WayFloFilterChip, 'Gợi ý chỗ ăn'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(FilledButton, 'Wayflo Plaza'));
    await tester.pumpAndSettle();
    expect(assistant.message, 'Wayflo Plaza');
    expect(assistant.replyTo!.clarifyId, 'c_1');
    expect(assistant.replyTo!.value, 'building:b-2');
  });

  test(
    'Reply parsing reads the question asked back and the visit and amenity cards',
    () {
      final reply = AssistantReply.fromJson({
        'reply': 'Lộ trình nè',
        'clarify': {
          'id': 'c_9',
          'kind': 'CONFIRM_MEMORY',
          'question': 'Mình ghi nhớ nhé?',
          'options': [
            {'label': 'Có, nhớ giúp mình', 'value': 'yes'},
            {'label': '', 'value': 'x'},
          ],
        },
        'cards': [
          {
            'type': 'ITINERARY',
            'itineraryId': 'v1',
            'title': 'Lộ trình 2 điểm',
            'totalMinutes': 163,
            'stops': [
              {
                'poiId': 'p1',
                'title': 'Tiniworld',
                'arriveAt': '18:10',
                'leaveAt': '19:10',
              },
              {'title': 'thiếu mã'},
            ],
          },
          {
            'type': 'AMENITY',
            'amenityId': 'a1',
            'kind': 'ELEVATOR',
            'title': 'Thang máy G–3',
            'point': {'floorId': 'f2', 'x': 1, 'y': 2},
            'minutes': 1,
          },
        ],
      });
      expect(reply.clarify!.options.single.value, 'yes');
      final visit = reply.cards.first as AssistantItineraryCard;
      expect(visit.stops.single.title, 'Tiniworld');
      expect(visit.totalMinutes, 163);
      final lift = reply.cards.last as AssistantAmenityCard;
      expect(lift.point!.floorId, 'f2');
      expect(lift.minutes, 1);
    },
  );

  test('An earlier conversation is read with each answer and its cards', () {
    final conversation = AssistantConversation.fromJson({
      'conversationId': 'c-9',
      'title': 'Chào',
      'messages': [
        {'role': 'user', 'content': 'WC ở đâu?'},
        {
          'role': 'assistant',
          'content': 'Ở tầng 2.',
          'answer': {
            'reply': 'Ở tầng 2.',
            'cards': [
              {'type': 'POI', 'poiId': 'p', 'title': 'Cửa hàng'},
            ],
          },
        },
        {'role': 'user', 'content': '  '},
      ],
    })!;
    expect(conversation.messages.map((m) => m.fromVisitor), [true, false]);
    expect(conversation.messages.last.reply!.cards.single.title, 'Cửa hàng');
    final summary = AssistantConversationSummary.fromJson({
      'conversationId': 'c-9',
      'title': 'WC ở đâu?',
      'updatedAt': '2026-10-18T13:43:02.963773+00:00',
      'turns': 2,
    })!;
    expect(summary.updatedAt!.isUtc, isTrue);
    expect(summary.turns, 2);
  });

  test('Reply parsing drops malformed cards and actions', () {
    final reply = AssistantReply.fromJson({
      'reply': 'Xin chào',
      'cards': [
        {'type': 'POI', 'poiId': 'p', 'title': 'Cửa hàng'},
        {'type': 'POI', 'title': 'Thiếu mã'},
        {'type': 'EVENT', 'eventId': 'e', 'title': 'Sự kiện'},
        'rác',
      ],
      'actions': [
        {'type': 'OPEN_POI', 'label': 'Mở', 'buildingId': 'b', 'poiId': 'p'},
        {'type': 'UNKNOWN', 'label': 'x', 'buildingId': 'b'},
      ],
      'suggestions': ['Hỏi tiếp', '  ', 3],
    });
    expect(reply.cards.map((c) => c.title), ['Cửa hàng', 'Sự kiện']);
    expect(reply.actions.single.type, AssistantActionType.openPoi);
    expect(reply.suggestions, ['Hỏi tiếp']);
  });

  test('Local time carries the offset', () {
    final text = ApiAssistantSource.localTime(DateTime(2026, 10, 16, 9, 5));
    expect(text, matches(r'^2026-10-16T09:05:00[+-]\d\d:\d\d$'));
  });
}
