# WayFlo Mobile — quy chuẩn giao diện, bản chờ duyệt

Ngày: 16/10/2026. Nguồn tham khảo FE `origin/develop` commit `53ef9ae`.
Đối chiếu: `wayflo-theme.css`, `OwnerDashboard.module.css`, `OwnerShell.tsx`,
`owner/ui.tsx`, `primary-buttons.css`, `dashboard-effects.css`.

## Phạm vi đợt này

- Bổ sung bản token Dart để review, không sửa file gốc trong Downloads.
- Giữ nguyên nhóm token gốc; thêm các nhóm còn thiếu và chú thích vùng chạm.
- Lưu nguyên bản 13 ảnh người dùng cung cấp, đổi tên ASCII để tham chiếu ổn định.
- Chưa import token vào app, chưa đăng ký ảnh ở pubspec, chưa đổi màn hình.
- Không sửa API, quyền, dữ liệu, luồng ca/bàn giao, cấu hình Wi-Fi hoặc bản đồ.
- Đây là đề xuất để duyệt, không phải tuyên bố đã render đẹp ở mọi trang.

## Các quyết định thiết kế đề xuất

1. Mọi khối điều khiển/card/ảnh/badge/modal bo 8; mục segmented bên trong bo 4.
   Avatar, chấm trạng thái, spinner, switch/progress giữ hình tròn phù hợp.
2. Primary xanh gradient/chữ trắng; secondary kính xanh nhạt/chữ xanh đen;
   soft nền tint; danger đỏ nhạt; text/link không có nền. Không đổi tất cả nút
   thành secondary. Viền và lớp gradient phải cùng hình dạng, tránh góc trắng.
3. Giữ Geist đã có trên Mobile; Owner Web dùng Inter trong scope riêng.
   Token gốc kế thừa font app; Theme/component sau này phải đặt Geist nhất quán.
4. Primary gradient 2 màu + lớp sáng là chuyển thể nhẹ, không sao mọi hiệu ứng
   inset/hover của Web. Nút 48 min, nút lọc 44 min; chiều cao được tăng theo chữ.
5. Nền ảnh cố định sau nội dung; không lặp, không parallax, không blur toàn trang.
   Card/form trắng đặc để bảo đảm đọc được; kính chỉ cho thanh nổi có nền kiểm soát.
6. Dùng màu trạng thái đậm cho chữ; màu dashboard tăng/giảm gốc dùng trang trí.
7. AppBar tối thiểu 56, bottom nav tối thiểu 64, cộng safe area riêng.
   Screen chi tiết/form có Back, không thêm bottom nav của màn gốc.
8. Animation 120/180/280ms; tắt khi giảm chuyển động. Không dựng lại map/tab
   hoặc gọi API chỉ để chạy animation.
9. Không cap text scale; kiểm tra 320/390px, chữ thường/lớn, bàn phím và ngang.
10. Pagination vẽ 36 nhưng hit area mỗi nút >=44. Segmented: visual item 36,
    mỗi mục có hit area >=44; khoảng hit không chồng nhau. Filter 44 là tối thiểu.

## Bảng ảnh và phân công

