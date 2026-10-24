# WayFlo — UI Visitor theo sitemap đã duyệt

## Phạm vi

Tái sử dụng các màn auth, thiết lập trải nghiệm, hồ sơ, sheet tòa nhà và bản đồ 3D đang có. Không đổi backend, DB, đăng nhập hay refresh token. Bộ component mới lấy màu từ `AppColors`, dùng thẻ trắng bo góc, nền nhạt và hành động chính màu xanh.

## Các điểm vào

| Vị trí | Hành vi |
| --- | --- |
| Bản đồ | Giữ map instance khi chuyển tab; vị trí hiện tại và chỉ đường giữ nguyên |
| Ô tìm kiếm trên bản đồ | Một ô chung tìm tòa nhà và POI; kết quả chia nhóm Tòa nhà / Cửa hàng & tiện ích; danh mục là hàng lọc ngang, Tất cả tìm cả hai |
| Marker | Mở thẻ thu gọn; kéo lên xem chi tiết, kéo xuống đóng |
| Xem bản đồ 3D | Dùng màn MapLibre 3D hiện có của repo, không thêm WebView song song |
| Chi tiết POI | Tên, mô tả, vị trí có tên nếu API cung cấp; lưu/bỏ lưu; mở 3D khi đủ dữ liệu |
| Trợ lý | Chat demo với bong bóng tin nhắn, đang trả lời, gửi lại và hội thoại mới; không mở tìm địa điểm |
| Ưu đãi | Màn chờ dữ liệu; không hiển thị khuyến mãi hoặc số lượng giả |
| Đã lưu | Hai nhóm tòa nhà/địa điểm; đọc cùng key tòa nhà mà nút tim hiện có sử dụng |
| Tôi | Giữ hồ sơ, sửa tài khoản, avatar, sở thích và đăng xuất hiện có |

Nút Back từ các tab phụ quay về bản đồ. Bàn phím mở thì ẩn thanh tab để dành không gian nhập và danh sách kết quả. Các tab đã mở được giữ state; Đã lưu tải lại khi quay vào tab.

Cập nhật 10/10/2026: thanh điều hướng còn 5 tab: Bản đồ, Trợ lý, Ưu đãi, Đã lưu, Tôi. Màn tìm kiếm không tự bật bàn phím. Một ô nhập dùng chung cho tòa nhà và POI, không đổi ô khi chọn bộ lọc. Danh mục tải từ API thật và hiển thị gọn trên một hàng cuộn ngang, không dùng combobox. Tòa nhà lọc theo tên/địa chỉ trên dữ liệu đã tải; POI tìm qua API với debounce 350 ms, loại bỏ phản hồi cũ và phân trang. Lỗi POI không che kết quả tòa nhà.

## Hợp đồng API đã đối chiếu với source BE

- Tòa nhà: `GET /api/v1/buildings/search?page=0&size=100`, đọc `data.content` và các trang tiếp theo. Prefix `/api/v1/buildings` giữ nguyên để các API indoor hiện có không bị đổi đường dẫn.
- Tìm POI: `GET /api/v1/pois/search?keyword=...&page=0&size=20`, đọc `data.content` và `data.last`.
- Danh mục: `GET /api/v1/poi-categories`. Chọn danh mục gọi `/api/v1/pois/search?categoryId=...&page=0&size=20` không cần keyword; nhập tên sẽ kết hợp keyword với categoryId, kể cả khi phân trang.
- POI hiện trả `poiId`, `poiName`, `floorId`, `spaceId`, `description`, `placed`, nhưng **chưa trả `buildingId`, `buildingName`, `floorName`**.
- Vì thế hiện chưa thể đi tự động từ kết quả tìm toàn hệ thống vào đúng tòa nhà. UI vẫn mở chi tiết POI, không hiển thị UUID thay tên, và vô hiệu hóa nút 3D kèm giải thích.
- Khi BE bổ sung các trường trên, UI đã hỗ trợ đọc chúng, lấy tòa nhà tại `GET /api/v1/buildings/{buildingId}`, rồi mở màn 3D và tìm POI đúng ID trong phiên bản map hiện tại. Không tự suy đoán tòa nhà từ ID tầng.
- Không gọi endpoint tìm POI theo tòa nhà dành cho Staff/Manager bằng role Visitor.

## Các chức năng (*) chưa kết nối dịch vụ

