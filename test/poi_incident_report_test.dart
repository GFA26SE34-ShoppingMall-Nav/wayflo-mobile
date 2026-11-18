import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:wayflo_mobile/app/di/app_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/core/widgets/app_primary_button.dart';
import 'package:wayflo_mobile/features/incidents/presentation/incident_report_page.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_location.dart';
import 'package:wayflo_mobile/features/visitor/presentation/visitor_poi_detail_page.dart';
import 'package:wayflo_mobile/features/visitor/data/visitor_poi_source.dart';
import 'package:wayflo_mobile/features/building/presentation/pages/building_3d_page.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'support/fake_map_source.dart';

Widget app({IncidentPhotoPicker? picker, IncidentReportSender? sender}) =>
    MaterialApp(
      home: IncidentReportPage(
        buildingId: sender != null ? 'b1' : null,
        initialLocation: sender != null
            ? const IncidentLocation(
                buildingId: 'b1',
                floorId: 'f1',
                floorName: 'Tầng 1',
                x: 12.5,
                y: -3,
              )
            : null,
        buildingName: 'Tòa nhà A',
        initialFloorName: 'Tầng 1',
        photoPicker: picker,
        demoSender: sender,
      ),
    );

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.pumpAndSettle();
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      120,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .last,
    );
  } else {
    await tester.ensureVisible(finder);
  }
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> pickPhoto(WidgetTester tester, String source) async {
  await tapVisible(tester, find.text('Thêm ảnh'));
  await tapVisible(tester, find.text(source));
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    final interceptor = InterceptorsWrapper(
      onRequest: (request, handler) =>
          handler.reject(DioException(requestOptions: request)),
    );
    final dio = AppDependencies.dioClient.dio;
    dio.interceptors.insert(0, interceptor);
    addTearDown(() => dio.interceptors.remove(interceptor));
  });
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
          home: IncidentReportPage(
            buildingName: 'Tòa nhà A',
            initialFloorName: 'Tầng 1',
            photoPicker: (_) async => [],
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AppPrimaryButton), findsOneWidget);
      await tapVisible(tester, find.text('Chọn loại sự cố'));
      await tapVisible(tester, find.text('Lối đi bị cản / khó tiếp cận'));
      await tapVisible(tester, find.text('Lối đi bị cản / khó tiếp cận'));
      final selected = tester.widget<Icon>(
        find.descendant(
          of: find.byType(MenuItemButton),
          matching: find.byIcon(Icons.check),
        ),
      );
      expect(selected.color, WfDashColors.primary);
      await tapVisible(
        tester,
        find.descendant(
          of: find.byType(MenuItemButton),
          matching: find.text('Lối đi bị cản / khó tiếp cận'),
        ),
      );
      await pickPhoto(tester, 'Thư viện');
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Report is disabled when building context is unavailable', (
    tester,
  ) async {
    await tester.pumpWidget(app());
    await tester.scrollUntilVisible(
      find.text('Chưa thể gửi báo cáo'),
      120,
      scrollable: find.byType(Scrollable).first,
    );
    final button = tester.widget<AppPrimaryButton>(
      find.widgetWithText(AppPrimaryButton, 'Chưa thể gửi báo cáo'),
    );
    expect(button.onPressed, isNull);
    expect(find.textContaining('Thiếu thông tin tòa nhà'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Send failure retains photos and description and retry succeeds', (
    tester,
  ) async {
    final bytes = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+aV1cAAAAASUVORK5CYII=',
    );
    var calls = 0;
    await tester.pumpWidget(
      app(
        picker: (_) async => [XFile.fromData(bytes, name: 'photo.png')],
        sender: (draft) async {
          expect(draft.location.floorId, 'f1');
          expect(draft.location.x, 12.5);
          expect(draft.location.y, -3);
          expect(draft.description, 'Cửa bị khóa');
          expect(draft.photos.length, 1);
          if (++calls == 1) throw StateError('offline');
        },
      ),
    );
    await tapVisible(tester, find.text('Chọn loại sự cố'));
    await tapVisible(tester, find.text('Thiết bị hỏng'));
    await tester.enterText(
      find.byKey(const ValueKey('incident-description')),
      'Cửa bị khóa',
    );
    await pickPhoto(tester, 'Thư viện');
    await tapVisible(tester, find.text('Gửi báo cáo'));
    expect(find.textContaining('Nội dung và ảnh vẫn được giữ'), findsOneWidget);
    expect(find.text('Cửa bị khóa'), findsOneWidget);
    expect(find.byTooltip('Xóa ảnh 1'), findsOneWidget);
    await tapVisible(tester, find.text('Thử gửi lại'));
    final dialog = find.byType(Dialog);
    expect(dialog, findsOneWidget);
    expect(
      find.descendant(of: dialog, matching: find.text('Đã gửi báo cáo')),
      findsOneWidget,
    );
    expect(find.text('Gửi báo cáo').hitTestable(), findsNothing);
    expect(calls, 2);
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
    await pickPhoto(tester, 'Thư viện');
    expect(find.byTooltip('Xóa ảnh 3'), findsOneWidget);
    final photos = find.byWidgetPredicate(
      (widget) => widget is Image && widget.image is! AssetImage,
    );
    expect(photos, findsNWidgets(3));
    await tester.ensureVisible(photos.first);
    await tester.pumpAndSettle();
    await tester.tapAt(
      tester.getBottomLeft(photos.first) + const Offset(20, -20),
    );
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.text('Đóng'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byTooltip('Xóa ảnh 1'));
    expect(find.byTooltip('Xóa ảnh 2'), findsOneWidget);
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
    await tester.enterText(
      find.byKey(const ValueKey('incident-description')),
      'Bản nháp',
    );
    await pickPhoto(tester, 'Thư viện');
    expect(find.byTooltip('Xóa ảnh 1'), findsNothing);
    fail = true;
    await pickPhoto(tester, 'Chụp ảnh');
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
                  builder: (_) => const IncidentReportPage(),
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
    await tester.enterText(
      find.byKey(const ValueKey('incident-description')),
      'Bản nháp',
    );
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
    await tester.tap(find.byTooltip('Tùy chọn địa điểm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Báo cáo sự cố'));
    await tester.pumpAndSettle();
    expect(find.byType(IncidentReportPage), findsOneWidget);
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
    await tester.tap(find.byTooltip('Tùy chọn địa điểm'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Báo cáo sự cố'));
    expect(find.byType(IncidentReportPage), findsOneWidget);
    expect(find.text('Tòa nhà A · Tầng 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
