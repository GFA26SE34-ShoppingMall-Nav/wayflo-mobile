# Kế hoạch demo Staff — Wayflo

Ngày lập: 24/10/2026. Trạng thái: đề xuất; chưa seed hoặc sửa dữ liệu DB.

## 1. Câu chuyện chính

Visitor báo sự cố → Staff A bắt đầu ca → nhận xử lý → đến đúng vị trí →
chặn tạm khi cần → xử lý và gỡ chặn → ghi kết quả → bàn giao cho Staff B.

Video chính khoảng 8–10 phút. Các đoạn chuyển tài khoản và bàn giao có thể quay
riêng rồi ghép, không giả vờ ứng dụng tự chuyển vai trò hoặc tự xác định vị trí.

## 2. Bộ dữ liệu đề xuất

| Dữ liệu | Số lượng | Mục đích |
| --- | --- | --- |
| Tòa nhà có bản đồ đã publish | 1 | Dùng tòa nhà demo hiện có; đối chiếu ID, tầng, phòng và connector thật |
| Visitor demo | 1 | Gửi một báo cáo thật qua app |
| Staff A | 1 | Nhân viên xử lý chính, được phân công đúng tòa nhà |
| Staff B | 1 | Nhân viên ca tiếp nhận, cùng tòa nhà |
| Manager | Tái sử dụng nếu được phép | Phân công ca qua chức năng hợp lệ, không cấp quyền Manager cho Staff |
| Ca A và B | 2 ca chính | A bắt đầu bằng thao tác trên app; B đủ điều kiện nhận bàn giao |
| Ca lịch sử / sắp tới | 2 ca phụ | Một hoàn thành, một sắp tới để minh họa bộ lọc, không làm rối trang chủ |
| Sự cố | 3 | Một chờ xử lý; một A đang xử lý; một đã xử lý có ghi chú kết quả |
| Chặn tạm | Tạo trực tiếp khi quay | Một mục mới do A tạo; không chặn toàn bộ tòa nhà từ trước |

Thời gian ca phải gắn với giờ quay thực tế T0, múi giờ Asia/Saigon; không dùng
ngày/giờ mẫu đã qua. Trước khi quay phải kiểm tra tự đánh dấu vắng mặt và tự
kết thúc ca. Đoạn bàn giao quay tại thời điểm phù hợp với điều kiện BE/mobile;
không sửa đồng hồ máy hoặc ép trạng thái DB để giả chuyển ca.

Tài khoản demo có nhãn riêng, không thay mật khẩu tài khoản thật. Nếu cần quay
đổi mật khẩu lần đầu, dùng riêng một tài khoản được mời chưa sử dụng; không bật
lại cờ bắt đổi mật khẩu trên tài khoản vận hành hiện có.

## 3. Tình huống thực tế

### Sự cố 1 — cần xử lý ngay

- Sàn ướt gần một POI có vị trí thật trên bản đồ; mô tả rõ tầng và mốc nhận biết.
- Visitor gửi từ chi tiết POI; A thấy và nhận xử lý trong ca.
- Nếu chỉ chọn POI trong Chặn nhanh: không dẫn khách đến POI đó, không đồng nghĩa
  đóng mọi đường đi ngang phòng. Muốn đóng phòng phải bật Chặn cả phòng.
- Không tuyên bố app chặn đoạn hành lang nếu không chọn được target tương ứng.
- Sau xử lý: ghi kết quả thực tế của tình huống demo và gỡ đúng chặn do A tạo.

### Sự cố 2 — dùng để minh họa bàn giao

- Thiết bị/thang cần kiểm tra tiếp, chưa hoàn tất; mô tả hiện trạng, phần đã làm,
  phần còn lại và vị trí, không chỉ ghi “bàn giao công việc”.
- Ghi rõ trong biên bản nếu chặn vẫn còn hiệu lực và ai tạo chặn đó.
- Không giả định B gỡ/gia hạn được chặn do A tạo: hiện Staff chỉ sửa chặn của mình.

### Sự cố 3 — lịch sử hoàn tất

- Một báo cáo đã được xử lý, có người nhận và ghi chú kết quả để xem lịch sử.
- Không dùng ảnh ngẫu nhiên rồi giới thiệu như ảnh sự cố có thật. Ưu tiên ảnh
  tự chụp được phép dùng; nếu là minh họa phải nói rõ là dữ liệu mô phỏng demo.

### Đoạn chứng minh ảnh hưởng đến tuyến đường

