# Sky Glass — Visitor, đợt 2

Ngày cập nhật: 15/10/2026. Nhánh làm việc: `feat/mobile-ui-refresh`.

## Cập nhật theo sáu ảnh tham chiếu

- Home thay dải gợi ý ngang bằng thẻ tòa nhà kéo mở rộng; bảng màu Goong đã nối vào lifecycle, nước/cây xanh tươi hơn. Dữ liệu bản đồ và API giữ nguyên.
- Tìm kiếm đặt gợi ý trước lịch sử, thẻ kết quả lớn hơn; chi tiết tòa nhà đặt gallery đầu sheet; chi tiết POI có hero và phần nội dung bo góc.
- Visitor có tìm kiếm và lọc tầng/danh mục trên các POI đã tải; nếu còn trang tiếp theo, UI báo rõ phạm vi lọc, không gửi thêm tham số ngoài hợp đồng API Visitor.
- Login/register dùng chung cách tính chiều cao ảnh; onboarding giữ nội dung ngắn, bỏ các chip giới thiệu thừa.
- Nhóm hồi quy liên quan đạt 102 test; sau chỉnh màu cuối cùng, 5 test bản đồ và phân tích tĩnh các file màu/Home đã đạt. Đây không phải kết quả chạy toàn bộ test suite.
- Đã build/cài lên Redmi. Kiểm tra nền map trực tiếp còn bị giới hạn bởi lỗi DNS `tiles.goong.io` trên thiết bị.
- `reference_six_layout_test.dart` kiểm tra bố cục ở 390 px và 320 px/chữ lớn; các ảnh render sheet trong test không bao gồm map native.

## Phạm vi đã triển khai

- Nền sáng, typography, nút và chip dùng token Sky Glass qua `DiscoveryTheme`; không thay bảng màu toàn app hoặc business/API.
- Bản đồ ngoài trời: ô tìm kiếm, filter, controls bo góc; tiếp tục dùng bản đồ và vị trí thật.
- Tìm kiếm tổng hợp / kết quả POI: thẻ có thumbnail hoặc placeholder; ảnh tòa nhà lấy từ dữ liệu có sẵn; kết quả mới/thử lại đưa danh sách về đầu.
- Danh sách cửa hàng của tòa nhà: context card có tên, địa chỉ và ảnh thật nếu có. Giữ nguyên phân trang và khả năng lọc mà API hiện hỗ trợ.
- Chi tiết POI: khung ảnh fallback, thông tin, nút mở bản đồ/lưu địa điểm; trạng thái “đã lưu” chỉ hiện sau khi tài khoản thực sự lưu.
- Sự kiện: tìm theo tên/tòa nhà/địa điểm, filter trạng thái, thumbnail từ banner API hoặc icon dự phòng; nút Đóng ghim ngoài vùng cuộn ở sheet chi tiết.
- Ưu đãi và chi tiết: banner nền nhẹ, thông tin/chương trình/điều kiện được giữ nguyên; demo luôn được đánh dấu, không có hành động đổi ưu đãi giả.
- Trợ lý: nền sáng, avatar icon, bubble và composer đồng bộ; sender, retry, tạo hội thoại mới giữ nguyên. Luồng mẫu vẫn ghi rõ là demo.
- Viewer/chỉ đường: theme, nền, controls, thanh tầng, thẻ POI, chọn điểm đi, icon chế độ di chuyển, overview/guidance/arrival được chuẩn hóa. Không thay thuật toán tìm đường, tọa độ, quyền hay bộ dựng 3D.

## Những điểm chưa thể giống hoàn toàn ảnh tham chiếu

- Không dùng ảnh AI chụp cửa hàng giả làm ảnh thật của POI. Mô hình `VisitorPoi` hiện chưa cung cấp ảnh/giờ mở cửa, nên UI không tự gán ảnh hoặc trạng thái “Đang mở”.
- Không thay geometry hiện có bằng ảnh mô hình 3D tĩnh. Tường, thang máy/thang cuốn, cây và vật liệu 3D chân thực cần một đợt riêng về assets/renderer.
- Thiết lập lộ trình và chọn điểm đi hiện vẫn là trang native; không giả một map dưới nền chỉ để giống mockup.
- Danh sách POI Visitor hiện có hợp đồng API khác Staff. Không đưa bộ lọc Staff sang Visitor khi server chưa hỗ trợ tham số đó.
- Voice/QR, đổi ưu đãi và AI thật không được giả là đã hoạt động.

## Kiểm tra

- `test/visitor_refresh_layout_test.dart`: khung 390×844, 320×640 với chữ 2×, modal sự kiện luôn thấy nút Đóng; có chế độ xuất ảnh render từ widget thật với `VISITOR_PREVIEWS=true`.
- Các test tìm kiếm, POI, lưu địa điểm, chat, sự kiện, offer, viewer, kéo sheet và luồng chỉ đường được chạy lại.
- Test chọn POI và kết quả landscape được cập nhật để cuộn tới thẻ nằm ngoài viewport, thay vì giả định tất cả kết quả luôn đồng thời nhìn thấy.
- Các test có sẵn `search_for_you_test.dart` / `search_pull_refresh_test.dart` yêu cầu surface recommendation và `ReferenceChip`/refresh chưa khớp implementation hiện tại; không sửa API hoặc thêm luồng mới chỉ để làm các test cũ này xanh trong đợt UI.

## Duyệt tiếp

1. Duyệt trên điện thoại: Bản đồ → Tìm kiếm → POI → lưu/mở 3D.
2. Duyệt Sự kiện → chi tiết; Ưu đãi → chi tiết; Trợ lý → gửi/thử lại.
3. Duyệt trong viewer: tầng/POI → điểm đi → tìm đường → từng bước → đến nơi.
4. Chốt kích thước và khoảng cách trước khi bắt đầu đợt assets/renderer 3D.

Không tự commit/push các thay đổi của đợt này khi chưa có yêu cầu mới.
