import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/core/widgets/app_bottom_navigation.dart';
import 'package:wayflo_mobile/features/building/data/models/building_model.dart';
import 'package:wayflo_mobile/features/profile/domain/models/user_account.dart';
import 'package:wayflo_mobile/features/profile/data/models/user_account_model.dart';
import 'package:wayflo_mobile/features/staff/data/staff_source.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_home_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_shift_pages.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_activation_page.dart';
import 'package:wayflo_mobile/features/staff/presentation/staff_operations_page.dart';

final today = DateTime(2026, 10, 10, 8);
const testBuilding = BuildingModel(
  id: 'b',
  name: 'Tòa nhà A',
  address: 'Địa chỉ A',
  latitude: 10,
  longitude: 106,
);
StaffShift shift(
  String id, {
  String status = 'SCHEDULED',
  String staff = 'me',
  int offset = 0,
}) => StaffShift(
  id: id,
  buildingId: 'b',
  staffId: staff,
  type: 'MORNING',
  start: today.add(Duration(hours: offset)),
  end: today.add(Duration(hours: offset + 8)),
  status: status,
  notes: 'Kiểm tra hành lang',
);

class FakeStaff extends StaffSource {
  UserAccount user = const UserAccount(
    id: 'me',
    email: 'staff@example.com',
    fullName: 'Nhân viên A',
    role: 'BUILDING_STAFF',
    buildingId: 'b',
  );
  List<StaffShift> data = [
    shift('a'),
    shift('next', staff: 'other', offset: 8),
  ];
  StaffHandover? incoming;
  StaffHandover? outgoing;
  bool fail = false;
  int starts = 0, completes = 0, creates = 0, responses = 0;
  String? lastReason;
  @override
  Future<UserAccount> account() async {
    if (fail) throw const StaffApiException('Lỗi kết nối');
    return user;
  }

  @override
  Future<BuildingModel> building(String id) async => buildingForTest;
  BuildingModel get buildingForTest => testBuilding;
  @override
  Future<List<StaffShift>> shifts(String buildingId, {String? staffId}) async =>
      data.where((s) => staffId == null || s.staffId == staffId).toList();
  @override
  Future<StaffHandover?> handover(
    String shiftId, {
    required bool incoming,
  }) async => incoming ? this.incoming : outgoing;
  void _status(String id, String status) {
    data = data.map((s) => s.id == id ? shift(id, status: status) : s).toList();
  }

  @override
  Future<void> start(String id) async {
    starts++;
    _status(id, 'IN_PROGRESS');
  }

  @override
  Future<void> complete(String id) async {
    completes++;
    _status(id, 'COMPLETED');
  }

  @override
  Future<void> createHandover(
    String id,
    String incomingId,
    String notes,
  ) async {
    creates++;
    if (fail) throw const StaffApiException('Lỗi kết nối');
    outgoing = StaffHandover(
      id: 'h',
      outgoingId: id,
      incomingId: incomingId,
      time: today,
      status: 'PENDING',
      notes: notes,
    );
  }

