import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_bottom_actions.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_option_tile.dart';

void main() {
  testWidgets('Compact user type card is 72px and remains selectable', (
    tester,
  ) async {
    var selected = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 350,
            child: SetupOptionTile(
              compact: true,
              icon: Icons.person_outline,
              title: 'Nhân viên văn phòng',
              selected: false,
              onTap: () => selected = true,
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(SetupOptionTile)).height, 72);
    await tester.tap(find.byType(SetupOptionTile));
    expect(selected, isTrue);
  });

  testWidgets('Skip and continue share a row; skip works without a selection', (
    tester,
  ) async {
    var skipped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 350,
            child: SetupBottomActions(
              horizontal: true,
              primaryText: 'Tiếp tục',
              primaryEnabled: false,
              onPrimary: () {},
              onSkip: () => skipped = true,
            ),
          ),
        ),
      ),
    );
    final skip = find.widgetWithText(OutlinedButton, 'Bỏ qua');
    final next = find.widgetWithText(ElevatedButton, 'Tiếp tục');
    expect(tester.getCenter(skip).dy, tester.getCenter(next).dy);
    expect(tester.getSize(skip).height, greaterThanOrEqualTo(48));
    expect(tester.widget<ElevatedButton>(next).onPressed, isNull);
    await tester.tap(skip);
    expect(skipped, isTrue);
    expect(tester.takeException(), isNull);
  });
}