| ID | Tên nguồn | Tên lưu | Dùng đề xuất |
|---|---|---|---|
| B01 | Góc sảnh kính trắng thanh nhã-4.png | atrium-corner-portrait.png | Chi tiết tòa nhà, danh sách cửa hàng Visitor/Staff; minh họa phía trên phải |
| B02 | Làn sóng kính xanh dịu-8.png | soft-waves-portrait.png | Sự kiện, bàn giao nhận/gửi; chi tiết dữ liệu đặt trên card trắng |
| B03 | Nền kính băng xanh nhạt-7.png | ice-glass-landscape.png | Header rộng, tablet/ngang của danh sách, ca trực, hồ sơ |
| B04 | Nền kính xanh băng tối giản-5.png | ice-minimal-portrait.png | Login, OTP, đổi mật khẩu, form hồ sơ, tạo bàn giao, báo sự cố, thiết lập lộ trình |
| B05 | Nền kính xanh dịu cho ứng dụng-1.png | app-soft-blue-portrait.png | Nền mặc định: tìm kiếm, tài khoản, sở thích, ca trực, quản lý/chặn lối đi |
| B06 | Sảnh mua sắm kính ngập sáng-5.png | atrium-light-landscape.png | Header ngang chi tiết tòa nhà/danh sách địa điểm |
| B07 | Tòa nhà mua sắm trắng trên kính-6.png | mall-heart-portrait.png | Đã lưu, nhất là trạng thái chưa lưu địa điểm |
| B08 | Trung tâm mua sắm kính giữa mây-2.png | mall-cloud-landscape.png | Header rộng chào mừng/tổng quan Staff |
| B09 | Trung tâm mua sắm pha lê-1.png | mall-crystal-portrait.png | Onboarding, bắt đầu thiết lập, tổng quan Staff |
| B10 | Túi kính và vé xanh-4.png | bag-ticket-landscape.png | Banner ngang Ưu đãi; không đặt sau toàn danh sách |
| B11 | Túi mua sắm kính băng giá-3.png | bag-ice-portrait.png | Ưu đãi/chi tiết ưu đãi khi dịch vụ có dữ liệu |
| B12 | Vòng lặp thủy tinh phát sáng-3.png | glass-loop-landscape.png | Header ngang Trợ lý, tổng hợp cá nhân hóa |
| B13 | Vòng thủy tinh xanh nơi góc trời-2.png | glass-loop-portrait.png | Trợ lý, AI hiểu gì về bạn, hoàn tất thiết lập |

Tên nguồn -> asset có kiểm tra SHA-256 trong `background-manifest.json`.
13 ảnh PNG khoảng 21 MB tổng cộng: chỉ lưu bản review, chưa tăng dung lượng APK.
Trước khi đưa runtime, nén bản dẫn xuất WebP theo từng khung, so chất lượng và
decode theo kích thước màn hình; giữ bản nguồn. Không tự crop mất minh họa.

## Phân bổ theo từng file trang hiện tại

