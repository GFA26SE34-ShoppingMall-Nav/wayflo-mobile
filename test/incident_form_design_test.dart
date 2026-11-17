import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/incidents/presentation/incident_report_page.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';

void main() {
  setUpAll(() async {
    final font = FontLoader('Geist');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(rootBundle.load('assets/fonts/Geist-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final large in [false, true]) {
    testWidgets('flat report form fits and photo chooser works large=$large', (
      t,
    ) async {
      t.view.physicalSize = large ? const Size(320, 640) : const Size(393, 850);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(large ? 2 : 1)),
            child: child!,
          ),
          home: RepaintBoundary(
            key: const ValueKey('incident-form-preview'),
            child: IncidentReportPage(
              buildingName: 'Wayflo Demo Mall',
              initialFloorName: 'Second Floor',
              photoPicker: (_) async => [],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.text('Wayflo Demo Mall · Tầng 2'), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.text('Thư viện'), findsNothing);
      expect(find.text('Chụp ảnh'), findsNothing);
      expect(
        t.widget<AppPrimaryButton>(find.byType(AppPrimaryButton)).onPressed,
        isNull,
      );
      expect(t.takeException(), isNull);
      await t.ensureVisible(find.text('Chọn loại sự cố'));
      await t.pumpAndSettle();
      expect(find.text('Bản đồ sai'), findsNothing);
      await t.tap(find.text('Chọn loại sự cố'));
      await t.pumpAndSettle();
      await t.tap(find.text('Bản đồ sai'));
      await t.pumpAndSettle();
      expect(find.text('Bản đồ sai'), findsOneWidget);
      expect(find.text('Sự cố khác'), findsNothing);
      if (!large && const bool.fromEnvironment('INCIDENT_FORM_PREVIEW')) {
        await t.runAsync(() async {
          final frame = await t
              .renderObject<RenderRepaintBoundary>(
                find.byKey(const ValueKey('incident-form-preview')),
              )
              .toImage(pixelRatio: 2);
          final bytes = await frame.toByteData(format: ui.ImageByteFormat.png);
          await File(
            'build/incident-form-preview.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
          frame.dispose();
        });
      }
      await t.ensureVisible(find.text('Thêm ảnh hiện trường'));
      await t.pumpAndSettle();
      await t.tap(find.text('Thêm ảnh hiện trường'));
      await t.pumpAndSettle();
      expect(find.text('Chụp ảnh'), findsOneWidget);
      expect(find.text('Thư viện'), findsOneWidget);
      await t.tap(find.text('Thư viện'));
      await t.pumpAndSettle();
      expect(find.text('Ảnh đính kèm (0/3)'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('required incident type and description still validate', (
    t,
  ) async {
    var calls = 0;
    await t.pumpWidget(
      MaterialApp(
        home: IncidentReportPage(
          demoSender: (_) async {
            calls++;
          },
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Gửi báo cáo'));
    await t.pumpAndSettle();
    expect(calls, 0);
    expect(find.text('Vui lòng chọn loại sự cố.'), findsOneWidget);
    expect(find.text('Vui lòng mô tả sự cố bạn gặp.'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
