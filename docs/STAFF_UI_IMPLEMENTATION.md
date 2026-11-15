# Building Staff — mobile

## Giao diện và điều hướng

- 5 tab: Tổng quan, Bản đồ, Ca trực, Bàn giao, Tôi.
- Dùng AppColors, AppPrimaryButton và các component thẻ/trạng thái/địa điểm hiện có; nền sáng, thẻ trắng, nút xanh.
- Login email/Google và Splash phân nhánh BUILDING_STAFF trước onboarding Visitor.
- GET accounts/me lấy role/buildingId. Không tự gán tòa nhà khi tài khoản chưa có buildingId.
- Đổi mật khẩu bắt buộc thành công: xóa phiên cũ, tự đăng nhập bằng mật khẩu mới, kiểm tra đúng email/role Staff và `mustChangePassword=false`, lưu token mới rồi mở Tổng quan. Mật khẩu mới chỉ giữ trong bộ nhớ đến khi xong/rời màn; lỗi xác thực lại chỉ thử tạo phiên mới, không POST đổi mật khẩu lần nữa.
- Lỗi mạng có thử lại, không đổi dữ liệu thật thành mock. UI Staff tự kiểm tra role; BE vẫn phải bảo vệ quyền truy cập.
- Bản đồ tái sử dụng Building3DPage, chỉ khởi tạo khi mở tab và giữ instance khi đổi tab. Dùng map/POI/route API hiện có, route mặc định FASTEST, không gọi sở thích Visitor.
- Hồ sơ và ảnh đại diện tái sử dụng EditProfilePage; logout dùng refresh token và secure storage hiện có.

## API đã nối

| Chức năng | API |
| --- | --- |
| Kích hoạt lời mời | POST /api/v1/auth/accept-invitation; email, token, password |
| Hồ sơ và phân công | GET /api/v1/accounts/me |
| Tòa nhà | GET /api/v1/buildings/{buildingId} |
| Ca của tôi | GET /api/v1/buildings/{buildingId}/shifts?staffId={accountId} |
| Bắt đầu / kết thúc | POST /api/v1/shifts/{shiftId}/start hoặc complete |
| Bàn giao nhận / gửi | GET /api/v1/shifts/{shiftId}/handovers/incoming hoặc outgoing |
| Ca tiếp nhận | GET /api/v1/buildings/{buildingId}/shifts, chỉ dùng lúc tạo biên bản |
| Tạo bàn giao | POST /api/v1/shifts/{shiftId}/handovers; incomingShiftId, handoverNotes |
| Phản hồi | PATCH /api/v1/handovers/{handoverId}/status; action ACCEPT / DISPUTE, rejectionReason |

Không gọi GET danh sách/chi tiết handover dành riêng cho Owner/Manager. Staff chọn ca của mình rồi lấy bàn giao theo ca. Dashboard tải bàn giao chờ phản hồi của các ca hôm nay với tối đa 4 request đồng thời.

## Quy tắc và trạng thái

- Ca trực: Hôm nay / Sắp tới / Hoàn thành / Tất cả, lọc loại ca và ngày; giờ Instant từ BE chuyển sang giờ địa phương, hỗ trợ ca qua ngày.
- Bắt đầu/kết thúc và gửi/phản hồi bàn giao đều có xác nhận, khóa thao tác đang gửi và tải lại trạng thái.
- Tạo biên bản chỉ từ ca IN_PROGRESS. Ca nhận cùng tòa nhà, SCHEDULED, bắt đầu sau ca gửi; cần nội dung và ca nhận.
- Theo BE hiện tại, tạo bàn giao hoàn thành ca gửi; ACCEPT và DISPUTE đều bắt đầu ca nhận. UI nêu rõ trước xác nhận.
- Trước khi gửi lại sau lỗi, kiểm tra outgoing hiện có để hạn chế gửi trùng. Không có cơ chế idempotency phía BE nên BE vẫn cần ràng buộc unique/idempotency để chống race tuyệt đối.
- Lỗi gửi giữ nội dung/ca nhận/lý do trên trang. Rời form tạo biên bản có xác nhận bỏ bản nháp; chưa lưu bản nháp bền vững trên thiết bị.
- 404 handover là chưa có biên bản; 403/500/mất kết nối là lỗi, không hiển thị như danh sách trống.

## Demo / chưa có API

- Vận hành: 6 tình huống minh họa trên 3 tầng và 7 đoạn POI/hành lang mẫu. Mỗi mục có POI đầu/cuối, vị trí trước/cạnh POI, phạm vi, thời gian ví dụ, người ghi nhận, ảnh hưởng và lối đi thay thế. Có lọc tầng/trạng thái.
- Form đề xuất chọn đoạn đường từ danh sách mốc POI; chặn mới chỉ chọn đoạn chưa bị chặn/chờ duyệt, mở lại chỉ chọn đoạn active. Điền sẵn vị trí và lối thay thế, chọn phạm vi/giờ trong ngày, nhập lý do và xác nhận kiểm tra an toàn. Có xem trước và thêm vào danh sách demo cục bộ; chờ duyệt mở lại vẫn được tính là đang chặn. Không lưu khi đóng màn vận hành.
- Các vị trí này không có tọa độ POI thực nên không giả highlight hoặc tác động tuyến. Báo cáo tại POI thật dùng form demo hiện có từ bản đồ.
- Đề xuất chỉ cập nhật danh sách demo trong màn vận hành sau bước xem trước; không gửi API, không báo quản lý đã tiếp nhận và không sửa map/route.
- Thông báo dùng màn preview hiện có, chưa đăng ký push hoặc lưu cài đặt lên server.
- Kích hoạt nhập mã email; chưa có auto deep-link hoặc gửi lại mã mời trên mobile. Quên mật khẩu/OTP dùng luồng chung hiện có.

## BE cần kiểm tra thêm

- WorkShiftServiceImpl hiện chưa tự giới hạn phạm vi staff/tòa nhà ở API đọc danh sách hoặc chi tiết, chưa chặn đầy đủ chuyển trạng thái không hợp lệ. Mobile lọc đúng danh sách của mình nhưng không thay thế bảo vệ BE.
- Tạo bàn giao cần kiểm tra incomingShift thuộc cùng building, trạng thái, không trùng bàn giao và quyền outgoing. UI không cấp quyền quản lý hoặc thay đổi backend.
- Chưa kiểm thử endpoint thật bằng tài khoản Staff trên thiết bị; unit/widget tests dùng fake source và kiểm tra hợp đồng request theo code BE.

## Kiểm thử

staff_ui_test.dart: 5 tab, map cache, phân công/role, retry mạng, trạng thái ca, tạo bàn giao lỗi/thành công, lý do tranh chấp, layout 320×640 và 740×360 với text scale 1.3.
staff_source_test.dart: staffId filter, route/body mutation, missing vs forbidden và kiểm tra bàn giao thuộc đúng ca.
