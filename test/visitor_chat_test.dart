import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_assistant_page.dart';

void main() {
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
    expect(find.text('Trợ lý trực tuyến'), findsOneWidget);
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
      await tester.tap(find.byTooltip('Hội thoại mới'));
      await tester.pumpAndSettle();
      pending.complete('Phản hồi cũ');
      await tester.pumpAndSettle();
      expect(find.text('Phản hồi cũ'), findsNothing);
      expect(find.text('Xin chào'), findsNothing);
    },
  );

  testWidgets('Default assistant is disabled until a real sender exists', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: VisitorAssistantPage())),
    );
    expect(find.text('Chưa kết nối dịch vụ trò chuyện'), findsOneWidget);
    expect(find.text('Dịch vụ trò chuyện chưa khả dụng'), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.enabled, isFalse);
  });
}