  @override
  Future<void> respond(
    String id, {
    required bool accept,
    String? reason,
  }) async {
    responses++;
    lastReason = reason;
    if (fail) throw const StaffApiException('Lỗi kết nối');
    incoming = StaffHandover(
      id: id,
      outgoingId: 'old',
      incomingId: 'a',
      time: today,
      status: accept ? 'ACCEPTED' : 'REJECTED',
      notes: 'Nội dung ca trước',
      reason: reason ?? '',
    );
  }
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.pumpAndSettle();
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('Profile keeps role and building through parsing and copy', () {
    final a = UserAccountModel.fromJson({
      'accountId': 'a',
      'email': 'a@b.com',
      'fullName': 'A',
      'role': 'BUILDING_STAFF',
      'buildingId': 'b',
    });
    expect(a.copyWith(fullName: 'B').role, 'BUILDING_STAFF');
    expect(a.copyWith(fullName: 'B').buildingId, 'b');
  });
  testWidgets('Staff has five tabs, own shifts only and a cached map', (
    tester,
  ) async {
    final source = FakeStaff();
    var maps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: StaffHomePage(
          source: source,
          clock: () => today,
          mapBuilder: (_) {
            maps++;
            return const Center(child: Text('Map staff'));
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<AppBottomNavigation>(find.byType(AppBottomNavigation))
          .items
          .length,
      5,
    );
    expect(find.text('Tòa nhà A'), findsOneWidget);
    await tester.tap(find.text('Ca trực').last);
    await tester.pumpAndSettle();
    expect(find.text('1 ca trực'), findsOneWidget);
    await tester.tap(find.text('Bản đồ').last);
    await tester.pumpAndSettle();
    expect(find.text('Map staff'), findsOneWidget);
    await tester.tap(find.text('Tôi').last);
    await tester.pumpAndSettle();
    expect(find.text('Thông tin cá nhân'), findsOneWidget);
    await tester.tap(find.text('Bản đồ').last);
    await tester.pumpAndSettle();
    expect(maps, 1);
  });
  testWidgets(
    'Assignment missing and retryable connection error are distinct',
    (tester) async {
      final source = FakeStaff()
        ..user = const UserAccount(
          id: 'me',
          email: 'a@b.com',
          fullName: 'A',
          role: 'BUILDING_STAFF',
        );
      await tester.pumpWidget(MaterialApp(home: StaffHomePage(source: source)));
      await tester.pumpAndSettle();
      expect(find.text('Chưa được gán tòa nhà'), findsOneWidget);
      source.fail = true;
      await tap(tester, find.text('Thử lại'));
      expect(find.text('Chưa mở được không gian Staff'), findsOneWidget);
      source.fail = false;
      await tap(tester, find.text('Thử lại'));
      expect(find.text('Chưa được gán tòa nhà'), findsOneWidget);
    },
  );
  testWidgets('A Visitor cannot enter Staff workspace', (tester) async {
    final source = FakeStaff()
      ..user = const UserAccount(
        id: 'me',
        email: 'a@b.com',
        fullName: 'A',
        role: 'VISITOR',
        buildingId: 'b',
      );
    await tester.pumpWidget(MaterialApp(home: StaffHomePage(source: source)));
    await tester.pumpAndSettle();
    expect(find.textContaining('không phải Building Staff'), findsOneWidget);
  });
  testWidgets('Start and complete require confirmation and refresh state', (
    tester,
  ) async {
    final source = FakeStaff();
    await tester.pumpWidget(
      MaterialApp(
        home: StaffShiftDetailPage(
          shift: source.data.first,
          buildingName: 'Tòa nhà A',
          source: source,
          accountId: 'me',
        ),
      ),
    );
    await tap(tester, find.text('Bắt đầu ca'));
    expect(source.starts, 0);
    await tap(tester, find.text('Xác nhận'));
    expect(source.starts, 1);
    expect(find.text('Đang trực'), findsOneWidget);
    await tap(tester, find.text('Kết thúc ca'));
    await tap(tester, find.text('Xác nhận'));
    expect(source.completes, 1);
    expect(find.text('Đã hoàn thành'), findsOneWidget);
  });
  testWidgets('Handover creation keeps notes on failure then succeeds', (
    tester,
  ) async {
    final source = FakeStaff();
    final s = shift('a', status: 'IN_PROGRESS');
    await tester.pumpWidget(
      MaterialApp(
        home: StaffCreateHandoverPage(
          shift: s,
          source: source,
          buildingName: 'Tòa nhà A',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.byType(DropdownButtonFormField<String>));
    await tap(tester, find.textContaining('16:00').last);
    await tester.enterText(find.byType(TextFormField), 'Cần kiểm tra cửa');
    source.fail = true;
    await tap(tester, find.text('Xác nhận gửi'));
    await tap(tester, find.text('Xác nhận'));
    expect(find.text('Cần kiểm tra cửa'), findsOneWidget);
    expect(find.textContaining('Nội dung vẫn được giữ'), findsOneWidget);
    source.fail = false;
    await tap(tester, find.text('Xác nhận gửi'));
    await tap(tester, find.text('Xác nhận'));
    expect(find.text('Đã gửi bàn giao'), findsOneWidget);
    expect(source.creates, 2);
  });
  testWidgets('Dispute requires reason and retains it if server fails', (
    tester,
  ) async {
    final source = FakeStaff()
      ..incoming = StaffHandover(
        id: 'h',
        outgoingId: 'old',
        incomingId: 'a',
        time: today,
        status: 'PENDING',
        notes: 'Nội dung ca trước',
      );
    await tester.pumpWidget(
      MaterialApp(
        home: StaffHandoverPage(
          shift: shift('a'),
          incoming: true,
          source: source,
          buildingName: 'Tòa nhà A',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tap(tester, find.text('Không đồng ý'));
    await tap(tester, find.text('Gửi phản hồi'));
    expect(find.text('Vui lòng nhập lý do.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'Thiếu ghi chú');
    source.fail = true;
    await tap(tester, find.text('Gửi phản hồi'));
    await tap(tester, find.text('Xác nhận'));
    expect(find.text('Thiếu ghi chú'), findsOneWidget);
    source.fail = false;
    await tap(tester, find.text('Gửi phản hồi'));
    await tap(tester, find.text('Xác nhận'));
    expect(source.lastReason, 'Thiếu ghi chú');
    expect(find.text('Không đồng ý'), findsOneWidget);
  });
  for (final size in [const Size(320, 640), const Size(740, 360)]) {
    testWidgets('Staff pages fit $size and enlarged text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Widget app(Widget child) => MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.3)),
          child: child!,
        ),
        home: child,
      );
      await tester.pumpWidget(
        app(
          StaffHomePage(
            source: FakeStaff(),
            clock: () => today,
            mapBuilder: (_) => const SizedBox(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in ['Ca trực', 'Bàn giao', 'Tôi']) {
        await tester.tap(find.text(label).last);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: label);
      }
      await tester.pumpWidget(app(const StaffActivationPage()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(
        app(StaffOperationsPage(building: testBuilding, onMap: () {})),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