| File / màn | Nền đề xuất | Lưu ý nghiệp vụ |
|---|---|---|
| `splash_page.dart` | B05 | Giữ khôi phục phiên, phân vai, retry; không tăng thời gian chờ |
| `onboarding_page.dart` | B09 / B08 ngang | Không nhầm minh họa với bản đồ thật |
| `login_page.dart` | B04 | Email/mật khẩu và Google giữ quy trình xác thực |
| `register_page.dart` | B04 | Rule mật khẩu, điều khoản, OTP giữ nguyên |
| `register_otp_page.dart` | B04 | Dán OTP, đếm thời gian và gửi lại không đổi |
| `forgot_password_page.dart` | B04 | Không tự báo gửi email thành công khi API lỗi |
| `otp_verification_page.dart` | B04 | Giữ token/reset flow |
| `reset_password_page.dart` | B04 | Giữ xác nhận mật khẩu, gửi API |
| `experience_setup_intro_page.dart` | B09 | Bắt đầu/Bỏ qua vẫn dễ thấy |
| `user_type_page.dart` | B05 | Giữ ID lựa chọn BE, không biến thành chọn role Staff |
| `visit_purpose_page.dart` | B05 | Giữ draft/chọn-bỏ chọn |
| `preferences_page.dart` | B05 | Danh mục thật, chọn nhiều, trạng thái loading/error |
| `location_permission_page.dart` | B04 | Không giả quyền GPS, cho phép xử lý từ chối |
| `profile_ready_page.dart` | B13 | Hoàn tất/lưu theo nghiệp vụ hiện tại |
| `home_page.dart` | Không phủ canvas map; panel dùng B05 khi phù hợp | Không tự mở thẻ tòa nhà; bấm marker mới mở chi tiết; giữ camera khi Back |
| `building_search_page.dart` | B05 | Kết quả/lịch sử, debounce và API giữ nguyên |
| `building_details_sheet.dart` / `BuildingDetailsPage` | B01 / B06 ngang | Gallery thật, favorite thật, chỉ đường, website và 3D |
| `building_details_sheet.dart` / sheet còn dùng từ search/saved | Nền trắng, nhấn B05 rất nhẹ nếu đủ đọc | Không tự đổi luồng search/saved trong đợt token |
| `building_3d_page.dart` Visitor/Staff | Canvas giữ nền viewer; sheet trắng | Không dùng PNG minh họa thay mô hình; giữ tầng, POI, route |
| `building_poi_list_page.dart` Visitor/Staff | B01 / B06 ngang | Hai filter gọn Visitor, ba filter Staff; query/phân trang phía BE |
| `poi_search_page.dart` | B05 | Có code nhưng chưa thấy luồng mở trực tiếp; không tự thêm entry |
| `visitor_poi_detail_page.dart` | B05 | Ảnh/giờ/địa điểm/favorite từ dữ liệu thật |
| `poi_incident_report_page.dart` | B04 | API chưa có, không giả gửi thành công; giữ cảnh báo bản nháp |
| `route_setup_page.dart` | B04 | Giữ điểm đi/đến, mode, request route và lỗi |
| `poi_picker_page.dart` | B05 | Chọn POI thuộc bản đồ/tầng hợp lệ |
| `visitor_events_page.dart` / list | B02 | Scope tòa nhà, lọc, tìm kiếm và trạng thái BE |
| `visitor_events_page.dart` / event sheet | Trắng; B02 chỉ header nếu phù hợp | Nội dung sự kiện thật, mở địa điểm tổ chức |
| `visitor_events_page.dart` / `VisitorEventPoiPage` | Theo chi tiết POI B05 | Trang chuyển tiếp fetch venue; giữ retry/loading |
| `visitor_assistant_page.dart` | B13 / B12 ngang | Chat chưa có dịch vụ; không thêm câu trả lời AI giả |
| `visitor_discovery_pages.dart` / offers | B11 / B10 banner ngang | Không tạo voucher/ưu đãi giả vì chưa có API |
| `offer_detail_page.dart` | B11 rất nhẹ, nội dung trắng | Chỉ hiện khi có nguồn dữ liệu hợp lệ; chưa có luồng thật từ tab |
| `saved_places_page.dart` | B07 | Hai nhóm building/POI, thao tác favorite thật |
| `profile_page.dart` | B05 | Phân biệt thông tin account, sở thích và trạng thái thiếu dữ liệu |
| `edit_profile_page.dart` Visitor/Staff | B04 | Giữ cập nhật tài khoản, upload/xóa avatar |
| `edit_preferences_page.dart` | B04 | Giữ trạng thái lựa chọn/lưu API |
| `personalization_summary_page.dart` | B13 / B12 ngang | Tóm tắt sở thích đã cung cấp, không giả suy luận AI |
| `visitor_preview_settings_page.dart` / map | B05 | Chỉ thông tin, chưa nối cấu hình/giọng nói; không bật switch giả |
| `visitor_preview_settings_page.dart` / notifications Visitor/Staff | B05 | Chưa có push/inbox/preferences API, không tạo thông báo giả |
| `staff_home_page.dart` / Tổng quan | B09 / B08 ngang | Tòa nhà được phân công, ca hôm nay và pending handover thật |
| `staff_home_page.dart` / Bản đồ | Giữ canvas map | Không thay map bằng ảnh |
| `staff_home_page.dart` / Ca trực | B05 / B03 ngang | Filter trạng thái/ngày/loại ca theo code hiện có |
| `staff_home_page.dart` / Bàn giao | B02 | Giữ nhận/gửi, chọn ca, quyền tạo theo ca |
| `staff_home_page.dart` / Tài khoản | B05 | Role và tòa nhà được phân công; thông báo/shared profile |
| `staff_home_page.dart` / gate lỗi | B05 | Không bypass quyền hoặc phân công, giữ retry/logout |
| `staff_shift_pages.dart` / Chi tiết ca | B05 | Chỉ bắt đầu SCHEDULED; kết thúc theo quyền/trạng thái IN_PROGRESS |
| `staff_shift_pages.dart` / Bàn giao nhận/gửi | B02 | Phản hồi chỉ PENDING; nhận/gửi là hai ngữ cảnh riêng |
| `staff_shift_pages.dart` / Tạo biên bản | B04 | Ca tiếp nhận, ghi chú, validation, submit theo BE |
| `staff_operations_page.dart` / danh sách | B05 | Đang chặn/tất cả, floor filter; không biến thành danh sách báo sự cố Visitor chưa có API |
| `staff_operations_page.dart` / chi tiết chặn | B05 | Giữ lý do, thời gian, người ghi nhận và gỡ chặn thật |
| `quick_block_sheet.dart` | Trắng, không ảnh dày phía sau form | Chọn phòng/thang, tầng, lý do, thời hạn và xác nhận |
| `staff_poi_detail_page.dart` | B05 | Hiện thông tin/định vị; không tự thêm quyền sửa POI |
| `staff_password_change_page.dart` | B04 | Ba mắt độc lập, bắt buộc đổi mật khẩu theo account |
| `staff_activation_page.dart` | B04 | Chưa có entry được nối từ các trang hiện tại; không tự thêm luồng |

