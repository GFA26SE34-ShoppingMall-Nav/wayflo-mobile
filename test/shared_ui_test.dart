import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/app/theme/app_ui.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_widgets.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_discovery_pages.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_widgets.dart';
import 'staff_ui_test.dart' as fixtures;

void main() {
  test('Shared theme retains WayFlo primary and consistent control tokens', () {
    final theme = AppTheme.light;
    expect(theme.colorScheme.primary, AppColors.primary);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
    expect(theme.bottomSheetTheme.surfaceTintColor, Colors.transparent);
    expect(AppUi.cardRadius, WfDashRadius.base);
  });
  for (final size in [const Size(320, 640), const Size(390, 844)]) {
    testWidgets(
      'Both navigation labels and controls fit $size with large text',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var selected = -1;
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!,
            ),
            home: Scaffold(
              body: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const StaffCard(child: Text('Tòa nhà đang phụ trách')),
                  const SizedBox(height: 12),
                  VisitorPlaceTile(
                    title: 'Vincom Mega Mall Grand Park',
                    subtitle: 'Tầng 2 · Khu trung tâm',
                    onTap: () {},
                  ),
                  const TextField(
                    decoration: InputDecoration(labelText: 'Tìm địa điểm'),
                  ),
                  const SizedBox(height: 12),
                  AppPrimaryButton(
                    text: 'Xác nhận bàn giao cho ca tiếp nhận',
                    onPressed: () {},
                  ),
                ],
              ),
              bottomNavigationBar: AppBottomNavigation(
                selectedIndex: 0,
                onSelected: (i) => selected = i,
                items: const [
                  AppNavItem(Icons.dashboard_outlined, 'Tổng quan'),
                  AppNavItem(Icons.map_outlined, 'Bản đồ'),
                  AppNavItem(Icons.schedule, 'Ca trực'),
                  AppNavItem(Icons.assignment_outlined, 'Bàn giao'),
                  AppNavItem(Icons.person_outline, 'Tôi'),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Bàn giao'));
        expect(selected, 3);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets('Real Visitor offers and Staff overview fit theme at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: VisitorOffersPage(onExplore: () {})),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: StaffHomePage(
            source: fixtures.FakeStaff(),
            clock: () => fixtures.today,
            mapBuilder: (_) => const Center(child: Text('Bản đồ')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(AppBottomNavigation), findsOneWidget);
    });
  }
}