- Báo cáo sự cố POI: mở từ chi tiết tìm kiếm/đã lưu và sheet bản đồ 3D. Form điền sẵn ngữ cảnh POI, chọn loại sự cố, mô tả bắt buộc, chụp/chọn tối đa 3 ảnh (5 MB/ảnh), xem trước/xóa ảnh. Gửi mẫu chỉ kiểm tra form và giải thích chưa gửi máy chủ; giữ bản nháp. Rời trang có dữ liệu phải xác nhận bỏ. Chưa lưu báo cáo, upload ảnh hoặc nối luồng Staff.

- AI: theo yêu cầu dùng mock data, tab Trợ lý là hội thoại demo (hiển thị nhãn Bản demo / Phản hồi mẫu). Không truy vấn vị trí thật hoặc xác nhận cửa hàng/tuyến thực tế. Sender có thể thay bằng API hội thoại sau này; hiện service AI chưa có endpoint chat. Các gợi ý gửi tin nhắn vào hội thoại, không mở tìm kiếm.
- Ưu đãi: theo yêu cầu ngày 10/10, mặc định dùng 4 chương trình `visitorDemoOffers`; nhãn demo xuất hiện ở danh sách và chi tiết, không thể đổi ưu đãi thật. Dữ liệu từ adapter thật có thể truyền qua `offers`; `isDemo` mặc định false.
- Sự kiện: catalog mẫu dùng chung trang Sự kiện và tìm kiếm chung, có nhãn dữ liệu mẫu.
- Cài đặt/thông báo: trang xem trước với công tắc giữ trong phiên trang; không bật thông báo hoặc thay đổi điều hướng thật. Chi tiết nguồn API/mock xem `VISITOR_DATA_STATUS.md`.
- QR điểm xuất phát: có điểm vào và sheet giải thích; chưa mở camera/giả định cấu trúc QR khi chưa có hợp đồng dữ liệu.
- Bookmark: chỉ lưu thiết bị, chưa đồng bộ tài khoản. Key hiện có `wayflo_saved_map_buildings`; POI mới `wayflo_saved_pois_v1`. Đây không phải lịch sử riêng theo tài khoản. Xóa dữ liệu ứng dụng sẽ mất bookmark.

## Kiểm thử

Test mới kiểm tra DTO, phân trang tòa nhà, bookmark, debounce, response cũ đến sau, retry, tải thêm, điều hướng chi tiết, nút 3D thiếu dữ liệu, màn nhỏ và cỡ chữ lớn. Test 3D kiểm tra mở đúng tầng/POI từ điểm vào ngoài.

Kết quả ngày 09/10/2026: `flutter analyze --no-pub` không có lỗi; toàn bộ **94 test** đạt; build APK debug Android thành công. Đã render và xem trực tiếp UI các màn mới để chỉnh bố cục. Chưa kiểm thử API live bằng tài khoản Visitor và chưa đánh giá trực tiếp UI trên điện thoại ở lượt triển khai này.

Nút `AppPrimaryButton` dùng chung đã được chỉnh để nội dung xuống dòng và chiều cao tăng khi chữ lớn, tránh tràn ngang. Hai nhóm trong Đã lưu dùng nút co giãn theo chiều rộng. Các màn mới đều được kiểm tra ở 320 × 640 và 740 × 360 với text scale 1.3.

Trên Windows, dấu `&` trong `BE&AI` có thể làm lỗi hook build Flutter. Có thể dùng ổ ảo Y trỏ cùng thư mục (không sao chép source):

```powershell
subst Y: 'C:\Users\huybe\Desktop\BE&AI'
Set-Location Y:\wayflo-mobile
flutter analyze --no-pub
flutter test --no-pub
```

Chỉ tạo ổ Y nếu chưa được dùng. Không xóa ổ ảo khi Flutter còn chạy từ đó.

## Checklist trên máy thật

1. Đăng nhập Visitor; chuyển đủ 5 tab; quay lại map không tạo lại bản đồ.
2. Ô tìm tòa nhà → chọn → sheet mở rộng; Back hoặc kéo xuống đóng.
3. Ô tìm kiếm trên map → chọn danh mục → nhập tên POI → chi tiết → lưu → tab Đã lưu → mở lại → bỏ lưu.
4. Ngắt mạng → tìm POI → lỗi/thử lại; không tự đăng xuất vì lỗi UI tìm kiếm.
5. Mở 3D → chọn tầng → tìm POI; kiểm tra các chức năng cũ không bị thay đổi.
6. Các màn AI, ưu đãi, QR phải thể hiện rõ chưa kết nối, không trình bày là dịch vụ đã hoạt động.
