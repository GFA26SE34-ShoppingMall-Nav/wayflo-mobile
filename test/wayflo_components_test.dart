import 'package:wayflo_mobile/core/widgets/wayflo_loading.dart';
import 'dart:ui' show SemanticsFlag;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/core/widgets/wayflo_components.dart';
import 'package:wayflo_mobile/features/visitor/presentation/wayflo_component_preview_page.dart';

void main() {
  for (final width in [320.0, 390.0]) {
    testWidgets('component preview is responsive at $width', (tester) async {
      tester.view.physicalSize = Size(width, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const WayFloComponentPreviewPage(),
        ),
      );
      await tester.pump();

      expect(find.text('Nền tảng WayFlo'), findsOneWidget);
      expect(find.byType(WayFloSectionHeader), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('large text keeps grouped rows and actions reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: const WayFloComponentPreviewPage(),
      ),
    );
    await tester.pump();
    await tester.dragUntilVisible(
      find.text('Khám phá tòa nhà'),
      find.byType(CustomScrollView),
      const Offset(0, -240),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Khám phá tòa nhà'), findsOneWidget);
  });

  testWidgets('map controls expose selected semantics and fixed geometry', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: WayFloMapControl(
            icon: Icons.near_me_rounded,
            label: 'Gần tôi',
            selected: true,
            onPressed: () {},
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(IconButton)), const Size(48, 48));
    final semantics = tester.getSemantics(find.byType(WayFloMapControl));
    expect(semantics.hasFlag(SemanticsFlag.isSelected), isTrue);
  });

  testWidgets('loading map control keeps its geometry and blocks repeat taps', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: WayFloMapControl(
            icon: Icons.my_location_rounded,
            label: 'Đang cập nhật vị trí',
            loading: true,
            onPressed: () => taps++,
          ),
        ),
      ),
    );

    expect(tester.getSize(find.byType(IconButton)), const Size(48, 48));
    expect(find.byType(WayFloActivityIndicator), findsOneWidget);
    await tester.tap(find.byType(IconButton));
    expect(taps, 0);
  });

  testWidgets('WayFloFilterChip exposes touch target and toggles selection', (
    tester,
  ) async {
    bool selected = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => WayFloFilterChip(
              label: 'Ẩm thực',
              selected: selected,
              onSelected: (val) => setState(() => selected = val),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Ẩm thực'), findsOneWidget);
    expect(
      tester.getSize(find.byType(WayFloFilterChip)).height,
      greaterThanOrEqualTo(44.0),
    );
    await tester.tap(find.text('Ẩm thực'));
    await tester.pumpAndSettle();
    expect(selected, isTrue);
  });

  testWidgets('WayFloTextField renders label, hint and responds to input', (
    tester,
  ) async {
    final controller = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: WayFloTextField(
            controller: controller,
            label: 'Email',
            hintText: 'Nhập email của bạn',
            prefixIcon: Icons.email_outlined,
          ),
        ),
      ),
    );

    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Nhập email của bạn'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'test@wayflo.com');
    expect(controller.text, 'test@wayflo.com');
  });

  testWidgets('WayFloSegmentedControl switches selected segment', (
    tester,
  ) async {
    String current = '2D';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => WayFloSegmentedControl<String>(
              segments: const {'2D': 'Bản đồ 2D', '3D': 'Mô hình 3D'},
              selected: current,
              onSelectionChanged: (val) => setState(() => current = val),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Bản đồ 2D'), findsOneWidget);
    expect(find.text('Mô hình 3D'), findsOneWidget);
    await tester.tap(find.text('Mô hình 3D'));
    await tester.pumpAndSettle();
    expect(current, '3D');
  });

  testWidgets('WayFloFilterDropdown shares the 44pt control geometry', (
    tester,
  ) async {
    String current = 'all';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: WayFloFilterDropdown<String>(
            value: current,
            items: const {
              'all': 'Tất cả tòa nhà',
              'mall': 'Trung tâm thương mại',
            },
            onChanged: (value) => current = value ?? current,
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(DropdownButtonFormField<String>)).height,
      greaterThanOrEqualTo(44),
    );
    expect(find.text('Tất cả tòa nhà'), findsOneWidget);
  });
}
