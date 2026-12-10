import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/errors/app_exception.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';
import 'package:wayflo_mobile/features/visit_plan/data/visit_plan_models.dart';
import 'package:wayflo_mobile/features/visit_plan/data/visit_plan_source.dart';
import 'package:wayflo_mobile/features/visit_plan/presentation/visit_plan_page.dart';
import 'package:wayflo_mobile/features/visit_plan/presentation/visit_plan_entry.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_assistant_page.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_models.dart';
import 'package:wayflo_mobile/features/assistant/data/assistant_source.dart';

Map<String, dynamic> fixture({int minutes = 30, String status = 'DRAFT'}) => {
  'planId': 'p1',
  'itineraryId': 'p1',
  'version': 1,
  'conversationId': 'c1',
  'buildingId': 'b1',
  'mode': 'ELEVATOR',
  'startKnown': true,
  'canReturnToStart': true,
  'startAt': '2026-11-04T14:00:00+07:00',
  'endAt': '2026-11-04T15:20:00+07:00',
  'returnBy': '2026-11-04T16:00:00+07:00',
  'walkMinutes': 12,
  'bufferMinutes': 10,
  'flexMinutes': 30,
  'feasibility': 'FEASIBLE_UNDER_ASSUMPTIONS',
  'warnings': [],
  'canUndo': true,
  'progress': {'status': status, 'stops': <String, String>{}},
  'stops': [
    {
      'stopId': 's1',
      'poiId': 'poi1',
      'title': 'Cà phê',
      'floorName': 'Tầng G',
      'minutes': minutes,
      'source': 'USER',
      'pinned': false,
      'routeKnown': true,
      'walkMinutes': 4,
      'arriveAt': '2026-11-04T14:05:00+07:00',
      'leaveAt': '2026-11-04T14:35:00+07:00',
      'walkFrom': {'poiId': 'start'},
    },
    {
      'stopId': 's2',
      'poiId': 'poi2',
      'title': 'Mua giày',
      'floorName': 'Tầng 1',
      'minutes': 40,
      'source': 'AUTO',
      'pinned': true,
      'routeKnown': true,
      'walkMinutes': 8,
      'arriveAt': '2026-11-04T14:43:00+07:00',
      'leaveAt': '2026-11-04T15:23:00+07:00',
      'walkFrom': {'poiId': 'poi1'},
    },
  ],
};

class FakeVisits implements VisitPlanSource {
  VisitPlan current = VisitPlan(fixture());
  int previews = 0, commits = 0, gets = 0, progresses = 0;
  bool failLoad = false, failPreview = false;
  Map<String, dynamic>? lastOperation;
  @override
  Future<VisitPlan> get(String id) async {
    gets++;
    if (failLoad) throw const ServerException('Không kết nối được');
    return current;
  }

  @override
  Future<List<VisitPlan>> list() async => [current];
  @override
  Future<List<VisitStop>> alternatives(String id, String stopId) async => [
    VisitStop({
      ...current.stops.first.json,
      'poiId': 'chosen-poi',
      'title': 'Nhà sách',
    }),
    VisitStop({
      ...current.stops.first.json,
      'poiId': 'other-poi',
      'title': 'Cửa hàng khác',
    }),
  ];
  @override
  Future<VisitProposal> preview(
    String id,
    int version,
    Map<String, dynamic> operation,
  ) async {
    previews++;
    lastOperation = operation;
    if (failPreview) throw const ServerException('Kế hoạch đã thay đổi.');
    return proposal(id, 'q1');
  }

  @override
  Future<VisitProposal> proposal(String id, String proposalId) async =>
      VisitProposal({
        'proposalId': 'q1',
        'canApply': true,
        'plan': fixture(minutes: 45),
        'before': fixture(),
        'changes': [
          {'kind': 'DURATION', 'title': 'Cà phê', 'before': 30, 'after': 45},
        ],
      });
  @override
  Future<VisitPlan> commit(String id, String proposalId) async {
    commits++;
    current = VisitPlan(fixture(minutes: 45));
    return current;
  }

  @override
  Future<VisitPlan> progress(
    String id,
    int version,
    String operationId,
    String action, {
    String? stopId,
  }) async {
    progresses++;
    final next = visitMap(jsonDecode(jsonEncode(current.json)));
    if (action == 'START') (next['progress'] as Map)['status'] = 'ACTIVE';
    if (action == 'ARRIVE') {
      ((next['progress'] as Map)['stops'] as Map)[stopId] = 'ARRIVED';
    }
    current = VisitPlan(next);
    return current;
  }

  @override
  Future<void> delete(String id) async {}
}

