# Quy ước thiết kế WayFlo Mobile

## Bước 0

Lấy Building Detail, POI Detail và Search làm chuẩn tham chiếu. Giao diện theo phong cách iPhone, bố cục phẳng, khoảng cách gọn, đường phân cách mảnh và chữ xanh đậm. Dùng xanh WayFlo làm màu nhấn chính. Dành màu trạng thái cho thông báo thành công, cảnh báo và lỗi.

### Bảng màu

| Token thiết kế | Mã màu | Công dụng |
| --- | --- | --- |
| `primary` | `#0066F5` | CTA chính, liên kết và trạng thái được chọn |
| `background` / `surface` | `#FFFFFF` | Nền dự phòng và bề mặt card, sheet, hộp thoại |
| `surfaceSubtle` | `#F2F4F7` | Ô nhập và bề mặt phụ |
| `textPrimary` | `#101C33` | Tiêu đề và nội dung chính |
| `textSecondary` | `#526078` | Chú thích và thông tin phụ |
| `border` | `#E1E6EF` | Đường viền và đường phân cách |
| `success` | `#187548` | Thành công |
| `warning` | `#8A5600` | Cảnh báo |
| `error` | `#B42332` | Lỗi và hành động phá hủy |

### Chữ

Dùng font hệ thống iOS và hỗ trợ Dynamic Type. Các thông số dưới đây là cỡ chữ và chiều cao dòng cơ sở, tính bằng pt.

| Kiểu | Cỡ chữ / dòng | Độ đậm |
| --- | --- | --- |
| Display | 34 / 41 | Bold |
| Title | 28 / 34 | Bold |
| Headline | 17 / 22 | Semibold |
| Body | 16 / 22 | Regular |
| Caption | 13 / 18 | Medium |

Dùng `WayFloTypography.title1` cho tiêu đề chính của trang. Dùng `WayFloTypography.headline` cho tiêu đề nhóm. Thanh dẫn đường, tiêu đề thu gọn và sheet có kiểu chữ riêng theo không gian hiển thị.

### Hình học và component

- Dùng hệ khoảng cách 4/8 pt.
- Bo 12 pt cho button, input, dropdown và segmented control. Bo 16 pt cho card và ảnh. Bo 24 pt ở hai góc trên của sheet.
- Nút icon dạng tròn, vùng chạm tối thiểu 44 × 44 pt.
- Ưu tiên component chung cho header, nút, tìm kiếm, dropdown, segmented control, sheet, card và trạng thái tải, trống, lỗi. Kiểm tra component hiện có trước khi thêm biến thể.
- Dùng Liquid Glass nhẹ cho nút nổi và ô tìm kiếm nổi. Giữ đủ tương phản cho chữ và icon.
- Ảnh trong cùng dãy ngang dùng cùng kích thước. Ảnh thiếu hoặc tải lỗi dùng placeholder cùng khung. Chữ trên ảnh phải dễ đọc.

### Màn Bản đồ Visitor

- Bản đồ phủ toàn màn hình. Giữ vùng giữa thoáng để xem và thao tác trên bản đồ.
- Ô tìm kiếm nổi dưới thanh trạng thái, dùng chữ Body 16/22, kính lúp bên trái và micro bên phải. Ba lối tắt **Gần tôi · Sự kiện · Ưu đãi** nằm ngay dưới, dùng nhãn Caption và icon nét xanh.
- Ô tìm kiếm và ba lối tắt dùng dáng **viên thuốc**, với Liquid Glass nhẹ. Đây là biến thể riêng của thanh công cụ Bản đồ. Các control thông thường dùng bo 12 pt. Lối tắt đang chọn có nền xanh nhạt và chữ xanh WayFlo.
- Nút định vị dạng tròn ở góc dưới phải, phía trên thanh tab. Thông tin bản đồ ở góc dưới trái.
- Thanh tab nổi dùng nền kính trắng nhẹ và giữ thứ tự **Bản đồ · Trợ lý · Dành cho bạn · Đã lưu · Tôi**. Tab đang chọn có nền xanh nhạt, icon và chữ xanh WayFlo.
- Code chính nằm ở `lib/features/home/presentation/widgets/home_map_toolbar.dart`, `lib/features/home/presentation/pages/home_page.dart` và `lib/core/widgets/app_bottom_navigation.dart`.

### Loading chi tiết POI

- Khi mở POI (trang hoặc sheet trên bản đồ), dùng `WayFloSkeleton` cho toàn bộ nội dung và vùng hành động. Chỉ hiện nội dung cùng nút Chỉ đường sau khi chi tiết, đánh giá/tổng hợp điểm, ảnh POI, ưu đãi và sự kiện đã hoàn tất tải. Không hiện lần lượt từng phần. Nếu tải lỗi, kết thúc skeleton và giữ trạng thái lỗi/thử lại hoặc placeholder tương ứng; không chờ vô hạn chỉ vì một request đã thất bại.

### Nền chung

Nền trang dùng artwork Splash do `ApprovedEntryBackground` cung cấp. `MaterialApp.builder` giữ nền dự phòng phía sau Navigator. Mỗi `MaterialPageRoute` có canvas riêng qua `WayFloPageTransitionsBuilder`, nằm bên trong animation để nội dung màn trước không xuyên qua màn mới. Dùng `MaterialPageRoute` cho trang toàn màn hình; route tùy chỉnh phải tự cung cấp canvas kín cùng chuyển động. Không đặt nền trang lên dialog hoặc modal sheet. Khi sửa một màn toàn trang, kiểm tra cả `Scaffold` và các lớp `Material`, `Container` hoặc `ColoredBox` phủ toàn vùng nội dung để artwork hiện xuyên suốt trong chính trang đó.

Card, sheet trên bản đồ, hộp thoại, canvas bản đồ và trình xem ảnh dùng bề mặt phù hợp với nội dung. Với widget chi tiết dùng chung cho cả trang và sheet, chọn bề mặt theo ngữ cảnh hiển thị.

### Điểm chỉnh trong Flutter

- Khi chuyển mockup của luồng Visitor sang Flutter, dùng `VisitorFlowScaffold` cho khung trang, `WayFloTokens` / `WfDashColors` cho màu và hình học, `WayFloTypography` cho chữ và `AppPrimaryButton` cho hành động chính.

- Màu, chữ, khoảng cách và bo góc dùng `WayFloTokens` và `WayFloTypography` trong `lib/app/theme/wayflo_dash_tokens.dart`.
- Theme mặc định và các trạng thái tương tác dùng `DashVisitorTheme.themeData` trong `lib/core/widgets/dash_visitor_ui.dart`.
- Component dùng chung nằm trong `lib/core/widgets/wayflo_components.dart`.
- Blur, viền và bóng Liquid Glass nằm trong `lib/core/widgets/liquid_glass_surface.dart`.
- Gradient và ảnh mây của nền Splash nằm trong `lib/core/widgets/approved_entry_background.dart`.

Khi rà một màn, kiểm tra cỡ chữ lớn, màn hình hẹp, nội dung dài, ảnh lỗi và trạng thái tải, trống, lỗi. Với thay đổi giao diện, giữ nội dung, API và luồng điều hướng hiện có.
