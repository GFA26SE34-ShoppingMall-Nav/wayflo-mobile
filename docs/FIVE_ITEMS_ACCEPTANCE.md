# Checklist nghiệm thu 5 mục BE–Mobile

Chuẩn bị: BE chạy, điện thoại mở bản APK mới. Bản bàn giao dùng USB `localhost:8080` nên giữ cáp và adb reverse. Cần 1 Visitor, 1 Staff đã phân công tòa nhà; để thử đổi mật khẩu lần đầu cần Staff còn cờ mustChangePassword. Không gửi mật khẩu/token vào chat hoặc log.

## 1. Phiên Staff

1. Đăng nhập Staff yêu cầu đổi mật khẩu → trang đổi mật khẩu; Back không bỏ qua.
2. Bấm từng mắt → chỉ ô tương ứng hiện/ẩn.
3. Bỏ trống, mật khẩu ngắn, xác nhận không khớp → báo validation, chưa gửi POST.
4. Sai mật khẩu cũ → báo lỗi, giữ input; sửa lại được.
5. Đổi thành công → xóa access/refresh local, về Login có thông báo dùng mật khẩu mới; Back không trở về Staff cũ.
6. Đăng nhập bằng mật khẩu mới → vào workspace nếu phân công/quyền hợp lệ; mở lại app không yêu cầu đổi lại.
7. Bấm gửi liên tục → chỉ một request đang chạy. Nếu việc xóa session local lỗi sau khi POST thành công, nút thử lại chỉ xóa phiên, không POST đổi lại.
8. Nếu gặp PASSWORD_CHANGE_REQUIRED từ phiên cũ → thông báo yêu cầu đăng nhập lại, không ghi nhầm là thiếu quyền. FORBIDDEN thật vẫn yêu cầu liên hệ quản lý.

## 2. Kết nối/cấu hình

1. USB: chạy script USB hoặc adb reverse → đăng nhập/tải dữ liệu được. Rút cáp làm mất tunnel có thể mất kết nối, không phải app tự chuyển sang Wi-Fi.
2. Wi-Fi: đặt IP LAN thật vào file Wi-Fi, build lại, cùng mạng → rút USB vẫn tải được. Không sửa JSON rồi kỳ vọng APK cũ tự đổi URL.
3. Emulator: profile 10.0.2.2 → kết nối BE trên máy.
4. Production: HTTP bị từ chối; chỉ build với URL HTTPS production thật khi được cấp.
5. Dừng BE/ngắt mạng → thông báo lỗi và thử lại; bật lại BE/mạng → tải lại được.

## 3. POI và bộ lọc

1. Visitor → tòa nhà → Cửa hàng & tiện ích: ảnh chính đúng dữ liệu BE; thiếu URL/ảnh lỗi có fallback, không crash.
2. POI có nhiều ảnh → mở chi tiết và vuốt gallery, số ảnh đổi đúng; brand/rating chỉ xuất hiện khi BE có dữ liệu.
3. Staff → quản lý POI → chi tiết: ảnh, brand/rating từ BE; không xuất hiện nút sửa hay xin quyền PATCH.
4. Tìm tên, lọc tầng/danh mục → server nhận keyword/floorId/categoryId; danh sách và tổng là kết quả server, không chỉ lọc trang đã tải.
5. Xem thêm → nối trang, không trùng POI. Sau đó đổi filter/search → quay lại page 0; request cũ về muộn không ghi đè.
6. Xóa tìm kiếm/chọn Tất cả → tải lại; không kết quả → empty state; lỗi → thử lại. Visitor không có filter xem POI ẩn.
7. POI chưa có context tòa nhà/tên tầng → ghi chưa cập nhật, không hiện UUID như tên tầng và không chỉ đường sai tòa.

## 4. Sự kiện live

1. Visitor Home → Sự kiện → chỉ sự kiện đã công bố ONGOING/UPCOMING từ các tòa nhà đã tải; không hiện mẫu khi feed rỗng/lỗi.
2. Tất cả/Đang diễn ra/Sắp diễn ra và tìm không dấu → lọc đúng; banner, nội dung, tòa nhà, thời gian lấy từ feed.
3. Mở sự kiện → xem chi tiết, đóng trở về. Sự kiện có POI → Xem địa điểm tổ chức → chi tiết POI đúng; map chỉ mở nếu đã đặt và có context hợp lệ.
4. Sự kiện BUILDING không có POI → không hiện nút dẫn tới một POI giả.
5. Một tòa nhà lỗi → giữ sự kiện các tòa còn lại và cảnh báo phần lỗi. Tất cả lỗi → Thử lại. Feed rỗng → Chưa có sự kiện.
6. Home → ô tìm kiếm → gõ tên sự kiện không dấu → thấy sự kiện live, không phải demo. Lỗi feed không làm kẹt refresh hoặc tìm địa điểm.
7. Staff không được tự gắn vào feed dành Visitor; không nới quyền BE để hết 403.

Để có dữ liệu test, Manager/POI Owner cần công bố một sự kiện hợp lệ. Task này không tự tạo/publish sự kiện hoặc sửa thời gian dữ liệu thật.

## 5. Route mode / sở thích

1. Tài khoản chưa có route preference → mặc định FASTEST, lưu sở thích không bị lỗi enum.
2. Dữ liệu legacy ELEVATOR/STAIRS/không hợp lệ → đọc/lưu fallback FASTEST; giữ category UUID và sở thích khác.
3. Tài khoản ACCESSIBLE hoặc FEWEST_TRANSFERS → sửa sở thích khác, lưu, mở lại → giữ đúng mã, không bị reset về FASTEST.
4. Tạo route theo 3 chế độ hợp lệ → request dùng đúng FASTEST/ACCESSIBLE/FEWEST_TRANSFERS. Khả năng có đường phụ thuộc geometry/connectors/blocks BE.

Ghi kết quả theo mục: bước, kết quả mong đợi, thực tế, ảnh lỗi (che mật khẩu), thời điểm. Test tự động dùng mock/fixture; checklist trên là nghiệm thu end-to-end cần bạn chạy với dữ liệu thật.
