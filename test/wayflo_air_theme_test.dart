import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/app_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';

double contrast(Color a, Color b) {
  final first = a.computeLuminance();
  final second = b.computeLuminance();
  return first > second
      ? (first + .05) / (second + .05)
      : (second + .05) / (first + .05);
}

void main() {
  test('Air theme has readable action and secondary text colors', () {
    expect(
      contrast(Colors.white, AppColors.primary),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppColors.textSecondary, AppColors.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(
      contrast(AppColors.textMuted, AppColors.surface),
      greaterThanOrEqualTo(4.5),
    );
    expect(AppTheme.light.colorScheme.primary, AppColors.primary);
    expect(AppTheme.light.scaffoldBackgroundColor, AppColors.background);
    expect(AppUi.cardRadius, WayFloTokens.radiusCardValue);
    expect(AppUi.sheetRadius, WayFloTokens.radiusSheetValue);
  });

  test('App compatibility colors resolve to semantic WayFlo tokens', () {
    expect(AppColors.textSecondary, WayFloTokens.textSecondary);
    expect(AppColors.background, WayFloTokens.bgSecondary);
    expect(AppColors.border, WayFloTokens.borderSubtle);
  });

  testWidgets('Shared button keeps readable disabled state and touch size', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: AppPrimaryButton(text: 'Tiếp tục', onPressed: null),
        ),
      ),
    );
    final button = tester.widget<ElevatedButton>(find.byType(ElevatedButton));
    expect(
      button.style!.foregroundColor!.resolve({WidgetState.disabled}),
      WayFloTokens.disabledLabel,
    );
    expect(
      tester.getSize(find.byType(ElevatedButton)).height,
      greaterThanOrEqualTo(48),
    );
    expect(tester.takeException(), isNull);
  });
}
