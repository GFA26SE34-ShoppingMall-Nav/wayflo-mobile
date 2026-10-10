# Nguồn dữ liệu giao diện Visitor

Rà soát controller backend và adapter mobile ngày 10/10/2026.
Phạm vi: giao diện Visitor hiện tại; không sửa backend hoặc mở quyền Staff/Admin.

| Chức năng | Nguồn hiện tại |
| --- | --- |
| Đăng nhập, Google, OTP, đăng ký, quên mật khẩu | API `/api/v1/auth/*` |
| Khôi phục phiên, refresh, logout | API `/api/v1/auth/refresh`, `/logout`; không mock token |
| Tài khoản, cập nhật thông tin, avatar | API `/api/v1/accounts/me` và `/avatar` |
| Sở thích, cá nhân hóa | API `/api/v1/accounts/me/preferences`, `/api/v1/personalization/options` |
| Marker và danh sách tòa nhà | API `GET /api/v1/buildings/search`, phân trang |
| Tòa nhà từ POI | API `GET /api/v1/buildings/{buildingId}` |
| Tìm POI liên tòa nhà, lọc danh mục | API `GET /api/v1/pois/search`, `/api/v1/poi-categories` |
| Map 3D, cấu trúc tầng, phòng/POI | API `/api/v1/buildings/{buildingId}/map` và các endpoint con |
| Chi tiết POI trong map | API `/api/v1/buildings/{buildingId}/map/pois/{poiId}` |
| Chỉ đường trong nhà | API `POST /api/v1/buildings/{buildingId}/map/routes` |
| Chỉ đường ngoài trời | GPS thiết bị và Goong Directions; không giả vị trí xuất phát |
| Đã lưu | Lưu cục bộ trên thiết bị; tòa nhà đối chiếu API, chưa đồng bộ tài khoản |
| Ưu đãi | 4 chương trình demo, nhãn demo cả danh sách và chi tiết; không đổi ưu đãi thật |
| Sự kiện và tìm sự kiện | Chung catalog demo; không đăng ký hoặc push notification thật |
| Chat AI | Hội thoại mẫu; chưa có API chat |
| Cài đặt bản đồ, thông báo | Trang xem trước, công tắc chỉ giữ trong phiên trang, không thay đổi tính năng thực tế |
| Báo cáo sự cố POI | Form demo từ tìm kiếm/đã lưu và map 3D; loại sự cố, mô tả, tối đa 3 ảnh, mỗi ảnh 5 MB; chưa gửi máy chủ |
| QR, nhập giọng nói | Chưa có xử lý thật; không giả kết quả quét hoặc xác định vị trí |

## Nguyên tắc

- API tồn tại nhưng lỗi mạng, hết quyền hoặc dữ liệu trống: hiện lỗi/trống và thử lại; không thay bằng mock.
- Không thêm dữ liệu mẫu vào hồ sơ, phiên đăng nhập, bản đồ, POI, tuyến đường hoặc danh sách đã lưu của người dùng.
- `visitorDemoOffers`, `visitorDemoEvents` và sender demo AI là nguồn mẫu riêng, thay được khi có API.
- Chưa có controller ưu đãi, sự kiện, hội thoại AI, thông báo Visitor trong backend đã đọc.
- Báo cáo sự cố chưa có API; ảnh chọn/chụp chỉ giữ trong bộ nhớ khi trang mở. Back khi có bản nháp yêu cầu xác nhận bỏ; gửi mẫu không xóa nội dung, không upload ảnh hoặc giả biên nhận.
- Các helper cũ `/maps/current` và `/buildings/{id}/search` không được màn Visitor hiện tại gọi; màn 3D dùng adapter `/map` mới.
