import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/app_filter_chip.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';

double _contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return first > second
      ? (first + .05) / (second + .05)
      : (second + .05) / (first + .05);
}

void main() {
  test('semantic action color keeps white labels readable', () {
    expect(
      _contrast(WayFloTokens.actionBlue, WayFloTokens.bgPrimary),
      greaterThanOrEqualTo(4.5),
    );
    expect(WayFloTokens.minimumTouchTarget, 44);
    expect(WayFloTokens.radiusSheetValue, 24);
    expect(WayFloTokens.brandBlue, const Color(0xFF0066F5));
    expect(WayFloTokens.textPrimary, const Color(0xFF101C33));
    expect(WayFloTokens.textSecondary, const Color(0xFF526078));
    expect(WayFloTokens.surfaceBorder, const Color(0xFFE1E6EF));
  });

  test('root theme consumes WayFlo semantic roles', () {
    final theme = AppTheme.light;
    expect(theme.colorScheme.primary, WayFloTokens.actionBlue);
    expect(theme.scaffoldBackgroundColor, WayFloTokens.bgSecondary);
    expect(theme.textTheme.bodyLarge!.fontSize, 16);
    expect(theme.textTheme.titleMedium!.fontSize, 17);
    expect(theme.dividerTheme.color, WayFloTokens.separator);
  });

  test('dark-ready theme maps semantic surfaces without enabling it', () {
    final theme = AppTheme.dark;
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, WayFloTokens.darkBgSecondary);
    expect(theme.colorScheme.surface, WayFloTokens.darkBgPrimary);
    expect(theme.colorScheme.onSurface, WayFloTokens.darkTextPrimary);
    expect(theme.colorScheme.outlineVariant, WayFloTokens.darkBorderSubtle);
  });

  testWidgets('shared visitor controls use HIG geometry and touch targets', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Column(
            children: [
              AppPrimaryButton(text: 'Tiếp tục', onPressed: () {}),
              AppFilterChip(
                label: 'Gần tôi',
                selected: false,
                onSelected: (_) {},
              ),
            ],
          ),
        ),
      ),
    );

    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    final buttonShape =
        button.style!.shape!.resolve({})! as RoundedRectangleBorder;
    expect(buttonShape.borderRadius, WayFloTokens.radiusButton);
    expect(tester.getSize(find.byType(ElevatedButton)).height, 48);
    expect(tester.getSize(find.byType(ChoiceChip)).height, 44);
    expect(tester.takeException(), isNull);
  });
}
