# Đồng nhất giao diện Visitor và Staff

## Phạm vi

- Dùng chung màu từ `wayflo_design_tokens.dart`; các tên cũ AppColors/ReferenceStyle là alias.
- Lề trang 20, control 14, card 20, sheet 28; nút chính mặc định chỉ chữ và vùng bấm ít nhất 48.
- Staff: thẻ ca gọn, trạng thái đang trực xanh lá, sắp bắt đầu cam, hoàn thành/hủy xám, vắng mặt đỏ. Nhãn bàn giao chờ cam, từ chối đỏ, đã nhận xám. Hàng bàn giao không có hình minh họa lớn.
- Chi tiết: ảnh thật từ API ở đầu, sau đó tên, vị trí/thời gian, nội dung, hành động. Ảnh dùng tỷ lệ 8:5 trên điện thoại, giới hạn chiều cao 160–280 trên màn rộng. Giữ bố cục ảnh sát mép ở chi tiết POI.
- Bản đồ: cùng thanh kéo và bóng/bo góc panel; panel thu gọn vẫn dưới 130 ở cỡ chữ thường. Không đổi gesture, camera hoặc request chỉ đường.
- Auth: lỗi request đăng nhập/đăng ký hiển thị trong form, không che nội dung bằng overlay. Lỗi sai thông tin đăng nhập vẫn gắn với ô mật khẩu. Nút mắt vẫn độc lập từng trường.
- Rỗng/lỗi/chưa hỗ trợ dùng AppStatePanel/AppInlineNotice, giữ callback thử lại thực; không bổ sung dữ liệu mẫu.
- Tài khoản: hàng mục chỉ chữ và chevron, bỏ icon trang trí; đăng xuất dùng nút viền nhẹ. Cài đặt chưa kết nối dùng nhãn “Chưa hỗ trợ”, không có công tắc giả.

## Luồng kiểm tra trên APK USB

1. Visitor: mở Tài khoản → thông tin cá nhân/sở thích/cá nhân hóa/cài đặt. Kiểm tra điều hướng quay lại, nội dung không bị cắt. Thử chữ hệ thống lớn và bàn phím.
2. Đăng xuất → đăng nhập sai mật khẩu; lỗi phải rõ, không che form. Thử request khi BE mất kết nối rồi khôi phục. Đăng ký vẫn kiểm tra đủ bốn trường và điều khoản trước gọi API. Thử Google hủy/không kết nối.
3. Mở tòa nhà → kéo bảng chi tiết → xem ảnh, địa chỉ, giới thiệu, cửa hàng. Mở POI từ danh sách/tìm kiếm/đã lưu và từ Staff; vuốt gallery, xem giờ mở cửa, mở bản đồ đúng POI.
4. Sự kiện → chọn tòa → lọc/tìm kiếm → mở chi tiết. Ảnh, tên, địa điểm, thời gian và mô tả phải đọc được; nút đóng và xem địa điểm vẫn hoạt động.
5. Bản đồ 3D → chọn POI → kéo bảng → tạo lộ trình → thu gọn/mở rộng → bắt đầu → trước/tiếp → đến nơi. Không tự hủy đường khi kéo panel. Nút tầng, định vị và kiểu bản đồ vẫn hoạt động.
6. Staff → Ca trực: xem cả ca đang trực, sắp tới, hoàn thành và vắng/hủy; màu trạng thái giống nhau giữa danh sách và chi tiết. Mở bàn giao nhận/gửi, đọc ghi chú, thử nhận hoặc từ chối có lý do trên dữ liệu thật được phép test.
7. Kiểm tra màn rỗng/lỗi: tìm không có kết quả, tòa chưa có sự kiện, lỗi tải và thử lại. Ưu đãi/chat/thông báo chưa có API phải giải thích trung thực, không có thành công giả.

Lưu ý: nhận/từ chối bàn giao, bắt đầu/kết thúc ca thay đổi BE thật. Không dùng cùng một bản ghi để test hai nhánh loại trừ nhau. Duy trì USB + adb reverse 8080 cho BE/ảnh local; Internet vẫn cần cho bản đồ ngoài trời và Google.

## Kiểm chứng

- Flutter tests: 434 passed, 2 skipped.
- 15 test mới: alias màu, callback thử lại, nút chữ, hàng tài khoản, 5 trạng thái ca và cài đặt 320px tại text scale 1/1.5/2.
- Render và xem ảnh Staff chi tiết ca, hồ sơ và cài đặt; 28 test bố cục hiện có cho Staff/profile/settings đều pass.
- Phân tích toàn repo không có lỗi biên dịch; còn 5 cảnh báo/info có từ trước ở preferences_page.dart và sky_glass_entry_ui_test.dart.
- Hình ảnh/dữ liệu trong widget tests là fixture kiểm thử, không phải runtime mock.
