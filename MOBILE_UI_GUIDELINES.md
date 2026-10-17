# WayFlo mobile — Visitor & Building Staff

## Quy chuẩn chung

- Rule bổ sung 17/10/2026: màn có nhiều chữ, hướng dẫn, quy tắc hoặc nhiều trường nhập phải dùng nền đơn sắc sáng hay nền trừu tượng rất nhẹ, không có cảnh/kiến trúc/vật thể sau vùng thông tin. Không xử lý bằng cách chỉ giảm opacity hoặc làm mờ ảnh cảnh. Ưu tiên tương phản rõ cho nội dung quan trọng; card chứa hướng dẫn dùng nền đặc. Áp dụng trước cho đăng ký, OTP đăng ký/khôi phục, quên mật khẩu và đặt lại mật khẩu qua `DashEntryPage(plainBackground: true)`.

- Màu lấy từ `lib/app/theme/app_colors.dart`; không tạo thêm một sắc xanh riêng cho mỗi màn.
- Token kích thước trong `app_ui.dart` và `wayflo_dash_tokens.dart`: lề trang 16, bo góc chung 8, vùng chạm tối thiểu 44.
- Typography và trạng thái input, chip, dialog, snackbar, button, loading do `AppTheme.light` quản lý.
- Visitor và Staff dùng cùng `AppBottomNavigation`: nền trắng đặc, viền trên trung tính, icon nét viền 23, nhãn Geist 12/18; mục chọn dùng icon/chữ xanh primary và nền xanh nhạt bo 8 (không gradient xanh đậm). Chiều cao theo `dashVisitorNavigationHeight` (tối thiểu 64) cộng safe area, tăng theo cỡ chữ; giữ nguyên số tab và luồng điều hướng của từng role.
- `VisitorPlaceTile` và `StaffCard` dùng thẻ nền trắng, viền trung tính và cùng hệ bo góc; nút chính dùng `AppPrimaryButton`.
- Bản đồ/3D vẫn giữ các vị trí điều khiển và gesture hiện tại; chỉ thống nhất màu, panel và phân cấp thông tin.
- Màu trạng thái: xanh lá thành công, cam cảnh báo, đỏ sự cố; không dùng đỏ cho hành động thông thường.
- Dữ liệu mock vẫn ghi rõ demo, không đổi thành thông báo gửi API thành công.

## Những khu vực đã đối chiếu

Visitor: navigation, tìm kiếm, ưu đãi/sự kiện/đã lưu dùng shared components, hồ sơ/sửa hồ sơ/sở thích/tóm tắt cá nhân hóa, thẻ tòa nhà, 3D/điều hướng, báo cáo sự cố.

Staff: navigation, tổng quan/ca trực/bàn giao/tài khoản qua shared header/cards, form ca/bàn giao/kích hoạt, vận hành/chặn lối đi qua shared cards/buttons, bản đồ 3D chung.

## Kiểm tra khi thêm màn mới

1. Dùng màu và widget chung trước khi viết component riêng.
2. Không đặt chiều cao cố định cho đoạn văn, form hoặc nút nhiều dòng.
3. Kiểm tra màn nhỏ 320 px, chữ lớn, safe area, bàn phím và scroll.
4. Kiểm tra loading, lỗi/thử lại, rỗng và disabled, không chỉ trạng thái có dữ liệu.
5. Chạy `flutter analyze` và `flutter test`. Visual QA trên thiết bị thật vẫn cần thiết trước demo.

APK local demo vẫn phụ thuộc địa chỉ BE được cấu hình khi build; thay đổi UI không đổi API hay quyền truy cập.
