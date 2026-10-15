# WayFlo — Sky Glass / Đợt 1

## Kết quả kiểm chứng — 15/10/2026

- Flutter analyze cho 14 màn, widget/theme dùng chung và test mới: **No issues found**.
- Bộ test liên quan: **55/55 qua**.
- Preview Flutter: **14/14 render thành công**, đã kiểm tra trực quan.
- Kiểm thử toàn project: **313 qua, 11 lỗi, 2 bỏ qua**. Không coi toàn project là xanh.
- APK debug build thành công: `build/app/outputs/flutter-apk/app-debug.apk`. Không tự cài lên điện thoại.
- Build Kotlin có cảnh báo incremental cache khác gốc ổ C:/Y:; Gradle fallback và hoàn tất APK. Không đổi cấu hình Gradle vì cảnh báo này.
- Chưa kiểm tra end-to-end email OTP thật, Google đăng nhập thật hoặc permission dialog trên điện thoại.

### Các test toàn project còn lỗi ngoài nhóm 14 màn

- `search_for_you_test.dart`: 1 test.
- `search_pull_refresh_test.dart`: 3 test.
- `staff_clarity_ui_test.dart`: 4 test.
- `staff_password_change_test.dart`: 1 test.
- `wayflo_air_theme_test.dart`: 2 test.

Giữ ngoài phạm vi lần này; không thay các màn Search/Staff hoặc theme cũ để làm xanh test.

### Lưu ý đường vào màn hình

Theo yêu cầu cập nhật: Splash hiển thị tối thiểu 5 giây, sau đó khôi phục phiên. Khi chưa có phiên, mở Chào mừng (Onboarding), từ đó Đăng ký / Đăng nhập / Bỏ qua. Khi phiên hợp lệ vẫn vào Home/Staff; lỗi khôi phục phiên vẫn cho thử lại, không tự xóa token. Chào mừng xuất hiện mỗi lần mở app khi chưa đăng nhập, chưa thêm cờ “chỉ xem lần đầu”.

Màn đăng ký đã được làm gọn theo mẫu, giữ ảnh trên, các ô nhập 52 logical px và nút compact tối thiểu 48 px. Test dùng font thực xác nhận toàn bộ form vừa khung 390×844, 393×852 và 412×915 ở cỡ chữ mặc định, bàn phím đóng. Khi chữ lớn, có lỗi hoặc mở bàn phím, nội dung vẫn cuộn được. Bộ kiểm thử liên quan sau cập nhật: 63/63 qua; analyze sạch.

### Xem ảnh render

Các ảnh là UI Flutter thật với dữ liệu fixture, không phải ảnh AI toàn màn hình. Cuộn trong app để xem nội dung bên dưới và các mục cuối danh sách.

- [01-splash](../build/sky-glass-preview/01-splash.png)
- [02-onboarding](../build/sky-glass-preview/02-onboarding.png)
- [03-login](../build/sky-glass-preview/03-login.png)
- [04-register](../build/sky-glass-preview/04-register.png)
- [05-register-otp](../build/sky-glass-preview/05-register-otp.png)
- [06-forgot-password](../build/sky-glass-preview/06-forgot-password.png)
- [07-reset-otp](../build/sky-glass-preview/07-reset-otp.png)
- [08-reset-password](../build/sky-glass-preview/08-reset-password.png)
- [09-setup-intro](../build/sky-glass-preview/09-setup-intro.png)
- [10-user-type](../build/sky-glass-preview/10-user-type.png)
- [11-visit-purpose](../build/sky-glass-preview/11-visit-purpose.png)
- [12-interests](../build/sky-glass-preview/12-interests.png)
- [13-location-permission](../build/sky-glass-preview/13-location-permission.png)
- [14-profile-ready](../build/sky-glass-preview/14-profile-ready.png)

## Phạm vi

Đổi giao diện 14 màn theo bộ ảnh được duyệt: Splash, Chào mừng, Đăng nhập, Đăng ký, OTP đăng ký, Quên mật khẩu, OTP khôi phục, Mật khẩu mới, Giới thiệu thiết lập, Nhóm người dùng, Mục đích, Sở thích, Quyền vị trí, Hồ sơ sẵn sàng.

## Cách tổ chức

- `lib/app/theme/wayflo_design_tokens.dart`: token Flutter từ bộ token Sky Glass đã chốt.
- `lib/core/widgets/sky_glass.dart`: theme cục bộ, trang cuộn, tiêu đề, nút, card, ảnh minh họa, thẻ chọn và lưới responsive.
- `assets/images/sky_glass/`: minh họa 3D và ảnh danh mục; không dùng ảnh chụp toàn màn hình làm UI.
- `test/sky_glass_entry_ui_test.dart`: kiểm thử bố cục 14 màn, cỡ chữ 100%/200%, bàn phím, lựa chọn và validation.
- Chuẩn tổng: `WAYFLO_UI_DESIGN_SYSTEM.md`.

Theme chỉ áp dụng nhóm entry/auth/setup. Không thay AppColors toàn cục hoặc giao diện 3D viewer, bản đồ, nghiệp vụ nhân viên.

## Giữ nguyên hành vi

