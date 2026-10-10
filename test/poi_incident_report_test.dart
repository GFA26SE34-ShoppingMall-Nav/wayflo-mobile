import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/app/theme/app_colors.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/visitor/presentation/poi_incident_report_page.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'support/fake_map_source.dart';

Widget app({IncidentPhotoPicker? picker}) => MaterialApp(
  home: PoiIncidentReportPage(
    poiId: 'p1',
    poiName: 'Cửa hàng kiểm thử',
    buildingName: 'Tòa nhà A',
    floorName: 'Tầng 1',
    photoPicker: picker,
  ),
);

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      120,
      scrollable: find.byType(Scrollable).last,
    );
  } else {
    await tester.ensureVisible(finder);
  }
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('Report uses shared button and fits $size with large text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.3)),
            child: child!,
          ),
          home: PoiIncidentReportPage(
            poiId: 'p',
            poiName: 'Cửa hàng',
            buildingName: 'Tòa nhà A',
            floorName: 'Tầng 1',
            photoPicker: (_) async => [],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppPrimaryButton), findsOneWidget);
      await tapVisible(tester, find.text('Lối đi bị cản'));
      final chip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'Lối đi bị cản'),
      );
      expect(chip.selected, isTrue);
      expect(chip.selectedColor, AppColors.primary);
      await tapVisible(tester, find.text('Thư viện'));
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Report validates and never claims it was sent, draft retained', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tapVisible(tester, find.text('Gửi báo cáo mẫu'));
    expect(find.text('Vui lòng chọn loại sự cố.'), findsOneWidget);
    expect(find.text('Vui lòng mô tả sự cố bạn gặp.'), findsOneWidget);
    await tapVisible(tester, find.text('Lối đi bị cản'));
    await tester.enterText(
      find.byType(TextFormField),
      'Có vật cản tại cửa vào.',
    );
    await tapVisible(tester, find.text('Gửi báo cáo mẫu'));
    expect(find.text('Báo cáo mẫu'), findsOneWidget);
    expect(find.textContaining('chưa được gửi đến tòa nhà'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục chỉnh sửa'));
    await tester.pumpAndSettle();
    expect(find.text('Có vật cản tại cửa vào.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Photos limited to three, preview and removal work', (
    tester,
  ) async {
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aV1cAAAAASUVORK5CYII=',
    );
    await tester.pumpWidget(
      app(
        picker: (_) async =>
            List.generate(4, (i) => XFile.fromData(bytes, name: 'photo$i.png')),
      ),
    );
    await tapVisible(tester, find.text('Thư viện'));
    expect(find.text('Hình ảnh (3/3)'), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(3));
    await tapVisible(tester, find.byType(Image).first);
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.text('Đóng'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Xóa ảnh 1'));
    expect(find.text('Hình ảnh (2/3)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Picker cancellation and failure preserve the form', (
    tester,
  ) async {
    var fail = false;
    await tester.pumpWidget(
      app(
        picker: (_) async {
          if (fail) throw StateError('permission');
          return [];
        },
      ),
    );
    await tester.enterText(find.byType(TextFormField), 'Bản nháp');
    await tapVisible(tester, find.text('Thư viện'));
    expect(find.text('Hình ảnh (0/3)'), findsOneWidget);
    fail = true;
    await tapVisible(tester, find.text('Chụp ảnh'));
    expect(find.textContaining('Kiểm tra quyền truy cập'), findsOneWidget);
    expect(find.text('Bản nháp'), findsOneWidget);
  });

  testWidgets('Leaving a dirty report requires confirmation', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      const PoiIncidentReportPage(poiId: 'p', poiName: 'POI'),
                ),
              ),
              child: const Text('Mở'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Bản nháp');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Bỏ bản nháp?'), findsOneWidget);
    await tester.tap(find.text('Tiếp tục sửa'));
    await tester.pumpAndSettle();
    expect(find.text('Bản nháp'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bỏ bản nháp'));
    await tester.pumpAndSettle();
    expect(find.text('Mở'), findsOneWidget);
  });

  testWidgets('Search POI details open the correct report context', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: VisitorPoiDetailPage(
          poi: VisitorPoi(
            id: 'p',
            name: 'POI tìm kiếm',
            buildingName: 'Tòa nhà A',
            floorName: 'Tầng 2',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Báo cáo sự cố'));
    expect(find.byType(PoiIncidentReportPage), findsOneWidget);
    expect(find.text('Tòa nhà A · Tầng 2'), findsOneWidget);
  });

  testWidgets('Indoor POI details open a report without starting a route', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Building3DPage(
          building: const BuildingModel(
            id: 'b',
            name: 'Tòa nhà A',
            address: '',
            latitude: 10,
            longitude: 106,
          ),
          dataSource: FakeMapSource(),
          initialPoiId: 'Highlands Coffee',
          mapBuilder: (_, controller, onTap) => const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.text('Highlands Coffee'), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Báo cáo sự cố'));
    expect(find.byType(PoiIncidentReportPage), findsOneWidget);
    expect(find.text('Tòa nhà A · Tầng 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
