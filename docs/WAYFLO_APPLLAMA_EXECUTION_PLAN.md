# WayFlo Mobile — Appllama execution plan

Ngày lập: 03/11/2026
Phạm vi: ứng dụng Flutter dành cho Visitor; role Staff đã ngừng sử dụng.
Thiết bị kiểm tra chính: Redmi Note 8, Android 11 (API 30).

## 1. Mục tiêu

Áp dụng hai skill `appllama-usage` và `appllama-app-design-skill` để nâng WayFlo theo một quy trình có thể lặp lại cho từng màn:

1. Nghiên cứu sản phẩm thật trước khi thiết kế.
2. Chuyển kết quả nghiên cứu thành thông số đo được, không sao chép nguyên mẫu.
3. Dùng một design system duy nhất cho toàn bộ Flutter UI.
4. Giữ nguyên API, state, navigation và nghiệp vụ khi task chỉ thay giao diện.
5. Kiểm tra bằng ảnh chụp và luồng thao tác thật trên thiết bị yếu nhất được hỗ trợ.

## 2. Vai trò của hai skill

### `appllama-usage` — research và quyết định thiết kế

Áp dụng trước mỗi cụm màn:

- Ghi ba vấn đề lớn nhất của màn hiện tại.
- Tìm khoảng 60 màn tham khảo bằng từ khóa và semantic search.
- Chọn 5–8 màn phù hợp nhất.
- Trích xuất: hierarchy, spacing, typography, component, trạng thái, navigation và motion.
- Ghi rõ phần nào sẽ áp dụng cho WayFlo và phần nào loại bỏ.
- Sau khi triển khai, so sánh lại với mục tiêu và ghi sai lệch.

Skill này cần Appllama MCP. Khi MCP chưa kết nối, dùng ảnh hiện trạng WayFlo, mockup đã duyệt và các repo tham khảo do chủ dự án cung cấp; không giả vờ rằng đã thực hiện nghiên cứu Appllama.

### `appllama-app-design-skill` — luật triển khai

Skill gốc thiên về React Native/Expo. Trong WayFlo, chuyển tương đương sang Flutter:

| Luật gốc | Cách dùng trong WayFlo |
|---|---|
| Semantic colors | `WayFloTokens`, `AppColors`, `ColorScheme` |
| Native stack/navigation | Navigator/routes hiện có; back đúng ngữ nghĩa |
| Bottom sheet | `DraggableScrollableSheet` hoặc modal bottom sheet |
| Reanimated/gestures | Flutter animations, implicit animations, gesture APIs |
| FlashList/list performance | `ListView.builder`, slivers, pagination, giới hạn rebuild |
| Simulator loop | emulator + Redmi Note 8 + screenshot/test flow |
| Release performance | `flutter run --profile`, Flutter DevTools và log WebView/3D |

## 3. Nguồn chuẩn duy nhất

Thứ tự ưu tiên khi có xung đột:

1. Nghiệp vụ và dữ liệu thật từ BE.
2. `WayFloTokens` và component contract.
3. Mockup đã được duyệt cho đúng màn.
4. Kết quả nghiên cứu Appllama.
5. Quyết định cục bộ của người triển khai.

Không thêm một palette, radius scale hoặc kiểu card riêng cho từng feature. Màu xanh là accent chính; dùng một họ màu xám; spacing theo bội 4/8; touch target tối thiểu 48 dp. Glass chỉ dùng cho overlay nhỏ trên map/3D, không dùng cho form và danh sách dài.

## 4. Hiện trạng cần xử lý

- Theme đang có nhiều lớp: `app_theme`, `entry_mockup_theme`, `map_experience_theme`, `remaining_ui_theme`, `sky_visuals` và các widget theme cũ.
- `WayFloTokens` và bộ `wayflo_components.dart` đã là nền tốt, cần trở thành đường chính thay vì tiếp tục tạo widget cục bộ.
- Source và test của Staff vẫn còn, đồng thời một số Visitor flow còn import lớp Staff.
- Map, building detail, POI/event, 3D và indoor navigation là phần tạo khác biệt của sản phẩm nên được ưu tiên trước các màn phụ.
- Các trạng thái loading, empty, error, offline, permission denied và dữ liệu thiếu cần được thiết kế cùng màn chính, không bổ sung sau.

## 5. Roadmap triển khai

### Giai đoạn 0 — khóa baseline và bảo vệ code đang làm

- Chụp `git status`; không ghi đè thay đổi hiện có.
- Lập screenshot baseline tại 360 × 800, 390 × 844 và Redmi Note 8.
- Chạy test hiện có theo feature trước khi sửa.
- Chốt API contract và dữ liệu thật của từng màn; không hiển thị metadata BE không trả về.
- Đánh dấu code Staff: xóa route/UI không còn dùng; tách dependency dùng chung trước khi xóa class Staff.

**Hoàn thành khi:** có baseline ảnh, test và danh sách dependency Staff cần tháo.

### Giai đoạn 1 — hợp nhất design system

- Chọn `WayFloTokens` làm semantic token runtime duy nhất.
- Giữ `AppColors`, `AppUi`, `AppTextStyles` chỉ như alias tương thích trong lúc migrate.
- Chuẩn hóa các primitive: app bar, back button, button, search, input, chip, card, section header, state view, sheet, bottom navigation và map control.
- Dùng `wayflo_component_preview_page.dart` làm catalog kiểm tra nhanh.
- Giảm các theme wrapper theo feature; chỉ giữ biến thể thật sự cần cho map/3D.

**Hoàn thành khi:** một component cùng vai trò có cùng kích thước, typography, trạng thái và motion ở mọi màn.