- Chọn trước một connector thật và một cặp điểm đi–đến có đường thay thế.
- Quay tuyến ban đầu → A chặn connector → Visitor tính lại tuyến → so sánh.
- Nếu không còn đường thay thế, trình bày đúng kết quả “không có tuyến phù hợp”,
  không hứa bản đồ luôn tìm được đường vòng.
- Gỡ chặn và tính lại để chứng minh phục hồi. Không xem hình marker là bằng chứng
  đủ cho việc route engine đã nhận block.

## 4. Kịch bản quay

| Đoạn | Thao tác | Điểm cần nói |
| --- | --- | --- |
| 0:00–0:45 | Đăng nhập A, xem Tổng quan và tòa nhà | Staff làm việc theo phân công |
| 0:45–1:30 | Ca trực → bắt đầu ca | Chặn nhanh cần ca IN_PROGRESS, không chỉ “có lịch” |
| 1:30–2:30 | Visitor gửi báo cáo; chuyển A và tải lại danh sách | Báo cáo đi từ Visitor sang Staff qua BE, không giả push nếu chưa có |
| 2:30–3:30 | A nhận xử lý, xem vị trí, mở bản đồ | Đúng tòa nhà/tầng/POI; chọn điểm xuất phát thật hoặc QR hợp lệ |
| 3:30–5:00 | Chặn nhanh → chọn target, lý do, thời hạn → xác nhận | Chọn rõ POI, cả phòng hay thang; Back về đúng màn vận hành |
| 5:00–6:00 | Visitor tính lại tuyến hoặc xem trạng thái địa điểm | Chứng minh tác động thật, không chỉ đổi giao diện Staff |
| 6:00–7:00 | A ghi kết quả, gỡ chặn và hoàn tất sự cố | Hoàn tất sự cố không tự có nghĩa là gỡ block |
| 7:00–9:00 | Tạo bàn giao, B xem và phản hồi | Việc tồn đọng được mô tả rõ; không hoàn thành ca A trước khi tạo bàn giao |
| 9:00–9:30 | Tổng kết | Vòng vận hành Visitor → Staff → bản đồ → bàn giao |

Đổi mật khẩu lần đầu là đoạn tùy chọn trước video chính: đổi xong tự mở phiên
mới và vào Staff Home, không bắt nhập lại tài khoản. Không hiển thị mật khẩu/token
trong video, tài liệu hoặc log demo.

## 5. Những điểm cần kiểm tra trước khi hứa demo

- Mobile hiện chưa hiển thị đầy đủ danh sách sự cố chuyển giao trong chi tiết
  handover. Phần này phải bổ sung và test nếu muốn demo chuyển assignee xuyên suốt;
  nếu chưa làm, chỉ giới thiệu phần ghi chú và phản hồi bàn giao đã có.
- Tạo bàn giao hoàn thành ca gửi theo hợp đồng hiện có; phản hồi có thể bắt đầu
  ca nhận. Chạy thử cả ACCEPT và DISPUTE, chọn ACCEPT cho video chính.
- Kiểm tra quyền tiếp nhận sự cố, ca và block trên tài khoản A/B thật; test fake
  không thay thế kiểm tra thiết bị + BE.
- Hai tài khoản phải cùng buildingId; không dùng POI/floor/connector ID tự đặt.
- Push chưa nối đầy đủ: sử dụng tải lại/chuyển màn và giải thích đúng cách cập nhật.

## 6. Cách chuẩn bị dữ liệu sau khi được duyệt

1. Chốt giờ quay, tài khoản A/B và tòa nhà; rà chỉ đọc dữ liệu sẵn có.
2. Chốt bộ demo tối thiểu, kiểm tra tính năng gói tòa nhà và quyền nghiệp vụ.
3. Dùng API/quy trình Manager để phân công ca khi khả thi; nếu cần seed local,
   xin phép riêng, chỉ tạo bản ghi demo có danh sách ID và chạy lặp không trùng.
4. Không xóa, đổi mật khẩu, đổi ca hoặc ghi đè báo cáo hiện có của người dùng.
5. Chạy rehearsal A → B → Visitor trên điện thoại; đối chiếu trạng thái BE.
6. Chuẩn bị bộ demo mới cho lượt quay chính vì rehearsal đã đổi trạng thái;
   không reset hàng loạt DB. Sau quay chỉ dọn các ID demo được cho phép.

Điều kiện hoàn thành: một lượt rehearsal chạy xuyên suốt, chặn/gỡ chặn có tác động
route thật, Back không mất màn cha, và bàn giao thể hiện đúng phần đã triển khai.