class _PlanAssistant implements AssistantSource {
  @override
  Future<AssistantReply> chat(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  }) async => AssistantReply.fromJson({
    'reply': 'Đây là lộ trình',
    'conversationId': 'c1',
    'cards': [
      {
        ...fixture(),
        'type': 'ITINERARY',
        'title': 'Bản cũ',
        'planVersion': 1,
        'stops': [
          {'poiId': 'old', 'title': 'Quán cũ trong snapshot'},
        ],
      },
    ],
  });
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AnswerAssistant implements AssistantSource {
  @override
  Future<AssistantReply> chat(
    String message, {
    List<AssistantTurn> history = const [],
    String? conversationId,
    AssistantContext context = const AssistantContext(),
    AssistantReplyTo? replyTo,
    AssistantEvent? event,
  }) async => AssistantReply.fromJson({
    'reply': 'Bữa trưa ở **Phở 24**:\n1. **Phở 24** · tầng 3',
    'conversationId': 'c1',
    'cards': [],
  });
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> open(
  WidgetTester tester,
  FakeVisits source, {
  String? proposalId,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: VisitPlanPage(planId: 'p1', proposalId: proposalId, source: source),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('venue times preserve offset and navigation mode survives parsing', () {
    final plan = VisitPlan(fixture());
    expect(plan.end, '15:20');
    expect(plan.mode.code, 'ELEVATOR');
    expect(plan.stops.first.walkFrom!.toJson(), {'poiId': 'start'});
    expect(plan.stops[1].pinned, isTrue);
  });

  test('a plan on another day says which day', () {
    final plan = VisitPlan(fixture());
    expect(plan.start, '14:00');
    expect(plan.day(DateTime(2026, 11, 4, 23)), isNull);
    expect(plan.day(DateTime(2026, 11, 3, 22, 46)), 'Ngày mai (04/11)');
    expect(plan.day(DateTime(2026, 11, 5, 9)), 'Hôm qua (04/11)');
    expect(plan.day(DateTime(2026, 11, 20)), 'Ngày 04/11');
  });

  testWidgets('dedicated page shows timeline and explicit missing return leg', (
    tester,
  ) async {
    final source = FakeVisits();
    await open(tester, source);
    expect(find.text('Lộ trình của bạn'), findsOneWidget);
    expect(find.text('Cà phê'), findsOneWidget);
    await tester.tap(find.byTooltip('Lưu ý về giờ dự kiến'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Chưa tính đường quay về'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Kết thúc khoảng 15:20'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Kết thúc khoảng 15:20'), findsOneWidget);
    expect(find.text('Bắt đầu buổi đi'), findsOneWidget);
    expect(find.text('Hỏi trợ lý'), findsOneWidget);
  });

  testWidgets(
    'an answer asked from the plan is shown formatted, not as markdown',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: VisitPlanPage(
            planId: 'p1',
            source: FakeVisits(),
            assistant: _AnswerAssistant(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Hỏi trợ lý'));
      await tester.tap(find.text('Hỏi trợ lý'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'sao không có quán ăn');
      await tester.ensureVisible(find.text('Nhờ trợ lý đề xuất'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nhờ trợ lý đề xuất'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Trợ lý Wayflo'), findsOneWidget);
      expect(find.textContaining('**'), findsNothing);
      expect(find.text('1.'), findsOneWidget);
    },
  );

  testWidgets('a change shows the plan after it, with what changed marked', (
    tester,
  ) async {
    final after = fixture(minutes: 45);
    ((after['stops'] as List)[1] as Map)['title'] = 'Giày mới';
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VisitProposalSheet(
            proposal: VisitProposal({
              'proposalId': 'q1',
              'canApply': true,
              'plan': after,
              'before': fixture(),
              'changes': [
                {
                  'kind': 'DURATION',
                  'title': 'Cà phê',
                  'stopId': 's1',
                  'before': 30,
                  'after': 45,
                },
                {
                  'kind': 'REPLACED',
                  'title': 'Mua giày',
                  'stopId': 's2',
                  'after': 'Giày mới',
                },
                {
                  'kind': 'TIME',
                  'title': 'Mua giày',
                  'stopId': 's2',
                  'before': '14:43',
                  'after': '14:58',
                },
                {'kind': 'REMOVED', 'title': 'Nhà sách', 'stopId': 's3'},
              ],
            }),
          ),
        ),
      ),
    );
    expect(
      find.text(
        'Cà phê: ở thêm 15 phút, Đổi Mua giày → Giày mới và 1 thay đổi khác',
      ),
      findsOneWidget,
    );
    expect(find.text('Lộ trình sau khi đổi'), findsOneWidget);
    expect(find.text('14:05–14:35'), findsOneWidget);
    expect(find.text('Đổi thời lượng'), findsOneWidget);
    expect(find.text('Đổi chỗ'), findsOneWidget);
    expect(find.text('Bỏ khỏi lộ trình: Nhà sách'), findsOneWidget);
    expect(find.textContaining('Giờ ghé'), findsNothing);
  });

  testWidgets('canceling preview does not commit or change duration', (
    tester,
  ) async {
    final source = FakeVisits();
    await open(tester, source);
    await tester.tap(find.byTooltip('Tùy chỉnh Cà phê'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ở thêm 15 phút'));
    await tester.pumpAndSettle();
    expect(source.lastOperation, {
      'stopId': 's1',
      'type': 'RESIZE',
      'minutes': 45,
    });
    expect(find.text('Cà phê: ở thêm 15 phút'), findsOneWidget);
    await tester.ensureVisible(find.text('Giữ lộ trình cũ'));
    await tester.tap(find.text('Giữ lộ trình cũ'));
    await tester.pumpAndSettle();
    expect(source.commits, 0);
    expect(source.current.stops.first.minutes, 30);
  });

  testWidgets(
    'applying a preview commits the exact proposal and updates page',
    (tester) async {
      final source = FakeVisits();
      await open(tester, source, proposalId: 'q1');
      await tester.ensureVisible(find.text('Áp dụng thay đổi'));
      await tester.tap(find.text('Áp dụng thay đổi'));
      await tester.pumpAndSettle();
      expect(source.commits, 1);
      expect(find.text('Tầng G · 45 phút'), findsOneWidget);
    },
  );

  testWidgets('progress is manual and current stop can still extend its stay', (
    tester,
  ) async {
    final source = FakeVisits();
    await open(tester, source);
    await tester.tap(find.text('Bắt đầu buổi đi'));
    await tester.pumpAndSettle();
    expect(source.progresses, 1);
    expect(find.text('BÂY GIỜ'), findsOneWidget);
    await tester.tap(find.text('Đã đến'));
    await tester.pumpAndSettle();
    expect(find.text('Xong, đi tiếp'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byTooltip('Tùy chỉnh Cà phê'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Tùy chỉnh Cà phê'));
    await tester.pumpAndSettle();
    expect(find.text('Ở thêm 15 phút'), findsOneWidget);
  });

  testWidgets(
    'errors keep the current plan and require refresh before another edit',
    (tester) async {
      final source = FakeVisits()..failPreview = true;
      await open(tester, source);
      await tester.tap(find.byTooltip('Tùy chỉnh Cà phê'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ở thêm 15 phút'));
      await tester.pumpAndSettle();
      expect(find.text('Kế hoạch đã thay đổi.'), findsOneWidget);
      expect(source.current.stops.first.minutes, 30);
      await tester.tap(find.text('Tải lại'));
      await tester.pumpAndSettle();
      expect(source.gets, 2);
    },
  );

  testWidgets(
    'large text and narrow screen do not overflow the page or preview',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final source = FakeVisits();
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.8)),
            child: child!,
          ),
          home: VisitPlanPage(planId: 'p1', source: source),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byTooltip('Tùy chỉnh Cà phê'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tùy chỉnh Cà phê'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Ở thêm 15 phút'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('brief is short and does not require location permission', (
    tester,
  ) async {
    VisitBrief? brief;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                brief = await showVisitBrief(context);
              },
              child: const Text('Create'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Uống cà phê'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Thang máy'));
    await tester.tap(find.text('Thang máy'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Lên lộ trình'));
    await tester.tap(find.text('Lên lộ trình'));
    await tester.pumpAndSettle();
    expect(brief?.message, contains('120 phút'));
    expect(brief?.message, contains('uống cà phê'));
    expect(brief?.message, contains('chỉ đi thang máy'));
    expect(brief?.message, isNot(contains('ELEVATOR')));
    expect(brief?.routeMode, 'ELEVATOR');
  });

  testWidgets(
    'replace lists places and previews only the selected destination',
    (tester) async {
      final source = FakeVisits();
      await open(tester, source);
      await tester.ensureVisible(find.text('Đổi nơi').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Đổi nơi').first);
      await tester.pumpAndSettle();
      expect(source.previews, 0);
      expect(find.text('Nhà sách'), findsOneWidget);
      expect(find.text('Cửa hàng khác'), findsOneWidget);
      await tester.tap(find.text('Nhà sách'));
      await tester.pumpAndSettle();
      expect(source.lastOperation, {
        'type': 'REPLACE',
        'stopId': 's1',
        'poiId': 'chosen-poi',
      });
      expect(source.commits, 0);
      expect(find.text('Lộ trình sau khi đổi'), findsOneWidget);
    },
  );

  testWidgets('pin saves immediately without a comparison modal', (
    tester,
  ) async {
    final source = FakeVisits();
    await open(tester, source);
    await tester.tap(find.byTooltip('Tùy chỉnh Cà phê'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Giữ địa điểm · không tự đổi hoặc bỏ'));
    await tester.pumpAndSettle();
    expect(source.lastOperation, {
      'type': 'PIN',
      'stopId': 's1',
      'pinned': true,
    });
    expect(source.commits, 1);
    expect(find.byType(VisitProposalSheet), findsNothing);
  });

  testWidgets(
    'chat cards refresh canonical content on return and collapse older cards',
    (tester) async {
      final visits = FakeVisits();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VisitorAssistantPage(
              source: _PlanAssistant(),
              visitPlans: visits,
            ),
          ),
        ),
      );
      await tester.enterText(find.byType(TextField), 'Lên lộ trình');
      await tester.tap(find.byTooltip('Gửi tin nhắn'));
      await tester.pumpAndSettle();
      expect(find.text('Quán cũ trong snapshot'), findsNothing);
      expect(find.text('Cà phê'), findsOneWidget);
      await tester.ensureVisible(find.text('Xem & chỉnh lộ trình'));
      await tester.tap(find.text('Xem & chỉnh lộ trình'));
      await tester.pumpAndSettle();
      final changed = fixture()..['version'] = 2;
      (changed['stops'] as List).first['title'] = 'Quán đã đổi';
      visits.current = VisitPlan(changed);
      await tester.tap(find.byTooltip('Quay lại').last);
      await tester.pumpAndSettle();
      expect(find.text('Quán đã đổi'), findsOneWidget);
      expect(find.text('Cà phê'), findsNothing);
      await tester.enterText(find.byType(TextField), 'Xem lại');
      await tester.tap(find.byTooltip('Gửi tin nhắn'));
      await tester.pumpAndSettle();
      final summaries = tester.widgetList<VisitPlanSummary>(
        find.byType(VisitPlanSummary),
      );
      expect(summaries.where((s) => s.compact).length, 1);
      expect(summaries.last.card.stops.first.title, 'Quán đã đổi');
    },
  );

  test(
    'directions to subsequent stops start from the last visited stop instead of asking for a start point',
    () {
      // Stop 1 without a known start point returns null so RouteSetupPage asks for a start point.
      final noStartPlan = VisitPlan({
        ...fixture(status: 'ACTIVE'),
        'startKnown': false,
        'stops': [
          {
            'stopId': 's1',
            'poiId': 'routine',
            'title': 'Routine',
            'floorName': 'Tầng 1',
            'minutes': 30,
            'walkFrom': null,
          },
          {
            'stopId': 's2',
            'poiId': 'bitis',
            'title': "Biti's",
            'floorName': 'Tầng 1',
            'minutes': 30,
            'walkFrom': {'poiId': 'routine'},
            'walkFromLabel': 'Routine',
          },
          {
            'stopId': 's3',
            'poiId': 'miniso',
            'title': 'Miniso',
            'floorName': 'Tầng 2',
            'minutes': 30,
            'walkFrom': {'poiId': 'bitis'},
            'walkFromLabel': "Biti's",
          },
          {
            'stopId': 's4',
            'poiId': 'phuclong',
            'title': 'Phúc Long',
            'floorName': 'Tầng 3',
            'minutes': 30,
            'walkFrom': {'poiId': 'miniso'},
            'walkFromLabel': 'Miniso',
          },
        ],
      });
      expect(
        VisitPlanPage.preparedRouteFor(
          noStartPlan,
          stop: noStartPlan.stops[0],
          directions: true,
        ),
        isNull,
      );

      // Once Routine (s1) is DONE, directions to Biti's (s2) start directly from Routine.
      final afterFirstDone = VisitPlan({
        ...noStartPlan.json,
        'progress': {
          'status': 'ACTIVE',
          'stops': {'s1': 'DONE'},
        },
      });
      final leg2 = VisitPlanPage.preparedRouteFor(
        afterFirstDone,
        stop: afterFirstDone.stops[1],
        directions: true,
      )!;
      expect((leg2.start.endpoint as PoiEndpoint).poiId, 'routine');
      expect(leg2.start.title, 'Routine');
      expect(leg2.destination.poiId, 'bitis');
      expect(leg2.mode, RouteMode.elevator);

      // If Biti's (s2) is SKIPPED, directions to Miniso (s3) still start from Routine (the last actually visited stop), not Biti's!
      final afterSecondSkipped = VisitPlan({
        ...noStartPlan.json,
        'progress': {
          'status': 'ACTIVE',
          'stops': {'s1': 'DONE', 's2': 'SKIPPED'},
        },
      });
      final leg3 = VisitPlanPage.preparedRouteFor(
        afterSecondSkipped,
        stop: afterSecondSkipped.stops[2],
        directions: true,
      )!;
      expect((leg3.start.endpoint as PoiEndpoint).poiId, 'routine');
      expect(leg3.start.title, 'Routine');
      expect(leg3.destination.poiId, 'miniso');
    },
  );
}