### Giai đoạn 2 — luồng P0: vào app và tìm địa điểm

1. Splash, onboarding.
2. Đăng nhập, đăng ký, OTP, quên/đặt lại mật khẩu.
3. Personalization và permission.
4. Map home: search, chip “Gần tôi”, sự kiện, marker và building preview.
5. Search building/POI và trạng thái không có kết quả.

Quy tắc navigation: push khi đi sâu; replace sau one-way door như login/onboarding; sheet chỉ cho gián đoạn ngắn; back luôn đưa người dùng về trạng thái dự đoán được.

### Giai đoạn 3 — luồng P0: building → POI → chỉ đường

1. Building detail.
2. “Cửa hàng & tiện ích”: POI nổi bật theo dữ liệu thật.
3. “Dành cho bạn”: recommendation cá nhân hóa, không trộn với featured POI.
4. POI detail và chọn điểm đến.
5. Route setup, outdoor/indoor handoff và hướng dẫn trong tòa nhà.
6. 2D/3D viewer, floor selection và route visualization.

Mọi card offer, event, POI và recommendation dùng cùng geometry nhưng khác hierarchy theo loại nội dung. Không dùng text giả như “tuần này” nếu API không cung cấp thời gian thống kê.

### Giai đoạn 4 — luồng P1: khám phá và quay lại

- Event list/detail/journey; điểm đến ưu tiên POI, fallback building hoặc tọa độ.
- Offer list/detail và POI liên kết.
- Saved places.
- Assistant và history.
- Profile, edit profile, preferences và đổi mật khẩu.
- Notification và incident report.

### Giai đoạn 5 — motion và hiệu năng

- Press feedback dưới 150 ms; transition thông thường 120–320 ms.
- Tôn trọng `MediaQuery.disableAnimations`.
- Ưu tiên transform/opacity; tránh blur và shadow lớn lặp theo list.
- Skeleton cho loading cấu trúc; spinner chỉ cho hành động nhỏ, ngắn.
- Profile trên Redmi Note 8, không kết luận hiệu năng từ debug mode.
- 3D: đo thời gian scene-ready, frame pacing, memory/GC và WebView surface; build lại bundle 3D khi TypeScript thay đổi.
- Mục tiêu: tương tác chạm phản hồi tức thời, scroll ổn định, không loading quay vô hạn.

### Giai đoạn 6 — verification gate

Mỗi màn chỉ hoàn thành khi đã kiểm tra:

- loading, content, empty, error, offline;
- dữ liệu dài, thiếu ảnh, thiếu địa chỉ/POI/tọa độ;
- text scale 1.0, 1.3 và 2.0;
- bàn phím, safe area, back gesture và rapid tap;
- background/restore và mất mạng;
- screenshot trước/sau và record luồng chính;
- `dart format`, `flutter analyze` theo phạm vi và test liên quan.

## 6. Quy trình bắt buộc cho mỗi màn

1. **Audit:** chụp màn hiện tại, ghi ba vấn đề lớn nhất.
2. **Contract:** đọc model/API/log để biết dữ liệu thật.
3. **Research:** tìm và chọn reference; ghi lý do chọn.
4. **Spec:** chốt layout, spacing, typography, states, navigation và motion.
5. **Implement:** ưu tiên shared component, không thêm literal đã có token.
6. **Verify:** test + ảnh thiết bị thật + kiểm tra state cạnh.
7. **Review:** so với spec, ghi phần còn lệch trước khi chuyển màn tiếp theo.

Mẫu ghi nhanh cho mỗi màn:

```md
Màn:
Mục tiêu người dùng:
Ba vấn đề hiện tại:
API/model sử dụng:
References đã chọn:
Quyết định áp dụng:
Component dùng lại/tạo mới:
States đã kiểm tra:
Ảnh trước/sau:
Test đã chạy:
Phần còn lại:
```

## 7. Thứ tự sprint đề xuất

### Sprint 1 — Foundation + Map shell

- Design-system catalog và primitive.
- Bottom navigation, search, chip, skeleton/state view.
- Map home và building preview.
- Loại bỏ entry point Staff khỏi trải nghiệm người dùng.

### Sprint 2 — Building discovery

- Building detail.
- Featured POI và recommendation.
- POI list/detail, offer và event cards đồng bộ.

### Sprint 3 — Navigation + 3D

- Route setup và indoor guidance.
- 2D/3D controls tối giản.
- Swipe sheet, floor selector và hiệu năng Redmi Note 8.

### Sprint 4 — Retention flows

- Event/offer/saved/assistant/profile.
- Full state matrix, accessibility và regression suite.

## 8. Chỉ số chấp nhận

- Không còn card cùng vai trò nhưng khác chiều cao/radius/typography vô lý.
- Không còn dữ liệu mô tả do UI tự suy diễn ngoài API.
- Không còn đường vào role Staff trong app Visitor.
- Tất cả thao tác chính có loading/error/retry rõ ràng.
- Màn chính dùng được ở 360 dp và text scale 1.3 mà không overflow.
- Map/3D không bị UI overlay chiếm quá nhiều diện tích.
- Luồng chính chạy ổn định trên Redmi Note 8 bằng profile mode.
- Mỗi thay đổi UI có screenshot và test liên quan trước khi chốt.

## 9. Việc cần làm ngay tiếp theo

1. Kết nối Appllama MCP để bật research workflow đầy đủ.
2. Chốt và dọn `WayFloTokens` + `wayflo_components.dart` trước khi sửa thêm màn riêng lẻ.
3. Audit Map Home theo template trên và triển khai Sprint 1.
4. Lập dependency map để gỡ Staff an toàn, không làm hỏng các lớp POI dùng chung.
