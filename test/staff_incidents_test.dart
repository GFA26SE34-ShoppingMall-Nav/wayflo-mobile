import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/app/theme/app_theme.dart';
import 'package:wayflo_mobile/features/incidents/data/incident_source.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_incident_pages.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'staff_ui_test.dart' as fixtures;
import 'package:wayflo_mobile/app/theme/wayflo_dash_tokens.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_widgets.dart';

class FakeStaffIncidents implements IncidentSource {
  Map<String, dynamic> report = {
    'incidentReportId': 'r1',
    'status': 'SUBMITTED',
    'category': 'SAFETY',
    'description': 'Sàn bị đổ nước',
    'location': {'poiName': 'Starbucks', 'floorName': 'Tầng 2'},
    'reporter': {'fullName': 'Khách A'},
    'createdAt': '2026-10-21T09:00:00Z',
  };
  final calls = <(String?, bool, int)>[];
  final categories = <String?>[];
  int accepts = 0, resolves = 0;
  @override
  Future<List<Map<String, dynamic>>> staffReports(
    String b, {
    String? status,
    String? category,
    bool mine = false,
    int page = 0,
    int size = 20,
  }) async {
    calls.add((status, mine, page));
    categories.add(category);
    return [Map.of(report)];
  }

  @override
  Future<Map<String, dynamic>> staffDetail(String b, String id) async =>
      Map.of(report);
  @override
  Future<Map<String, dynamic>> accept(String b, String id) async {
    accepts++;
    report = {
      ...report,
      'status': 'IN_PROGRESS',
      'assignee': {'accountId': 'me', 'fullName': 'Staff A'},
    };
    return Map.of(report);
  }

