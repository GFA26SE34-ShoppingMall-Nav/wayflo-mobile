import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/dismiss_keyboard_on_tap_outside.dart';

void main() {
  testWidgets(
    'touch outside fields dismisses; field switching and buttons still work',
    (t) async {
      final first = FocusNode();
      final second = FocusNode();
      addTearDown(first.dispose);
      addTearDown(second.dispose);
      var taps = 0;
      await t.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          builder: (_, child) => DismissKeyboardOnTapOutside(child: child!),
          home: Scaffold(
            body: Column(
              children: [
                TextField(key: const Key('first'), focusNode: first),
                TextFormField(key: const Key('second'), focusNode: second),
                const Text('Outside'),
                TextButton(
                  onPressed: () => taps++,
                  child: const Text('Action'),
                ),
              ],
            ),
          ),
        ),
      );
      await t.enterText(find.byKey(const Key('first')), 'Giữ nội dung');
      await t.tap(find.text('Outside'));
      await t.pumpAndSettle();
      expect(first.hasFocus, isFalse);
      expect(t.testTextInput.isVisible, isFalse);
      expect(find.text('Giữ nội dung'), findsOneWidget);
      await t.tap(find.byKey(const Key('first')));
      await t.pump();
      await t.tap(find.byKey(const Key('second')));
      await t.pumpAndSettle();
      expect(second.hasFocus, isTrue);
      expect(t.testTextInput.isVisible, isTrue);
      await t.tap(find.text('Action'));
      await t.pumpAndSettle();
      expect(taps, 1);
      expect(second.hasFocus, isFalse);
    },
  );
}
