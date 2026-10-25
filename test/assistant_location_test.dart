import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';
import 'package:wayflo_mobile/features/assistant/presentation/assistant_cards.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_assistant_page.dart';

class _Assistant extends AssistantSource {
  _Assistant(this.answers);
  final List<AssistantReply> answers;
  final List<
    ({String message, AssistantContext context, AssistantReplyTo? replyTo})
  >
  turns = [];

  @override
  Future<AssistantReply> chat(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  }) async {
    turns.add((message: message, context: context, replyTo: replyTo));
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

/// A phone that answers with [fix], recording whether the prompt could show.
class _Phone {
  _Phone(this.fix);
  AssistantLocation? Function() fix;
  final List<bool> asked = [];

  Future<AssistantLocation?> locate({required bool ask}) async {
    asked.add(ask);
    return fix();
  }
}

AssistantLocation _here({Duration age = Duration.zero}) => AssistantLocation(
  latitude: 10.7765,
  longitude: 106.7009,
  accuracyM: 20,
  at: DateTime.now().subtract(age),
);

const _askWhere = AssistantReply(
  reply: 'Bạn đang ở khu vực nào?',
  conversationId: 'c-1',
  clarify: AssistantClarify(
    id: 'c_loc',
    kind: 'NEED_LOCATION',
    question: 'Bạn đang ở khu vực nào?',
    options: [
      AssistantClarifyOption(
        label: 'Chia sẻ vị trí',
        value: 'REQUEST_LOCATION',
        action: AssistantClarifyOption.requestLocation,
      ),
    ],
  ),
);

const _found = AssistantReply(
  reply: 'Saigon Centre cách bạn khoảng 0,8 km.',
  cards: [
    AssistantBuildingCard(
      buildingId: 'b-1',
      title: 'Saigon Centre',
      subtitle: '0,8 km · Đang mở · đóng 22:00',
      openNow: true,
      hours: '09:30-22:00',
      distanceM: 820,
    ),
  ],
);

Future<void> _open(
  WidgetTester tester,
  _Assistant assistant,
  _Phone phone,
) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: VisitorAssistantPage(source: assistant, locator: phone.locate),
      ),
    ),
  );
  await tester.pump();
}

Future<void> _say(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(TextField), text);
  await tester.tap(find.byTooltip('Gửi tin nhắn'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('A recent position goes with the turn, without a prompt', (
    tester,
  ) async {
    final assistant = _Assistant([_found]);
    final phone = _Phone(() => _here());
    await _open(tester, assistant, phone);

    await _say(tester, 'Toà nào gần tôi nhất?');

    final context = assistant.turns.single.context;
    expect(context.location?.latitude, 10.7765);
    expect(context.capabilities, ['QR_START', 'LOCATION']);
    expect(phone.asked, everyElement(isFalse));
  });

  testWidgets('An old position or none is not sent', (tester) async {
    final assistant = _Assistant([_found]);
    final phone = _Phone(() => _here(age: const Duration(minutes: 5)));
    await _open(tester, assistant, phone);

    await _say(tester, 'Toà nào gần tôi nhất?');
    phone.fix = () => null;
    await _say(tester, 'Còn toà nào khác không?');

    expect(assistant.turns.map((t) => t.context.location), [null, null]);
  });

  testWidgets(
    'Sharing the position asks for it, then answers the question with it',
    (tester) async {
      final assistant = _Assistant([_askWhere, _found]);
      final phone = _Phone(() => null);
      await _open(tester, assistant, phone);
      await _say(tester, 'Toà nào gần tôi nhất?');

      phone.fix = () => _here();
      await tester.tap(find.text('Chia sẻ vị trí'));
      await tester.pumpAndSettle();

      expect(phone.asked.last, isTrue);
      final turn = assistant.turns.last;
      expect(turn.replyTo?.clarifyId, 'c_loc');
      expect(turn.replyTo?.value, 'REQUEST_LOCATION');
      expect(turn.context.location?.longitude, 106.7009);
      expect(find.text('Cách khoảng 820 m'), findsOneWidget);
    },
  );

  testWidgets('A refused position sends nothing and says why', (tester) async {
    final assistant = _Assistant([_askWhere]);
    final phone = _Phone(() => null);
    await _open(tester, assistant, phone);
    await _say(tester, 'Toà nào gần tôi nhất?');

    await tester.tap(find.text('Chia sẻ vị trí'));
    await tester.pumpAndSettle();

    expect(assistant.turns, hasLength(1));
    expect(find.textContaining('Chưa lấy được vị trí'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
  });

  test(
    'The request carries the position and a building card its distance',
    () async {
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
                    'data': {
                      'reply': 'Ok',
                      'cards': [
                        {
                          'type': 'BUILDING',
                          'buildingId': 'b-1',
                          'title': 'Saigon Centre',
                          'distanceM': 1234.4,
                        },
                      ],
                    },
                  },
                ),
              );
            },
          ),
        );
      final at = DateTime.utc(2026, 10, 24, 8, 30);
      final reply = await ApiAssistantSource(dio).chat(
        'Toà nào gần tôi?',
        context: AssistantContext(
          location: AssistantLocation(
            latitude: 10.7765,
            longitude: 106.7009,
            accuracyM: 20,
            at: at,
          ),
        ),
      );

      final context = (calls.single.data as Map)['context'] as Map;
      expect(context['location'], {
        'latitude': 10.7765,
        'longitude': 106.7009,
        'accuracyM': 20.0,
        'at': '2026-10-24T08:30:00.000Z',
      });
      expect((reply.cards.single as AssistantBuildingCard).distanceM, 1234);

      await ApiAssistantSource(dio).chat('xin chào');
      expect(
        ((calls.last.data as Map)['context'] as Map).containsKey('location'),
        isFalse,
      );
    },
  );

  test('Distances read as people say them', () {
    expect(distanceText(456), '460 m');
    expect(distanceText(2449), '2,4 km');
    expect(distanceText(12400), '12 km');
  });
}
