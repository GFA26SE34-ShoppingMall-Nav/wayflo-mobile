import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';

void expectSameRole(TextStyle actual, TextStyle expected) {
  expect(actual.fontFamily, expected.fontFamily);
  expect(actual.fontSize, expected.fontSize);
  expect(actual.height, expected.height);
  expect(actual.fontWeight, expected.fontWeight);
}

void main() {
  test('compatibility styles cannot bring back the old type scale', () {
    expectSameRole(const WfDashTextStyle.pageTitle(), WayFloTypography.title1);
    expectSameRole(
      const WfDashTextStyle.cardTitle(),
      WayFloTypography.headline,
    );
    expectSameRole(const WfDashTextStyle.body(), WayFloTypography.body);
    expectSameRole(const WfDashTextStyle.input(), WayFloTypography.body);
    expectSameRole(const WfDashTextStyle.button(), WayFloTypography.button);
    expectSameRole(const WfDashTextStyle.caption(), WayFloTypography.caption);
    expectSameRole(const MapText.pageTitle(), WayFloTypography.title1);
    expectSameRole(const MapText.cardTitle(), WayFloTypography.headline);
    expectSameRole(const MapText.body(), WayFloTypography.body);
    expectSameRole(WfDashType.pageTitle, WayFloTypography.title1);
    expectSameRole(WfDashType.body, WayFloTypography.body);
    expectSameRole(WfDashTypography.sectionTitle, WayFloTypography.headline);
  });

  test('light and dark inherit the same content typography', () {
    for (final theme in [AppTheme.light, AppTheme.dark]) {
      expectSameRole(theme.textTheme.bodyMedium!, WayFloTypography.body);
      expectSameRole(
        theme.appBarTheme.titleTextStyle!,
        WayFloTypography.title1,
      );
      expectSameRole(theme.textTheme.titleMedium!, WayFloTypography.headline);
      expectSameRole(theme.textTheme.labelSmall!, WayFloTypography.caption);
    }
  });

  test(
    'feature screens select semantic roles instead of overriding font sizes',
    () {
      final violations = <String>[];
      final pattern = RegExp(
        r'\bfontSize\s*:|\b(?:WfDashType|WfDashTextStyle|MapText|MapLabelStyle)\.',
      );
      for (final file in Directory(
        'lib/features',
      ).listSync(recursive: true).whereType<File>()) {
        if (!file.path.endsWith('.dart')) continue;
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          if (pattern.hasMatch(lines[i])) {
            violations.add('${file.path}:${i + 1}');
          }
        }
      }
      expect(
        violations,
        isEmpty,
        reason:
            'Use a WayFloTypography role; adjust the shared role if necessary.',
      );
    },
  );
}