## Hiểu nghiệp vụ cần bạn review

### Visitor

- Đăng nhập/Google/đăng ký/OTP và cá nhân hóa giữ nguyên API/ID lựa chọn.
- Bản đồ ngoài trời và bản đồ trong nhà là hai ngữ cảnh; GPS không tự trở thành
  vị trí chính xác trong tòa nhà. QR và voice chưa có thì vẫn thông báo chưa hỗ trợ.
- Bấm marker đã mở trang chi tiết riêng, Back giữ map. Chỉ đường ngoài trời đưa
  về map; chỉ đường trong nhà cần chọn điểm xuất phát hợp lệ.
- Gallery/POI/event/favorite là dữ liệu BE thật; nền minh họa không làm dữ liệu giả.
- Chat, ưu đãi, gửi incident và notification/settings chưa hoàn chỉnh: không vẽ
  công tắc hoạt động hoặc thông báo gửi thành công khi không có tích hợp.

### Staff

- Phải có role, quyền và phân công building phù hợp; không vượt gate bằng UI.
- Ca trực phải dùng trạng thái mới nhất; hành động chỉ hiện/cho bấm khi hợp lệ.
- Theo code hiện tại, cả chấp nhận và không đồng ý bàn giao đều bắt đầu ca tiếp
  nhận. Giữ nguyên và giải thích trong xác nhận; nếu muốn thay nghiệp vụ phải có
  yêu cầu riêng, không tự sửa trong redesign.
- Tạo/gửi bàn giao gắn ca hiện tại/ca tiếp nhận, lỗi không làm mất nội dung nhập.
- Chặn/gỡ chặn tác động routing thật, cần xác nhận và cập nhật theo API.
- Mobile Staff hiện không phải màn quản lý tạo/phân bổ ca; không thêm chức năng
  của Manager/Owner trong quá trình làm giao diện Staff.

## Tiêu chí trước khi duyệt từng trang

- Ảnh không che chữ/CTA; vùng trang trí không bị kéo méo khi bàn phím mở.
- Nút/viền/gradient cùng bo 8; trạng thái loading/disabled dễ hiểu và đủ tương phản.
- Từng hit area >=44, text scaling không tràn, header/footer cộng safe area.
- Check trắng/card trên ảnh thực tế; nếu độ tương phản chưa đủ thì tăng lớp nền
  riêng cho nội dung, không đổi độ mờ toàn bộ ảnh theo cảm tính.
- Loading/empty/error/offline/success đều phản ánh trạng thái thật.
- Chụp cùng trang 320/390px và ngang, thử Back, keyboard, giữ scroll/tab/map.
- Sau duyệt mới tạo widget/theme dùng chung, đăng ký asset và sửa từng trang theo
  thứ tự người dùng chọn. Không đổi toàn hệ thống, không push/build đợt này.

## Các lựa chọn cần chốt

1. Duyệt bo 8 cho mọi khối (khác nút viên thuốc đang chạy).
2. Duyệt primary xanh / secondary xanh nhạt / danger đỏ nhạt, không chỉ một màu.
3. Duyệt giữ Geist trên Mobile hay muốn đồng font Inter như Owner.
4. Duyệt bảng nền trên; ảnh ngang chỉ làm header/tablet, nền dọc cho điện thoại.
5. Duyệt typography/spacing gốc và các token mở rộng trong file Dart đi kèm.
