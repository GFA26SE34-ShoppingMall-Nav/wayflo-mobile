import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/assistant/presentation/assistant_feedback.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_assistant_page.dart';

class _Assistant extends AssistantSource {
  _Assistant({this.fail = false, this.opened});
  bool fail;
  final AssistantConversation? opened;
  final List<
    ({String conversationId, String messageId, AssistantFeedback? feedback})
  >
  sent = [];

  @override
  Future<AssistantReply> chat(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  }) async => const AssistantReply(
    reply: 'Highlands ở tầng 2.',
    conversationId: 'c-1',
    messageId: 'm-1',
  );

  @override
  Future<List<AssistantConversationSummary>> conversations({
    int limit = 20,
  }) async => [
    AssistantConversationSummary(
      conversationId: 'c-9',
      title: 'Highlands ở đâu?',
      preview: 'Highlands ở tầng 2.',
      updatedAt: DateTime(2026, 11, 5, 9),
    ),
  ];

  @override
  Future<AssistantConversation> conversation(String conversationId) async =>
      opened!;

  @override
  Future<void> sendFeedback(
    String conversationId,
    String messageId,
    AssistantFeedback? feedback,
  ) async {
    sent.add((
      conversationId: conversationId,
      messageId: messageId,
      feedback: feedback,
    ));
    if (fail) throw StateError('offline');
  }
}

Future<void> _ask(WidgetTester tester, _Assistant assistant) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: VisitorAssistantPage(source: assistant)),
    ),
  );
  await tester.enterText(find.byType(TextField), 'Highlands ở đâu?');
  await tester.pump();
  await tester.tap(find.byTooltip('Gửi tin nhắn'));
  await tester.pumpAndSettle();
}

Finder _thumb(bool up) =>
    find.byTooltip(up ? 'Câu trả lời hữu ích' : 'Câu trả lời chưa ổn');

bool _lit(WidgetTester tester, bool up) =>
    tester
        .widget<IconButton>(
          find.ancestor(of: _thumb(up), matching: find.byType(IconButton)),
        )
        .isSelected ??
    false;

void main() {
  testWidgets(
    'Thumbs up lights at once, is sent, and a second tap takes it back',
    (tester) async {
      final assistant = _Assistant();
      await _ask(tester, assistant);
      // The greeting has no buttons: only the answer does.
      expect(_thumb(true), findsOneWidget);

      await tester.tap(_thumb(true));
      await tester.pumpAndSettle();
      expect(_lit(tester, true), isTrue);
      expect(assistant.sent.single.conversationId, 'c-1');
      expect(assistant.sent.single.messageId, 'm-1');
      expect(assistant.sent.single.feedback?.rating, AssistantRating.like);

      await tester.tap(_thumb(true));
      await tester.pumpAndSettle();
      expect(_lit(tester, true), isFalse);
      expect(assistant.sent.last.feedback, isNull);
    },
  );

  testWidgets(
    'Thumbs down: suggestions fill the one comment box, the visitor adds to it, and it is sent as one text',
    (tester) async {
      final assistant = _Assistant();
      await _ask(tester, assistant);

      await tester.tap(_thumb(false));
      await tester.pumpAndSettle();
      expect(find.text('Câu trả lời chưa ổn ở đâu?'), findsOneWidget);
      expect(
        find.textContaining('Câu hỏi và câu trả lời này được gửi kèm'),
        findsOneWidget,
      );
      final box = find.byType(TextField).last;
      await tester.tap(find.text('Chỉ đường sai'));
      await tester.pump();
      expect(tester.widget<TextField>(box).controller!.text, 'Chỉ đường sai');
      await tester.tap(find.text('Thông tin sai'));
      await tester.tap(find.text('Chỉ đường sai'));
      await tester.pump();
      expect(
        tester.widget<TextField>(box).controller!.text,
        'Chỉ đường sai, thông tin sai',
      );
      await tester.enterText(
        box,
        '${tester.widget<TextField>(box).controller!.text}, quán ở tầng 3  ',
      );
      await tester.tap(find.text('Gửi'));
      await tester.pumpAndSettle();

      final feedback = assistant.sent.single.feedback!;
      expect(feedback.rating, AssistantRating.dislike);
      expect(feedback.comment, 'Chỉ đường sai, thông tin sai, quán ở tầng 3');
      expect(_lit(tester, false), isTrue);
    },
  );

  testWidgets(
    'Closing the sheet still keeps the thumbs down, without a comment',
    (tester) async {
      final assistant = _Assistant();
      await _ask(tester, assistant);

      await tester.tap(_thumb(false));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      final feedback = assistant.sent.single.feedback!;
      expect(feedback.rating, AssistantRating.dislike);
      expect(feedback.comment, isNull);
      expect(_lit(tester, false), isTrue);
    },
  );

  testWidgets('A rating that cannot be sent goes back and says so', (
    tester,
  ) async {
    final assistant = _Assistant(fail: true);
    await _ask(tester, assistant);

    await tester.tap(_thumb(true));
    await tester.pump();
    await tester.pump();
    expect(_lit(tester, true), isFalse);
    expect(find.text('Chưa gửi được đánh giá'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 4));
  });

  testWidgets('An earlier conversation shows the ratings already given', (
    tester,
  ) async {
    final assistant = _Assistant(
      opened: AssistantConversation.fromJson({
        'conversationId': 'c-9',
        'title': 'Highlands ở đâu?',
        'messages': [
          {'role': 'user', 'content': 'Highlands ở đâu?'},
          {
            'role': 'assistant',
            'content': 'Highlands ở tầng 2.',
            'answer': {
              'reply': 'Highlands ở tầng 2.',
              'conversationId': 'c-9',
              'messageId': 'm-9',
            },
            'feedback': {'rating': 'DISLIKE', 'comment': 'Thông tin sai'},
          },
        ],
      }),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: VisitorAssistantPage(source: assistant)),
      ),
    );
    await tester.tap(find.byTooltip('Cuộc trò chuyện'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cuộc trò chuyện cũ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Highlands ở đâu?').last);
    await tester.pumpAndSettle();

    expect(_lit(tester, false), isTrue);
    expect(_lit(tester, true), isFalse);
  });

  test('Reads the answer id and a stored rating', () {
    expect(
      AssistantReply.fromJson({'reply': 'Ok', 'messageId': 'm-1'}).messageId,
      'm-1',
    );
    expect(
      AssistantReply.fromJson({'reply': 'Ok', 'messageId': ''}).messageId,
      isNull,
    );
    final like = AssistantFeedback.fromJson({
      'rating': 'LIKE',
      'comment': ' ',
    })!;
    expect(like.rating, AssistantRating.like);
    expect(like.comment, isNull);
    expect(
      AssistantFeedback.fromJson({
        'rating': 'DISLIKE',
        'comment': 'Không giúp được',
      })!.comment,
      'Không giúp được',
    );
    expect(AssistantFeedback.fromJson({'rating': 'UP'}), isNull);
    expect(AssistantFeedback.fromJson({'rating': 'NONE'}), isNull);
  });

  test('A suggestion is added to the comment once, after a comma', () {
    expect(withSuggestion('', 'Thông tin sai'), 'Thông tin sai');
    expect(
      withSuggestion('Quán đóng cửa rồi.', 'Thông tin sai'),
      'Quán đóng cửa rồi, thông tin sai',
    );
    expect(
      withSuggestion('thông tin sai mất rồi', 'Thông tin sai'),
      'thông tin sai mất rồi',
    );
    final full = 'x' * AssistantFeedback.maxComment;
    expect(withSuggestion(full, 'Thông tin sai'), full);
  });
}
