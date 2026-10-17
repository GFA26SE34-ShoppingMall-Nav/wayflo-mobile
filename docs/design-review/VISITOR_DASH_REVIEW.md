# Visitor — bản đồ, điều hướng và trang phụ

17/10/2026. Chuẩn tham chiếu: file gốc Downloads/wayflo_dash_tokens.dart; dùng bộ token tương ứng trong lib/app/theme. Đợt này chỉ đổi trình bày, không đổi hợp đồng API hoặc thuật toán nghiệp vụ.

## Phạm vi

16 file trang người dùng yêu cầu: home, tìm tòa nhà, chi tiết tòa nhà/trượt, bản đồ 2D/3D, danh sách POI, tìm POI, chi tiết POI, báo sự cố, thiết lập lộ trình, chọn điểm đi, trợ lý, ưu đãi, chi tiết ưu đãi, đã lưu, sự kiện và hai màn cài đặt.

Lớp DashVisitorTheme/Scope opt-in giữ các trang legacy ngoài phạm vi không tự chuyển theme. Component dùng chung như nút chính, thẻ tìm kiếm, hình thu nhỏ, menu/tab bar lấy bo 8 khi nằm trong scope. Các widget bản đồ/POI/lộ trình dùng chung Visitor/Staff cũng cập nhật trình bày theo yêu cầu; không đổi quyền Staff.

## Quy chuẩn

- Bo 8 cho button/card/ảnh/filter/chip/dialog/sheet. Chấm trạng thái, avatar và progress giữ ngoại lệ tròn. Marker là hình vẽ bản đồ, không ép silhouette thành hình chữ nhật.
- Nội dung trang lề 16; card padding 16 khi thuộc scope; input 16, Geist, primary/muted/border và gradient từ dash tokens.
- Tab bar Visitor cao chuẩn 64 (chưa tính safe area), tăng vừa đủ khi chữ lớn, mục chọn bo 8. Giữ cơ chế các tab không hủy state.
- Canvas map ngoài trời và trong nhà thật được giữ nguyên. Không thay bản đồ bằng PNG hoặc thêm mock POI.
- Trang tòa nhà/POI giữ ảnh gallery API. Nền trang riêng nằm phía sau nội dung, không dùng ảnh nền giả làm ảnh địa điểm.

## Phân nền

| Màn | Nền |
| --- | --- |
| Tìm tòa nhà | atrium-light-landscape |
| Chi tiết tòa nhà | atrium-corner-portrait |
| Danh sách cửa hàng | mall-cloud-landscape |
| Tìm POI / cài đặt bản đồ | ice-glass-landscape |
| Chi tiết POI | app-soft-blue-portrait |
| Báo sự cố | ice-minimal-portrait |
| Thiết lập đường đi | mall-navigation-portrait |
| Chọn điểm xuất phát | glass-loop-landscape |
| Trợ lý | glass-loop-portrait |
| Ưu đãi | bag-ice-portrait |
| Chi tiết ưu đãi | bag-ticket-landscape |
| Đã lưu | mall-heart-portrait |
| Sự kiện / thông báo | soft-waves-portrait |

## Giữ nguyên nghiệp vụ

Không thay provider map, style map, tọa độ, camera, GPS, start-point, geometry, chế độ route, state route, API phân trang/lọc, favorites, gallery, debounce, dữ liệu sự kiện, cách mở màn hoặc phân quyền. Các dịch vụ chưa nối (chat/ưu đãi/QR/giọng nói/báo sự cố/thông báo) vẫn hiển thị hạn chế thực tế, không fake success.

## Kiểm tra giao diện

Đã kiểm tra tìm kiếm, list POI, gallery/details, bảng trượt, route setup/overview/steps/arrival, màn nhỏ 320px và chữ lớn. Sửa overflow phần lịch sử tìm kiếm bằng Wrap; thời lượng route dùng một dòng tránh đẩy tràn bảng thu gọn. Kiểm thử nút cũ yêu cầu StadiumBorder được cập nhật sang RoundedRectangleBorder bo 8; các kiểm tra callback/favorites/ảnh/điều hướng được giữ.

Preview dùng fixture chỉ trong test, runtime không thêm fallback giả. Ảnh render tại build/reference-six-preview và build/visitor-refresh-preview. Không chạy kiểm thử API live hoặc sửa BE theo ưu tiên UI mới nhất.
