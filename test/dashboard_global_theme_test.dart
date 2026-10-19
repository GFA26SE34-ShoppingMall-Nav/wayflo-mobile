import 'package:flutter/material.dart';
import 'package:wayflo_mobile/app/theme/map_experience_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/app_ui.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/app/theme/sky_visuals.dart';
import 'package:wayflo_mobile/core/widgets/dash_visitor_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/core/widgets/sky_glass.dart' as legacy;
import 'package:wayflo_mobile/features/home/presentation/widgets/home_map_attribution.dart';
import 'package:wayflo_mobile/features/building/presentation/widgets/building_details_sheet.dart';
import 'reference_six_layout_test.dart' as fixtures;
import 'support/fake_favorites_source.dart';

void main() {
  for (final width in [320.0, 390.0]) {
    testWidgets(
      'Expanded building actions retain button typography without squeezed columns at $width',
      (t) async {
        t.view.physicalSize = Size(width, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.resetPhysicalSize);
        addTearDown(t.view.resetDevicePixelRatio);
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: BuildingDetailsSheet(
                building: fixtures.building,
                onClose: () {},
                initiallyExpanded: true,
                favorites: FakeFavoritesSource(),
                recommendationSource: fixtures.recommendations(),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        await t.scrollUntilVisible(
          find.text('Khám phá tòa nhà'),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        final primary = find
            .ancestor(
              of: find.text('Khám phá tòa nhà'),
              matching: find.byWidgetPredicate(
                (widget) => widget is FilledButton,
              ),
            )
            .first;
        expect(t.getSize(primary).width, greaterThanOrEqualTo(120));
        expect(t.getSize(primary).width, lessThanOrEqualTo(width - 32));
        expect(t.getSize(primary).height, greaterThanOrEqualTo(44));
        // Approved detail actions are Explore + Get here; favorite is an icon.
        for (final label in ['Đến đây']) {
          expect(
            t
                .getSize(
                  find
                      .ancestor(
                        of: find.text(label),
                        matching: find.byWidgetPredicate(
                          (widget) => widget is ButtonStyleButton,
                        ),
                      )
                      .first,
                )
                .height,
            greaterThanOrEqualTo(44),
          );
          expect(
            (t.widget<Text>(find.text(label)).style ??
                    DefaultTextStyle.of(t.element(find.text(label))).style)
                .fontSize,
            const MapText.button().fontSize,
          );
        }
        expect(t.takeException(), isNull);
      },
    );
  }
  test('Root and scoped themes have the same typography and geometry', () {
    final root = AppTheme.light;
    final scoped = DashVisitorTheme.themeData(root);
    for (final theme in [root, scoped]) {
      expect(theme.colorScheme.primary, WfDashColors.primary);
      expect(theme.colorScheme.secondary, WfDashColors.primary);
      expect(theme.colorScheme.outlineVariant, WfDashColors.cardBorder);
      expect(theme.scaffoldBackgroundColor, WfDashColors.background);
      expect(theme.textTheme.bodyMedium!.fontSize, WfDashType.body.fontSize);
      expect(theme.textTheme.bodyMedium!.height, WfDashType.body.height);
      expect(
        theme.textTheme.titleMedium!.fontWeight,
        WfDashType.cardTitle.fontWeight,
      );
      expect(theme.inputDecorationTheme.hintStyle!.fontSize, 16);
      expect(
        (theme.inputDecorationTheme.border! as OutlineInputBorder).borderRadius,
        WfDashRadius.all,
      );
      expect(
        (theme.dialogTheme.shape! as RoundedRectangleBorder).borderRadius,
        WfDashRadius.all,
      );
      expect(
        (theme.bottomSheetTheme.shape! as RoundedRectangleBorder).borderRadius,
        WfDashRadius.all,
      );
      expect(
        (theme.popupMenuTheme.shape! as RoundedRectangleBorder).borderRadius,
        WfDashRadius.all,
      );
      expect(theme.materialTapTargetSize, MaterialTapTargetSize.padded);
      expect(theme.visualDensity, VisualDensity.standard);
    }
    expect(AppUi.pageInset, 16);
    expect(AppUi.cardRadius, 8);
    expect(AppUi.sheetRadius, 8);
    expect(AppUi.buttonRadius, 8);
    expect(AppColors.textPrimary, WfDashColors.text);
    expect(AppColors.textSecondary, WfDashColors.textSecondary);
  });

  testWidgets('Dialog launched outside page scope inherits dashboard rules', (
    t,
  ) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (dialog) => AlertDialog(
                  title: const Text('Xác nhận'),
                  content: const TextField(
                    decoration: InputDecoration(labelText: 'Ghi chú'),
                  ),
                  actions: [
                    FilledButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: const Text('Đóng'),
                    ),
                  ],
                ),
              ),
              child: const Text('Mở dialog'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('Mở dialog'));
    await t.pumpAndSettle();
    final context = t.element(find.byType(AlertDialog));
    expect(DashVisitorScope.active(context), isFalse);
    expect(
      (Theme.of(context).dialogTheme.shape! as RoundedRectangleBorder)
          .borderRadius,
      WfDashRadius.all,
    );
    expect(Theme.of(context).dialogTheme.insetPadding!.horizontal, 32);
    final button = find.widgetWithText(FilledButton, 'Đóng');
    expect(t.getSize(button).height, greaterThanOrEqualTo(44));
    expect(t.getSize(button).width, greaterThanOrEqualTo(44));
    await t.tap(button);
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('Root popup menu has 8px shape and 48px rows', (t) async {
    var selected = 0;
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: PopupMenuButton<int>(
            tooltip: 'Bộ lọc',
            onSelected: (value) => selected = value,
            itemBuilder: (_) => [
              const PopupMenuItem(value: 1, child: Text('Tất cả tầng')),
            ],
          ),
        ),
      ),
    );
    await t.tap(find.byType(PopupMenuButton<int>));
    await t.pumpAndSettle();
    final item = find.byType(PopupMenuItem<int>);
    expect(t.getSize(item).height, greaterThanOrEqualTo(48));
    expect(
      (Theme.of(t.element(item)).popupMenuTheme.shape!
              as RoundedRectangleBorder)
          .borderRadius,
      WfDashRadius.all,
    );
    await t.tap(find.text('Tất cả tầng'));
    await t.pumpAndSettle();
    expect(selected, 1);
  });

  testWidgets(
    'Compatibility controls no longer reintroduce old pill geometry',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Column(
              children: [
                legacy.SkyButton('Tiếp tục', onPressed: () {}),
                AppPrimaryButton(text: 'Lưu thay đổi', onPressed: () {}),
                HomeMapAttribution(onOpen: () {}),
              ],
            ),
          ),
        ),
      );
      for (final finder in [
        find.widgetWithText(ElevatedButton, 'Tiếp tục'),
        find.widgetWithText(ElevatedButton, 'Lưu thay đổi'),
        find.widgetWithText(TextButton, '© Goong Maps'),
      ]) {
        final button = t.widget<ButtonStyleButton>(finder);
        final shape =
            button.style!.shape!.resolve({})! as RoundedRectangleBorder;
        expect(shape.borderRadius, WfDashRadius.all);
        expect(t.getSize(finder).height, greaterThanOrEqualTo(44));
      }
      expect(SkyVisuals.cardShadow, WfDashShadows.card);
      expect(SkyVisuals.surface(radius: 20).borderRadius, WfDashRadius.all);
      expect(t.takeException(), isNull);
    },
  );
}
