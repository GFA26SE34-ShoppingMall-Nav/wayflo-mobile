import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_text_style.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_feedback.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/setup_option_tile.dart';

void main() {
  test('Const text roles match approved size, line height and weight', () {
    final roles = <TextStyle, TextStyle>{
      WfDashTextStyle.body(): WfDashType.body,
      WfDashTextStyle.button(): WfDashType.button,
      WfDashTextStyle.caption(): WfDashType.caption,
      WfDashTextStyle.input(): WfDashType.input,
      WfDashTextStyle.cardTitle(): WfDashType.cardTitle,
      WfDashTextStyle.pageTitle(): WfDashType.pageTitle,
      WfDashTextStyle.metric(): WfDashType.metric,
      WfDashTextStyle.metricSmall(): WfDashType.metricSmall,
    };
    for (final entry in roles.entries) {
      expect(entry.key.fontFamily, WayFloTokens.fontFamily);
      expect(entry.key.fontSize, entry.value.fontSize);
      expect(entry.key.height, entry.value.height);
      expect(entry.key.fontWeight, entry.value.fontWeight);
      expect(entry.key.fontFeatures, entry.value.fontFeatures);
    }
  });
  test('Flutter UI uses shared color and typography tokens', () {
    final literal = RegExp(
      r'\bColor\s*\(|\bColors\s*\.|\bFontWeight\.'
      r'|\bfontSize\s*:\s*\d'
      r'''|\bfontFamily\s*:\s*['"]''',
    );
    const paletteFiles = {
      'wayflo_dash_tokens.dart',
      'wayflo_design_tokens.dart',
    };
    final violations = <String>[];
    for (final file in Directory(
      'lib',
    ).listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart') ||
          paletteFiles.contains(file.uri.pathSegments.last)) {
        continue;
      }
      final lines = file.readAsLinesSync();
      for (final (index, line) in lines.indexed) {
        if (!line.trimLeft().startsWith('//') && literal.hasMatch(line)) {
          violations.add('${file.path}:${index + 1}');
        }
      }
    }
    expect(
      violations,
      isEmpty,
      reason: 'Use WayFloTokens or WayFloTypography.',
    );
  });
  testWidgets('Compact selection preserves 16px padding and mobile geometry', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SetupOptionTile(
            icon: Icons.person_outline,
            title: 'Nhóm người dùng',
            selected: false,
            compact: true,
            onTap: () {},
          ),
        ),
      ),
    );
    final card = t.widget<Container>(
      find
          .descendant(
            of: find.byType(SetupOptionTile),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(card.padding, const EdgeInsets.all(WfDashSpace.cardPadding));
    expect(
      (card.decoration! as BoxDecoration).borderRadius,
      BorderRadius.circular(16),
    );
    expect(
      t.getSize(find.byType(SetupOptionTile)).height,
      greaterThanOrEqualTo(WfDashSize.touchTarget),
    );
  });
  testWidgets('Status badges use dashboard semantic palette and dimensions', (
    t,
  ) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppStatusBadge('Đang trực', color: WfDashColors.success),
        ),
      ),
    );
    final surface = t.widget<Container>(
      find
          .descendant(
            of: find.byType(AppStatusBadge),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = surface.decoration! as BoxDecoration;
    expect(decoration.borderRadius, WfDashRadius.all);
    expect(decoration.color, WfDashColors.successBackground);
    expect(
      surface.padding,
      const EdgeInsets.symmetric(
        horizontal: WfDashStatus.paddingX,
        vertical: WfDashStatus.paddingY,
      ),
    );
    expect(
      t.widget<Text>(find.text('Đang trực')).style!.color,
      WfDashSemantic.successText,
    );
  });
  test('All action variants keep 8px corners and >=44px touch size', () {
    for (final style in [
      DashVisitorVisuals.actionStyle(),
      DashVisitorVisuals.actionStyle(secondary: true),
      DashVisitorVisuals.actionStyle(danger: true),
    ]) {
      for (final states in [
        <WidgetState>{},
        {WidgetState.disabled},
        {WidgetState.pressed},
      ]) {
        final shape = style.shape!.resolve(states)! as RoundedRectangleBorder;
        expect(shape.borderRadius, WfDashRadius.all);
        expect(
          style.minimumSize!.resolve(states)!.height,
          greaterThanOrEqualTo(44),
        );
        expect(
          style.textStyle!.resolve(states)!.fontSize,
          WfDashType.button.fontSize,
        );
      }
    }
  });
}