  @override
  Future<Map<String, dynamic>> resolve(
    String b,
    String id, {
    required String note,
  }) async {
    resolves++;
    report = {...report, 'status': 'RESOLVED', 'resolutionNote': note};
    return Map.of(report);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'incident status colors distinguish rejection, resolution and cancellation',
    () {
      expect(incidentStatusColor('REJECTED'), WfDashColors.danger);
      expect(incidentStatusColor('RESOLVED'), WfDashColors.success);
      expect(incidentStatusColor('CANCELLED'), WfDashColors.textSecondary);
      expect(incidentStatusColor('SUBMITTED'), WfDashColors.primary);
    },
  );
  testWidgets(
    'rejected incident is red in list and detail without staff mutation buttons',
    (t) async {
      final source = FakeStaffIncidents()..report['status'] = 'REJECTED';
      source.report['resolutionNote'] = 'Không xác nhận được sự cố.';
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: StaffIncidentsPage(
            buildingId: 'b',
            accountId: 'me',
            buildingName: 'Mall',
            source: source,
            onMap: () {},
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(
        t
            .widget<StaffBadge>(find.widgetWithText(StaffBadge, 'Đã từ chối'))
            .color,
        WfDashColors.danger,
      );
      await t.ensureVisible(find.text('Xem chi tiết'));
      await t.pumpAndSettle();
      await t.tap(find.text('Xem chi tiết'));
      await t.pumpAndSettle();
      expect(
        t
            .widget<StaffBadge>(find.widgetWithText(StaffBadge, 'Đã từ chối'))
            .color,
        WfDashColors.danger,
      );
      expect(find.text('Nhận xử lý'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Hoàn tất xử lý'), findsNothing);
    },
  );

  setUpAll(() async {
    if (!const bool.fromEnvironment('STAFF_PREVIEW')) return;
    await (FontLoader(
      'Geist',
    )..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  if (const bool.fromEnvironment('STAFF_PREVIEW')) {
    testWidgets('render incident screen preview', (t) async {
      t.view.physicalSize = const Size(400, 860);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      const key = ValueKey('incident-preview');
      final source = FakeStaffIncidents();
      await t.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: StaffIncidentsPage(
                buildingId: 'b',
                accountId: 'me',
                buildingName: 'Wayflo Demo Mall',
                source: source,
                onMap: () {},
              ),
              bottomNavigationBar: AppBottomNavigation(
                selectedIndex: 1,
                onSelected: (_) {},
                items: const [
                  AppNavItem(Icons.home_outlined, 'Tổng quan'),
                  AppNavItem(Icons.report_rounded, 'Sự cố'),
                  AppNavItem(Icons.calendar_month_outlined, 'Ca trực'),
                  AppNavItem(Icons.assignment_outlined, 'Bàn giao'),
                  AppNavItem(Icons.person_outline, 'Tôi'),
                ],
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.runAsync(() async {
        final boundary = t.renderObject<RenderRepaintBoundary>(find.byKey(key));
        final image = await boundary.toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        await File(
          'build/staff-incidents-preview.png',
        ).writeAsBytes(data!.buffer.asUint8List());
        image.dispose();
      });
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
    'incident filter label is external and category menu keeps API filtering',
    (t) async {
      final source = FakeStaffIncidents();
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: StaffIncidentsPage(
            buildingId: 'b',
            accountId: 'me',
            buildingName: 'Mall',
            source: source,
            onMap: () {},
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(DropdownButtonFormField<String>), findsNothing);
      expect(find.text('Loại sự cố'), findsOneWidget);
      await t.tap(find.text('Tất cả loại sự cố'));
      await t.pumpAndSettle();
      await t.tap(
        find.byWidgetPredicate(
          (w) => w is CheckedPopupMenuItem<String> && w.value == 'SAFETY',
        ),
      );
      await t.pumpAndSettle();
      expect(source.categories.last, 'SAFETY');
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'five staff tabs load incidents only on demand and retain the list',
    (t) async {
      final source = FakeStaffIncidents();
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: StaffHomePage(
            source: fixtures.FakeStaff(),
            incidents: source,
            clock: () => fixtures.today,
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(source.calls, isEmpty);
      final nav = find.byType(AppBottomNavigation);
      expect(t.widget<AppBottomNavigation>(nav).items.map((i) => i.label), [
        'Tổng quan',
        'Sự cố',
        'Ca trực',
        'Bàn giao',
        'Tôi',
      ]);
      await t.tap(find.descendant(of: nav, matching: find.text('Sự cố')));
      await t.pumpAndSettle();
      expect(source.calls, hasLength(1));
      await t.tap(find.descendant(of: nav, matching: find.text('Tôi')));
      await t.pumpAndSettle();
      await t.tap(find.descendant(of: nav, matching: find.text('Sự cố')));
      await t.pumpAndSettle();
      expect(source.calls, hasLength(1));
      expect(find.text('Sàn bị đổ nước'), findsOneWidget);
    },
  );

  testWidgets(
    'incident list and detail fit compact phones with enlarged text',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final source = FakeStaffIncidents();
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: StaffIncidentsPage(
            buildingId: 'b',
            accountId: 'me',
            buildingName: 'Mall',
            source: source,
            onMap: () {},
          ),
        ),
      );
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Xem chi tiết'), 150);
      await t.pumpAndSettle();
      await t.tap(find.text('Xem chi tiết'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Nhận xử lý'), 150);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'staff list filters are server-backed, detail and accept update visible state',
    (t) async {
      final source = FakeStaffIncidents();
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: StaffIncidentsPage(
            buildingId: 'b',
            accountId: 'me',
            buildingName: 'Mall',
            source: source,
            onMap: () {},
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(source.calls.last, ('SUBMITTED', false, 0));
      await t.tap(find.text('Việc của tôi'));
      await t.pumpAndSettle();
      expect(source.calls.last, ('IN_PROGRESS', true, 0));
      await t.tap(find.text('Tất cả').first);
      await t.pumpAndSettle();
      expect(source.calls.last, (null, false, 0));
      await t.tap(find.text('Xem chi tiết'));
      await t.pumpAndSettle();
      expect(find.text('Người gửi: Khách A'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Nhận xử lý'), 150);
      await t.tap(find.text('Nhận xử lý'));
      await t.pumpAndSettle();
      await t.tap(find.text('Xác nhận'));
      await t.pumpAndSettle();
      expect(source.accepts, 1);
      expect(find.text('Hoàn tất xử lý'), findsOneWidget);
      expect(find.text('Từ chối'), findsNothing);
    },
  );
  testWidgets('another assignee report is read-only', (t) async {
    final source = FakeStaffIncidents()..report['status'] = 'IN_PROGRESS';
    source.report['assignee'] = {'accountId': 'other', 'fullName': 'Staff B'};
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StaffIncidentDetailPage(
          buildingId: 'b',
          accountId: 'me',
          reportId: 'r1',
          source: source,
          onMap: () {},
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Hoàn tất xử lý'), findsNothing);
    expect(find.text('Nhận xử lý'), findsNothing);
  });
  testWidgets('resolve validates required note before sending', (t) async {
    final source = FakeStaffIncidents();
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: StaffResolveIncidentPage(
          source: source,
          buildingId: 'b',
          reportId: 'r1',
        ),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Xác nhận hoàn tất'));
    await t.pumpAndSettle();
    expect(source.resolves, 0);
    expect(find.text('Vui lòng nhập kết quả xử lý.'), findsOneWidget);
    await t.enterText(find.byType(TextFormField), 'Đã lau khô sàn.');
    await t.ensureVisible(find.text('Xác nhận hoàn tất'));
    await t.tap(find.text('Xác nhận hoàn tất'));
    await t.pumpAndSettle();
    expect(find.text('Hoàn tất sự cố?'), findsOneWidget);
    await t.tap(find.text('Hủy'));
    await t.pumpAndSettle();
    expect(source.resolves, 0);
    expect(find.text('Đã lau khô sàn.'), findsOneWidget);
  });
}
