enum DemoBlockStatus { active, pendingBlock, pendingOpen, reopened }

class StaffBlockArea {
  const StaffBlockArea({
    required this.id,
    required this.floor,
    required this.zone,
    required this.fromPoi,
    required this.toPoi,
    required this.position,
    required this.alternative,
  });
  final String id, floor, zone, fromPoi, toPoi, position, alternative;
  String get segment => '$fromPoi → $toPoi';
}

class StaffBlockDemo {
  const StaffBlockDemo({
    required this.id,
    required this.area,
    required this.reason,
    required this.scope,
    required this.time,
    required this.reporter,
    required this.impact,
    required this.status,
    this.note = '',
  });
  final String id, reason, scope, time, reporter, impact, note;
  final StaffBlockArea area;
  final DemoBlockStatus status;
  bool get isBlocked =>
      status == DemoBlockStatus.active || status == DemoBlockStatus.pendingOpen;
  bool get pending =>
      status == DemoBlockStatus.pendingBlock ||
      status == DemoBlockStatus.pendingOpen;
  String get statusLabel => switch (status) {
    DemoBlockStatus.active => 'Đang chặn · Demo',
    DemoBlockStatus.pendingBlock => 'Chờ duyệt chặn · Demo',
    DemoBlockStatus.pendingOpen => 'Chờ duyệt mở lại · Demo',
    DemoBlockStatus.reopened => 'Đã mở lại · Demo',
  };
}