- Khôi phục phiên và phân luồng visitor / building staff.
- API đăng nhập/đăng ký/Google, controller, validation, thông báo lỗi.
- OTP 6 số, dán mã, focus, cooldown và giới hạn gửi lại.
- Chính sách mật khẩu theo validator hiện có: không tự siết quy tắc chỉ vì ảnh tham khảo có thêm dấu tick.
- Nhóm người dùng, mục đích, danh mục và mã lưu lấy từ backend. Các ảnh danh mục chỉ là minh họa theo iconKey; danh mục lạ dùng icon dự phòng.
- Quyền vị trí, xử lý từ chối/tắt GPS và lưu hồ sơ.
- Không thêm lại link kích hoạt nhân viên vào đăng nhập visitor vì code/test hiện tại chủ đích loại bỏ link này.

## Điều chỉnh để chạy trên điện thoại

- Nội dung và CTA cuộn được khi bàn phím mở hoặc màn hình thấp.
- Card có chiều cao tự nhiên; lưới về một cột khi chữ lớn.
- Nút không khóa chiều cao khiến nhãn dài bị cắt.
- Nội dung tôn trọng TextScaler. Riêng wordmark là đồ họa thương hiệu có cỡ cố định như logo ảnh.
- SafeArea; status bar tối trên nền sáng; không vẽ status bar giả 9:41.
- Không cam kết quyền riêng tư hoặc tính năng AI chưa được kiểm chứng bằng nội dung marketing trong mockup.
- Ảnh minh họa là raster trang trí, không phải model 3D tương tác.

## Kiểm thử và xem ảnh thật

Dùng Flutter SDK đã cài. Nếu Windows hook lỗi vì dấu & trong tên thư mục, dùng ổ ảo trỏ đúng thư mục cha; kiểm tra ổ đĩa trước khi tạo/reuse, không đổi tên project.

```powershell
flutter analyze --no-pub lib/core/widgets/sky_glass.dart lib/app/theme/wayflo_design_tokens.dart lib/features/authentication/presentation/pages lib/features/personalization/presentation lib/features/splash/presentation/pages/splash_page.dart lib/features/onboarding/presentation/pages/onboarding_page.dart test/sky_glass_entry_ui_test.dart
flutter test --no-pub test/sky_glass_entry_ui_test.dart test/login_page_actions_test.dart test/personalization_options_test.dart test/session_restorer_test.dart
flutter test --no-pub --dart-define=ENTRY_PREVIEWS=true test/sky_glass_entry_ui_test.dart --plain-name render
```

Ảnh render: `build/sky-glass-preview/`. Preview test sử dụng Arial cục bộ Windows để có chữ Việt hiển thị, không thay font runtime của app. Dữ liệu trong preview là fixture, không phải dữ liệu production.

Cần nghiệm thu thêm trên thiết bị thật: Google Sign-In, bàn phím OEM, email OTP thật, permission dialog Android/iOS, điều hướng sau đăng nhập theo vai trò.

## Nguồn artwork

Tạo bằng skill imagegen, chế độ built-in; không dùng CLI/API key và không tải stock không rõ nguồn.
Ảnh được lưu vào project. Không thay logo gốc.

Prompt chung minh họa: “Use case: stylized-concept. Asset type: Flutter mobile app illustration only, NOT a UI mockup. Style matches WayFlo Sky Glass: sophisticated airy white and ice blue 3D render, royal blue #2563EB highlights, pale sky backdrop #F6FAFF fading seamlessly at all edges, soft ambient shadows and subtle depth, polished architectural visualization. No text, no lettering, no logos, no status bar, no buttons, no screen frame. Output a single finished art asset.”

Prompt chung ảnh danh mục: “Use case: photorealistic-natural. Asset type: mobile category card photograph. Landscape 3:2 composition, premium editorial photography, natural colors. No text, no logos, no watermark, no UI, no frames.”

Chi tiết từng asset:

- `mall.png`: A beautiful isometric exploded four-floor modern shopping mall, separated floors, white low walls, glass elevator through central atrium, realistic silver escalators between floors, tiny green trees, blue storefront floor areas. Centered complete building, square composition.
- `facade.png`: A modern shopping mall facade, white architecture, curved blue glass entrance, warm interior storefront glow, trees and tiny visitors, bright serene daylight. Wide landscape composition.
- `envelope.png`: A single soft 3D open blue and white envelope with a blank white letter emerging, gentle floating curved accents, centered square composition.
- `shield.png`: A single translucent blue glass shield with a white padlock and a small envelope beside it, soft premium 3D product illustration, centered square composition.
- `lock.png`: A single blue glass padlock with a white curved orbit ring and two tiny sparkles, soft premium 3D product illustration, centered square composition.
- `location.png`: An isometric pale miniature city map with streets, a modern shopping mall, tiny green trees, a large royal-blue location pin in foreground. Square composition.
- `ready.png`: An isometric folded pale-blue city map, minimalist tiny skyline behind, a large royal-blue round badge with a white checkmark hovering centrally above the map. Square composition.
- `coffee.png`: A white porcelain cappuccino with latte art on a wooden cafe table, warm elegant cafe blurred behind
- `food.png`: A beautifully plated pasta dish with shrimp and fresh herbs, elegant restaurant table, appetizing natural light
- `fashion.png`: A modern elegant fashion boutique with neatly arranged clothes on wooden hangers, cream and beige garments
- `cinema.png`: An elegant cinema auditorium with rich red seats and a softly illuminated blank movie screen
- `wellness.png`: A clean modern gym interior with yoga mat and dumbbells in foreground, daylight
- `services.png`: A bright neatly arranged supermarket aisle with groceries and household goods, no readable labels
