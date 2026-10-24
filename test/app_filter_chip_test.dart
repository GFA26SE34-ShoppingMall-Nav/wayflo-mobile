import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/app_filter_chip.dart';

void main() {
  testWidgets('filter geometry does not change with page chip themes', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              for (final radius in [4.0, 30.0])
                Theme(
                  data: ThemeData.light().copyWith(
                    chipTheme: ChipThemeData(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(radius),
                      ),
                      labelStyle: TextStyle(fontSize: radius),
                    ),
                  ),
                  child: AppFilterChip(
                    label: 'Tất cả',
                    selected: true,
                    onSelected: (_) {},
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final chips = find.byType(ChoiceChip);
    expect(t.getSize(chips.at(0)), t.getSize(chips.at(1)));
    expect(t.getSize(chips.first).height, 40);
    for (final chip in t.widgetList<ChoiceChip>(chips)) {
      expect(chip.labelStyle?.fontSize, 14);
      expect(
        (chip.shape as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(8),
      );
    }
    expect(t.takeException(), isNull);
  });
}