// Fictional landmarks, not POI IDs or route edges from the real building.
const staffDemoAreas = [
  StaffBlockArea(
    id: 'food',
    floor: 'Tầng 1',
    zone: 'Hành lang khu ẩm thực',
    fromPoi: 'Phở 24',
    toPoi: 'Highlands Coffee',
    position: 'Ngay trước cửa Phở 24, cách lối vào khoảng 3 m.',
    alternative:
        'Đi vòng qua sảnh trung tâm, theo hành lang phía Tây để tới Highlands Coffee.',
  ),
  StaffBlockArea(
    id: 'fashion',
    floor: 'Tầng 1',
    zone: 'Hành lang khu thời trang',
    fromPoi: 'Charles & Keith',
    toPoi: 'Uniqlo',
    position:
        'Bên phải mặt tiền Charles & Keith, đoạn giao với hành lang Uniqlo.',
    alternative:
        'Giữ bên trái hành lang; xe lăn và xe đẩy đi qua lối rộng cạnh quầy thông tin.',
  ),
  StaffBlockArea(
    id: 'stairs',
    floor: 'Tầng 2',
    zone: 'Sảnh thang cuốn phía Đông',
    fromPoi: 'Nhà sách Fahasa',
    toPoi: 'Thang cuốn E2',
    position: 'Đầu vào thang cuốn E2, đối diện Nhà sách Fahasa.',
    alternative:
        'Dùng thang máy trung tâm hoặc thang cuốn phía Tây; không đi vào vùng bảo trì.',
  ),
  StaffBlockArea(
    id: 'cinema',
    floor: 'Tầng 3',
    zone: 'Hành lang khu giải trí',
    fromPoi: 'CGV Cinemas',
    toPoi: 'Khu trò chơi',
    position: 'Trước quầy vé CGV, từ cột C3 đến cửa khu trò chơi.',
    alternative:
        'Đi qua hành lang bên phải khu trò chơi, tránh khu xếp hàng trước quầy vé.',
  ),
  StaffBlockArea(
    id: 'lift',
    floor: 'Tầng 2',
    zone: 'Sảnh thang máy trung tâm',
    fromPoi: 'Thang máy M1',
    toPoi: 'Quầy thông tin',
    position: 'Lối tiếp cận cửa thang máy M1, cạnh quầy thông tin.',
    alternative: 'Trong thời gian kiểm tra, sử dụng thang máy M2 bên cạnh.',
  ),
  StaffBlockArea(
    id: 'service',
    floor: 'Tầng 3',
    zone: 'Hành lang dịch vụ',
    fromPoi: 'WC khu B',
    toPoi: 'Khu nghỉ chân',
    position: 'Đoạn trước WC khu B, gần góc rẽ tới khu nghỉ chân.',
    alternative:
        'Đi theo hành lang khu A; dùng WC khu A trong thời gian vệ sinh.',
  ),
  StaffBlockArea(
    id: 'new',
    floor: 'Tầng 2',
    zone: 'Hành lang khu mua sắm',
    fromPoi: 'Miniso',
    toPoi: 'Guardian',
    position: 'Đoạn trước Miniso, gần góc rẽ sang Guardian.',
    alternative: 'Đi theo hành lang cạnh sảnh trung tâm để tới Guardian.',
  ),
];
List<StaffBlockDemo> createStaffBlockDemos() => [
  StaffBlockDemo(
    id: 'demo-1',
    area: staffDemoAreas[0],
    reason: 'Sàn ướt do rò rỉ nước',
    scope: 'Chặn toàn bộ đoạn · khoảng 8 m',
    time: 'Ví dụ 09:00 – 11:30',
    reporter: 'Tổ vệ sinh · Minh Anh',
    impact: 'Nguy cơ trượt ngã; không đi xuyên qua vùng rào chắn.',
    status: DemoBlockStatus.active,
    note: 'Đã đặt rào chắn ở hai đầu; đang xử lý nguồn nước.',
  ),
  StaffBlockDemo(
    id: 'demo-2',
    area: staffDemoAreas[1],
    reason: 'Xe giao hàng chiếm một phần lối đi',
    scope: 'Hạn chế một bên · khoảng 5 m',
    time: 'Ví dụ 10:00 – 10:45',
    reporter: 'An ninh · Hoàng Nam',
    impact: 'Lối đi hẹp hơn bình thường; xe đẩy cần đi vòng.',
    status: DemoBlockStatus.pendingBlock,
    note: 'Đề xuất phân luồng, đang chờ quản lý xác nhận.',
  ),
  StaffBlockDemo(
    id: 'demo-3',
    area: staffDemoAreas[2],
    reason: 'Bảo trì thang cuốn',
    scope: 'Chặn đầu vào thang cuốn E2',
    time: 'Ví dụ 08:00 – 14:00',
    reporter: 'Kỹ thuật · Quốc Bảo',
    impact: 'Không sử dụng thang cuốn E2 để chuyển tầng.',
    status: DemoBlockStatus.active,
    note: 'Kỹ thuật đang thay linh kiện; dự kiến kiểm tra lại lúc 14:00.',
  ),
  StaffBlockDemo(
    id: 'demo-4',
    area: staffDemoAreas[3],
    reason: 'Xếp hàng đông trong khu sự kiện',
    scope: 'Hạn chế một bên · khoảng 12 m',
    time: 'Ví dụ 17:00 – 20:00',
    reporter: 'Điều phối · Thu Trang',
    impact: 'Di chuyển chậm; giữ lối bên phải cho khách đi qua.',
    status: DemoBlockStatus.active,
    note: 'Có nhân viên điều phối tại cột C3.',
  ),
  StaffBlockDemo(
    id: 'demo-5',
    area: staffDemoAreas[4],
    reason: 'Đã kiểm tra xong cửa thang máy',
    scope: 'Chặn lối tiếp cận M1',
    time: 'Ví dụ 07:30 – 09:00',
    reporter: 'Kỹ thuật · Đức Minh',
    impact: 'Vẫn giữ rào chắn cho đến khi quản lý duyệt mở lại.',
    status: DemoBlockStatus.pendingOpen,
    note: 'Đã gửi đề xuất mở lại; chưa tháo rào chắn.',
  ),
  StaffBlockDemo(
    id: 'demo-6',
    area: staffDemoAreas[5],
    reason: 'Hoàn tất vệ sinh hành lang',
    scope: 'Đoạn hành lang · khoảng 6 m',
    time: 'Ví dụ 06:00 – 07:00',
    reporter: 'Tổ vệ sinh · Mai Linh',
    impact: 'Lối đi đã thông thoáng trong kịch bản minh họa.',
    status: DemoBlockStatus.reopened,
    note: 'Đã kiểm tra sàn khô và thu hồi biển cảnh báo.',
  ),
];
