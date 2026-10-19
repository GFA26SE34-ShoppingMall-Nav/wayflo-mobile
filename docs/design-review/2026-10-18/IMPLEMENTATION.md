# WayFlo mobile — triển khai từ mockup, 18/10/2026

Repo hoạt động: `C:/Users/huybe/Desktop/BE&AI/wayflo-mobile`, nhánh `feat/sky-glass-mobile`.
Ổ `Y:/wayflo-mobile` chỉ là alias của cùng repo để các lệnh Windows không lỗi do ký tự `&`, không phải một checkout khác.

## Mẫu đã giữ

- [Home](approved-home.png)
- [POI trên 3D](approved-poi-3d.png)
- [Tổng quan lộ trình](approved-route.png)
- [Hướng dẫn từng bước](approved-guidance.png)

Login/Đăng ký theo hướng nền gốc xanh kính đã được người dùng đồng ý. Ảnh gen là tham chiếu, không phải dữ liệu API hoặc cam kết hiệu năng renderer.

## Đã áp dụng vào source

- Xác thực: Login, Register, OTP đăng ký, Forgot Password, OTP khôi phục, Reset Password. Nền gốc rõ hơn, gutter 24, nút/input bo 14, chữ rõ hơn, gửi lại mã không còn khối card lớn. Giữ validation, Google, OTP và API cũ.
- Splash và ba slide onboarding: giữ artwork và điều hướng; đồng bộ typography/nút.
- Sáu bước thiết lập: dùng chung nền ice-minimal; card/selection bo 16; sở thích dạng lưới khi đủ rộng và trở về danh sách ở chữ lớn; quyền vị trí/hoàn tất tiếp tục căn giữa. Danh mục/ID vẫn lấy từ BE, không hardcode theo ảnh.
- Home: search/chip/định vị, nav; preview tòa nhà có ảnh, địa chỉ thật, CTA Khám phá tòa nhà; vẫn giữ chỉ đường, lưu/bỏ lưu và trạng thái đang tính tuyến.
- 3D/2D: giữ mô hình/độ cao/route contract, điều khiển tầng, vùng hiển thị tránh bị sheet POI che. Nhãn thương hiệu dùng các asset đã có trong repo qua exact alias; nhãn không khớp vẫn giữ tên, không nhận nhầm logo. Không tự bịa logo Starbucks nếu chưa có asset.
- Sheet POI: nhận dạng thương hiệu, vị trí/danh mục/giờ mở cửa có dữ liệu, CTA chỉ đường, bookmark nối API favorites hiện tại và có retry. Kéo sheet/đóng vẫn hoạt động.
- Lộ trình: header điểm đi/đến và lựa chọn cách đi, panel chi tiết có timeline và scroll, hướng dẫn từng bước/thao tác kết thúc. Tuyến trên renderer chuyển sang cobalt. Không giả lập định vị trong nhà.
- Tìm tòa nhà, danh sách POI, tìm POI: opt-in theme mới, giữ API/filter/lịch sử/điều hướng.

## Chưa tuyên bố hoàn thành

- Chưa redesign toàn bộ Staff/hồ sơ/ưu đãi/sự kiện vì vòng gen đã dừng trước những nhóm đó khi người dùng chuyển sang code. Component dùng chung có thể có kiểu nút mới, nhưng không có luồng BE mới.
- Chưa xác nhận pixel-perfect với mockup, chưa đo FPS hoặc kiểm tra renderer WebView/logo trực tiếp trên Redmi.
- Đã build/cài APK release mới trên Redmi ngày 2026-10-18; chưa commit/push, không sửa BE.
- Không hardcode nội dung minh họa (tọa độ, thương hiệu, giờ mở cửa, số mét/phút) từ ảnh vào dữ liệu chạy thật.

## Xác minh

- APK `C:/Users/huybe/Documents/ChatGPT/Mobile/releases/WayFlo-mockup-release-20261018.apk`: build release thành công, cài đè bằng `adb install -r` thành công trên Redmi `16729b3d`; mở MainActivity trả Status ok và activity ở foreground. Package không có cờ DEBUGGABLE; lastUpdateTime 2026-10-18 20:59:34. Chưa kiểm thử trọn luồng API hoặc đo FPS trên thiết bị.
- Bản test cho phép HTTP riêng `192.168.1.191` để gọi BE local cùng Wi-Fi. Manifest release trong source đã khôi phục mặc định HTTPS sau build. APK trước khi cài được giữ tại `C:/Users/huybe/Documents/ChatGPT/Mobile/releases/WayFlo-before-mockup-20261018.apk`.

- `flutter analyze --no-pub lib`: không có vấn đề.
- Full suite sau cập nhật: 621 passed, 2 skipped, 3 failed; ba lỗi đã có từ vòng kiểm tra trước: `poi_gallery_test.dart` (chuỗi rating), hai case `reference_six_layout_test.dart` (timeout ở POI detail). Không sửa ngoài phạm vi này để làm xanh giả kết quả.
- Renderer: 21 Node tests passed; esbuild đóng gói thành công. Không thêm dependency mới.
- Render Flutter thật: `build/sky-glass-preview/` (14 màn entry/setup), `build/map-concept-preview/` (UI panel trên dữ liệu fixture). Những ảnh này không phải screenshot API/device end-to-end.
- Log đầy đủ: `C:/Users/huybe/Documents/ChatGPT/Mobile/mockup-flutter-20261018/`.

Bản tạm `Documents/ChatGPT/Mobile/mockup-flutter-20261018/lib` không phải repo chạy; được giữ làm snapshot/backup. Code mới đã áp dụng vào repo Desktop và tiếp tục chỉnh trực tiếp ở đó.
