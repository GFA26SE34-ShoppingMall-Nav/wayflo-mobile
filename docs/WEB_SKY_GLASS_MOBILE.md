# Mobile theo chuẩn FE Web develop

Nguồn đối chiếu: `wayflo-frontend`, `origin/develop` tại `53be4e9` (16/10/2026). Không checkout hoặc sửa repo FE.

## Chuẩn thiết kế

- `src/styles/wayflo-theme.css`: Geist, bảng màu xanh/ink, gradient hero, bề mặt và cấp độ bóng.
- `src/styles/primary-buttons.css`: nút viên thuốc, gradient xanh, vùng sáng, nút phụ xanh nhạt, nguy hiểm đỏ nhạt, trạng thái disabled riêng.
- `src/styles/dashboard-effects.css`: phản hồi nhấn ngắn, tôn trọng giảm chuyển động.
- `src/components/kiosk/KioskExplore.module.css`: tìm kiếm và điều khiển nổi trên bản đồ.
- `src/lib/map/category-colors.ts`, `BuildingView3D.tsx`: bảng màu danh mục pastel, phòng trống xám, hành lang kem, tường trắng ngà và đế tầng xám xanh.

## Bản Mobile

`lib/app/theme/sky_visuals.dart` là nguồn dùng chung cho nền sáng có contours, gradient và bóng của component. AppTheme/DiscoveryTheme/SkyGlass dùng cùng kiểu nút. Geist 400/500/600/700 được nhúng offline; kèm SIL OFL tại `assets/fonts/OFL.txt`.

Áp dụng cho xác thực/thiết lập, Visitor, Staff, tài khoản/cài đặt, POI, sự kiện và panel điều hướng. Giữ ô nhập và thẻ theo kích thước chạm của Mobile; không bê bảng/sidebar của desktop sang điện thoại. Nền vẽ bằng gradient/CustomPainter, không cần ảnh nền tải mạng. Không blur toàn danh sách và không thêm animation chạy vô hạn.

Giữ nguyên callback, validation, trạng thái loading/disabled và các API mutation. Những chức năng chưa có API vẫn hiển thị chưa hỗ trợ, không thêm mock để trang trí.

## 3D và dữ liệu màu thật

- Nâng palette trong source `tools/owner-map3d/BuildingView3D.tsx`, build lại `assets/owner_map3d/scene.js`.
- Lấy danh mục từ API categories, sắp ID theo Web rồi ánh xạ POI/category qua API POI có phân trang. Chỉ truyền mã màu cho POI thật vào WebView, không truyền token hay API URL.
- Dùng cùng palette cho MapLibre fallback. Nếu metadata màu lỗi hoặc quá hạn 4 giây, bản đồ vẫn mở với màu phòng mặc định. Không tạo danh mục từ tên cửa hàng.
- Giữ camera fit/spread, 1 ngón xoay, 2 ngón zoom/pan, tuyến nhiều tầng, chuyển 2D/3D và dữ liệu tọa độ BE.
- Chưa có logo/gallery trong contract map POI nên không dựng logo giả trên 3D. Không biến bản đồ hình học BE thành ảnh nội thất photorealistic.

## Luồng test APK

1. Mở lại app: kiểm tra nền, chữ tiếng Việt, nút chính/phụ/disabled. Mọi nút phải giữ callback cũ, không có vùng trang trí chặn bấm.
2. Visitor: chọn tòa → xem chi tiết, ảnh → danh sách POI, tìm kiếm/lọc → chi tiết, lưu/bỏ lưu.
3. Sự kiện: đổi tòa/bộ lọc, mở chi tiết, xem địa điểm, đóng sheet.
4. Bản đồ: tất cả tầng → chọn tầng/POI → tạo đường khác tầng → 2D/3D → bắt đầu/trước/tiếp/dừng/đến nơi. Thử xoay 1 ngón, zoom/pan 2 ngón và reset.
5. Staff: tổng quan, lịch ca, chi tiết ca, bàn giao nhận/gửi và công cụ chặn. Bắt đầu/kết thúc ca và phản hồi bàn giao là ghi dữ liệu BE thật.
6. Tài khoản: sửa hồ sơ/sở thích, cài đặt, đăng xuất. Đăng nhập/đăng ký phải còn validation và lỗi inline; mắt mật khẩu hoạt động độc lập.
7. Test chữ lớn 2x, màn nhỏ, bàn phím và cài đặt giảm chuyển động. Kiểm tra trạng thái mạng lỗi, rỗng và thử lại, không chỉ màn có dữ liệu.

APK dùng `env/android-usb.json`; giữ USB và `adb reverse tcp:8080 tcp:8080` cho BE/ảnh local. Cần Internet cho Google và bản đồ ngoài trời.

Ảnh trong `build/web-sky-preview` là widget test với fixture có kiểm soát và font thật, không phải dữ liệu runtime. Kiểm thử Flutter, test Node camera/gesture và cài đè APK không thay thế việc người dùng duyệt thẩm mỹ trên thiết bị.
