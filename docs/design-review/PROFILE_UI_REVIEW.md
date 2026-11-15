# Hồ sơ & tài khoản — UI review

Ngày: 17/10/2026. Phạm vi: bốn trang profile, edit profile, edit preferences và personalization summary. Theo yêu cầu mới nhất, ưu tiên UI; dừng kiểm tra API live và không sửa BE.

## Giao diện

- Nền ảnh toàn màn, nội dung lề 16 logical px; card/ô nhập/nút/chip/overlay bo 8. Avatar/switch giữ hình tròn theo ngoại lệ của token.
- Mỗi trang hồ sơ có nền riêng: Profile dùng atrium-corner-portrait, sửa hồ sơ dùng ice-glass-landscape (căn phải, không kéo méo), sở thích dùng bag-ice-portrait, tổng hợp dùng glass-loop-portrait.
- Sửa thông tin cá nhân vẫn là trang dùng chung Visitor/Staff; email chỉ đọc. Footer lưu/hủy không bị cuộn mất.
- Sở thích chia thành nhóm, mục đích, danh mục và phong cách di chuyển. Radio dùng cho chọn một, checkbox cho chọn nhiều.
- Trang AI chỉ hiển thị sở thích người dùng cung cấp từ API, không dựng kết quả AI/độ tin cậy giả.
- Lỗi tải có retry; không hiển thị thông tin Khách như thể API hồ sơ đã tải thành công.

## Kiểm tra UI local

- 12 widget tests: bốn trang ở 390×844 và 320×640 với chữ 2×, trạng thái lỗi/retry, bàn phím form sửa hồ sơ.
- 8 kiểm thử model/catalog sẵn có cũng qua, tổng 20 tests. Không sử dụng HTTP live cho các bài kiểm tra UI.
- Dart analyze phần vừa sửa: không có vấn đề.
- Ảnh preview dùng dữ liệu fixture chỉ trong test; runtime không chứa dữ liệu demo dự phòng.

## API đã kiểm tra trước khi đổi ưu tiên

- Visitor demo BE: login, GET/PATCH hồ sơ và đọc lại: 200; tên rỗng bị từ chối 400. Họ tên/điện thoại/địa chỉ đã khôi phục và đối chiếu lại.
- GET options và GET poi-categories: 200. Options hiện không chứa danh mục; mobile dùng endpoint danh mục sẵn có.
- Sở thích Visitor demo ban đầu trả 404 RESOURCE_NOT_FOUND / Visitor preference not found. PUT thật tạo được bản ghi và đọc lại đúng. Fixture Visitor được để FASTEST, cá nhân hóa tắt, danh mục/mục đích trống và nhóm đầu tiên trong catalog. Không sửa tài khoản cá nhân người dùng.
- Mobile phân biệt đúng trường hợp chưa thiết lập trên với lỗi server/auth/network; không biến mọi 404 hoặc lỗi API thành dữ liệu mặc định thành công.
- Upload avatar PNG hợp lệ trả 500 / An unexpected error occurred. Chưa chẩn đoán/sửa BE; không có ảnh test upload thành công để xóa.
- Staff demo đăng nhập với mật khẩu đã xác nhận vẫn trả 401 / Invalid email or password. Không reset mật khẩu, không thay phân quyền, chưa xác minh được API Staff live.
- Không lưu token trong báo cáo. API live đã dừng theo yêu cầu; người dùng sẽ test tiếp.

## Preview

- [Tab Tôi](../../build/profile-preview/profile.png)
- [Sửa hồ sơ](../../build/profile-preview/edit-profile.png)
- [Sở thích](../../build/profile-preview/preferences.png)
- [Tổng hợp](../../build/profile-preview/summary.png)
