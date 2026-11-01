# WayFlo — Visitor Screen Flow & Architecture Mapping (PRD)
**Ngày:** 29/10/2026 · **Phạm vi:** Flutter mobile working tree hiện tại · **Role:** VISITOR
**Loại tài liệu:** mapping hiện trạng + hợp đồng sản phẩm đích, không phải xác nhận toàn bộ đã triển khai hoặc kiểm thử live.

| Quy ước | Ý nghĩa |
|---|---|
| Có | Có widget/nhánh state trong source đã rà; không đồng nghĩa mọi đường vào đã nối hoặc API đã test live. |
| Có một phần / khoảng trống | Có luồng hoặc component nhưng cần hoàn thiện hành vi được ghi rõ. |
| Yêu cầu | Hành vi đích của PRD; chưa xác nhận có UI tương ứng. |
| Route trong tài liệu | Logical route ID đề xuất. App đang dùng Navigator/MaterialPageRoute, app/router/temp.dart chưa là registry thật. Không coi các path dưới đây là deep link đã đăng ký. |
| Page / tab / state / overlay / system | Phân biệt màn thật, trạng thái của cùng màn, thành phần phủ và màn do hệ điều hành quản lý; không tạo một Page Flutter cho mọi dòng. |
| Visitor auth | Guest/anonymous chỉ được mở tính năng public nếu BE và entry point cho phép; các mutation /me cần session. Không suy diễn Guest mode toàn app. |
| Thiết kế mới | Nút “Hoàn thành” và bố cục recap là đích mới nhất đang duyệt; source review hiện vẫn có CTA “Khám phá ngay”. |
| Cờ demo | SURVEY_RESET_EMAIL/REVISION chỉ dành bản test; không đưa email hardcoded hoặc reset ép khảo sát vào production. |

**Nguyên tắc HIG áp dụng:** giữ ngữ cảnh khi mở sheet, mỗi thời điểm một sheet chính; alert chỉ cho quyết định quan trọng; loading theo vùng trừ mutation phải khóa; Dynamic Type, Reduce Motion, VoiceOver, SafeArea và vùng chạm tối thiểu 44pt. Đây là yêu cầu thiết kế đích, không tuyên bố app hiện tuân thủ toàn bộ HIG.
Tham chiếu: [Apple Sheets](https://developer.apple.com/design/human-interface-guidelines/sheets), [Apple Alerts](https://developer.apple.com/design/human-interface-guidelines/alerts), [Apple Feedback](https://developer.apple.com/design/human-interface-guidelines/feedback).

## 1. SCREEN INVENTORY (Danh sách màn hình toàn bộ)
**91 logical destinations / UI states**, bao gồm màn public vào Visitor, modals, sheets, system và các trạng thái cần bổ sung. Năm tab hiện tại: **Bản đồ / Trợ lý / Ưu đãi / Đã lưu / Tôi**. Sự kiện và gợi ý là luồng phụ, không thêm tab chính.

| ID | Screen | Logical route | Loại / hiện trạng | Source tương ứng trong lib/features |
|---|---|---|---|---|
| V01 | Splash | `/splash` | Page · Có | splash/presentation/pages/splash_page.dart |
| V02 | Onboarding | `/onboarding` | Page · Có | onboarding/presentation/pages/onboarding_page.dart |
| V03 | Đăng nhập | `/auth/login` | Page · Có | authentication/presentation/pages/login_page.dart |
| V04 | Đăng ký | `/auth/register` | Page · Có | authentication/presentation/pages/register_page.dart |
| V05 | OTP đăng ký | `/auth/register/otp` | Page · Có | authentication/presentation/pages/register_otp_page.dart |
| V06 | Quên mật khẩu | `/auth/forgot-password` | Page · Có | authentication/presentation/pages/forgot_password_page.dart |
| V07 | OTP khôi phục | `/auth/reset/otp` | Page · Có | authentication/presentation/pages/otp_verification_page.dart |
| V08 | Đặt mật khẩu mới | `/auth/reset-password` | Page · Có | authentication/presentation/pages/reset_password_page.dart |
| V09 | Khảo sát: chào | `/setup/welcome` | Page · Có | personalization/presentation/pages/experience_setup_intro_page.dart |
| V10 | Khảo sát: nhóm người dùng | `/setup/user-type` | Page · Có | personalization/presentation/pages/user_type_page.dart |
| V11 | Khảo sát: mục đích | `/setup/visit-purpose` | Page · Có | personalization/presentation/pages/visit_purpose_page.dart |
| V12 | Khảo sát: sở thích | `/setup/interests` | Page · Có | personalization/presentation/pages/preferences_page.dart |
| V13 | Giới thiệu quyền vị trí | `/setup/location` | Page · Có | personalization/presentation/pages/location_permission_page.dart |
| V14 | Xem lại khảo sát | `/setup/review` | Page · Có; UI cuối đang duyệt | personalization/presentation/pages/profile_ready_page.dart |
| V15 | Đang lưu khảo sát | `/setup/saving-overlay` | Overlay · Có | personalization/presentation/pages/profile_ready_page.dart |
| V16 | Home: bản đồ ngoài nhà | `/home` | Tab · Có | home/presentation/pages/home_page.dart |
| V17 | Xem nhanh tòa nhà | `/buildings/:buildingId/preview` | Sheet · Có | building/presentation/widgets/map_building_preview.dart |
| V18 | Chi tiết tòa nhà | `/buildings/:buildingId` | Page/Sheet · Có | building/presentation/widgets/building_details_sheet.dart |
| V19 | Thư viện ảnh | `/media/gallery` | Fullscreen modal · Có | building/presentation/widgets/building_photo_gallery.dart; poi_gallery.dart |
| V20 | Danh mục cửa hàng theo tầng | `/buildings/:buildingId/pois` | Page · Có | building/presentation/pages/building_poi_list_page.dart |
| V21 | Bản đồ trong nhà 2D/3D | `/indoor/:buildingId` | Page · Có | building/presentation/pages/building_3d_page.dart |
| V22 | Danh sách trong bản đồ | `/indoor/:buildingId/directory-sheet` | Draggable Sheet · Có | building/presentation/pages/building_3d_page.dart |
| V23 | Chi tiết POI trên bản đồ | `/indoor/:buildingId/poi-sheet` | Sheet · Có | navigation/presentation/widgets/poi_detail_sheet.dart |
| V24 | Chi tiết POI đầy đủ | `/pois/:poiId` | Page · Có | visitor/presentation/visitor_poi_detail_page.dart |
| V25 | Kiosk/điểm bắt đầu | `/indoor/:buildingId/kiosk-sheet` | Sheet · Có | navigation/presentation/widgets/kiosk_sheet.dart |
| V26 | Hướng dẫn thao tác bản đồ | `/indoor/help` | Sheet · Có | building/presentation/pages/building_3d_page.dart |
| V27 | QR header chưa kết nối | `/indoor/qr-info` | Dialog · Có, khoảng trống | building/presentation/pages/building_3d_page.dart |
| V28 | Thiết lập lộ trình | `/route/setup` | Page · Có | navigation/presentation/pages/route_setup_page.dart |
| V29 | Chọn điểm đi | `/route/start-picker` | Page · Có | navigation/presentation/pages/poi_picker_page.dart |
| V30 | Quét QR | `/qr/scan` | Fullscreen modal/page · Có | start_point/presentation/qr_scan_page.dart |
| V31 | QR từ thư viện | `/qr/gallery` | System modal · Có | start_point/presentation/qr_scan_page.dart |
| V32 | Nhập mã điểm bắt đầu | `/qr/manual` | Inline mode · Có | start_point/presentation/qr_scan_page.dart |
| V33 | Nguồn QR từ trợ lý | `/assistant/qr-source-sheet` | Action sheet · Có | visitor/presentation/visitor_assistant_page.dart |
| V34 | Tổng quan tuyến trong nhà | `/route/overview` | Map state/sheet · Có | navigation/presentation/widgets/route_panels.dart |
| V35 | Dẫn đường trong nhà | `/route/guidance` | Map state · Có | navigation/presentation/controllers/route_controller.dart; widgets/route_panels.dart |
| V36 | Danh sách bước | `/route/steps-sheet` | Sheet · Có | navigation/presentation/widgets/route_panels.dart |
| V37 | Xác nhận chuyển tầng | `/route/floor-transition` | Context sheet · Yêu cầu | RouteController + đề xuất navigation coordinator |
| V38 | Xác định lại vị trí | `/route/relocalize` | Sheet · Yêu cầu | QrStartSource + RouteController |
| V39 | Cảnh báo tuyến bị chặn | `/route/blockage-sheet` | Notice/state · Có một phần | route_controller.dart; core/errors/route_notice.dart |
| V40 | Dừng chỉ đường | `/route/stop-dialog` | Dialog · Có | building_3d_page.dart; route_panels.dart |
| V41 | Đến đích trong nhà | `/route/arrived` | Completion state/sheet · Có một phần | route_panels.dart; event_journey_page.dart |
| V42 | Tuyến ngoài nhà | `/outdoor/route` | Home map state · Có | home/presentation/pages/home_page.dart |
| V43 | Bàn giao ngoài→trong nhà | `/journey/handoff` | Coordinator state · Có một phần | visitor/presentation/event_journey_page.dart |
| V44 | Tìm kiếm toàn hệ thống | `/search` | Page · Có | building/presentation/pages/building_search_page.dart |
| V45 | Bộ lọc danh mục tìm kiếm | `/search/categories-sheet` | Sheet · Có | search/presentation/search_discovery_ui.dart |
| V46 | Lịch sử tìm kiếm: xóa | `/search/recent-clear` | Inline action · Có | search/presentation/recent_searches_list.dart |
| V47 | Tìm POI trong building | `/buildings/:buildingId/search` | Page · Có | visitor/presentation/poi_search_page.dart |
| V48 | Ưu đãi | `/offers` | Tab/Page · Có | visitor/presentation/visitor_discovery_pages.dart |
| V49 | Ưu đãi trong tòa nhà | `/buildings/:buildingId/offers` | Scoped Page · Có | promotions/presentation/building_promotions_section.dart |
| V50 | Chi tiết ưu đãi | `/offers/:promotionId` | Page · Có | visitor/presentation/offer_detail_page.dart |
| V51 | POI từ ưu đãi | `/offers/:promotionId/poi` | Adapter Page · Có | visitor/presentation/visitor_offer_poi_page.dart |
| V52 | Sự kiện | `/events` | Page · Có | visitor/presentation/visitor_events_page.dart |
| V53 | Chi tiết sự kiện | `/events/:eventId` | Page · Có | visitor/presentation/visitor_event_details_page.dart |
| V54 | Building từ sự kiện | `/events/:eventId/building` | Adapter Page · Có | visitor/presentation/visitor_event_building_page.dart |
| V55 | POI từ sự kiện | `/events/:eventId/poi` | Adapter Page · Có | visitor/presentation/visitor_events_page.dart |
| V56 | Hành trình sự kiện | `/events/:eventId/journey` | Coordinator Page/state · Có | visitor/presentation/event_journey_page.dart |
| V57 | Gợi ý cá nhân | `/recommendations` | Page · Có | recommendation/presentation/home_recommendations_page.dart |
| V58 | Trợ lý | `/assistant` | Tab · Có | visitor/presentation/visitor_assistant_page.dart |
| V59 | Lịch sử trợ lý | `/assistant/history` | Page · Có | assistant/presentation/assistant_history_page.dart |
| V60 | Sự kiện trong trợ lý | `/assistant/event-sheet` | Sheet · Có | assistant/presentation/assistant_cards.dart |
| V61 | Đã lưu | `/saved` | Tab · Có | visitor/presentation/saved_places_page.dart |
| V62 | Tài khoản | `/profile` | Tab · Có | profile/presentation/pages/profile_page.dart |
| V63 | Sửa hồ sơ | `/profile/edit` | Page · Có | profile/presentation/pages/edit_profile_page.dart |
| V64 | Nguồn ảnh hồ sơ | `/profile/avatar-source` | Action dialog/sheet · Có | profile/presentation/pages/edit_profile_page.dart |
| V65 | Sửa sở thích | `/profile/preferences` | Page · Có | profile/presentation/pages/edit_preferences_page.dart |
| V66 | AI hiểu gì về bạn | `/profile/personalization` | Page · Có | profile/presentation/pages/personalization_summary_page.dart |
| V67 | Thông tin bản đồ và 3D | `/settings/map` | Page · Có, capability hạn chế | visitor/presentation/visitor_preview_settings_page.dart |
| V68 | Thông báo và sở thích nhận tin | `/notifications` | Page · Có | visitor/presentation/visitor_preview_settings_page.dart |
| V69 | Đánh giá công khai | `/reviews` | Page · Có theo target | building/presentation/widgets/building_reviews_section.dart |
| V70 | Viết/sửa đánh giá | `/reviews/new` | Page · Có | reviews/presentation/visitor_review_pages.dart |
| V71 | Đánh giá của tôi | `/profile/reviews` | Page · Có | reviews/presentation/visitor_review_pages.dart |
| V72 | Chi tiết đánh giá cá nhân | `/profile/reviews/:reviewId` | Page · Có | reviews/presentation/visitor_review_pages.dart |
| V73 | Xóa đánh giá | `/reviews/delete-dialog` | Dialog · Có | reviews/presentation/visitor_review_pages.dart |
| V74 | Báo cáo đánh giá | `/reviews/report-sheet` | Sheet · Yêu cầu, chưa thấy UI | reviews/data/review_source.dart |
| V75 | Báo cáo sự cố | `/incidents/new` | Page · Có | visitor/presentation/poi_incident_report_page.dart |
| V76 | Chọn ảnh đính kèm | `/media/source-sheet` | Action sheet · Có | visitor_review_pages.dart; poi_incident_report_page.dart |
| V77 | Bỏ bản nháp | `/draft/discard-dialog` | Dialog · Có theo form | poi_incident_report_page.dart; form owners |
| V78 | Gửi báo cáo thành công | `/incidents/submitted-dialog` | Dialog/feedback · Có | visitor/presentation/poi_incident_report_page.dart |
| V79 | Báo cáo của tôi | `/profile/incidents` | Page · Có | incidents/presentation/visitor_incident_pages.dart |
| V80 | Chi tiết báo cáo của tôi | `/profile/incidents/:incidentId` | Page · Có | incidents/presentation/visitor_incident_pages.dart |
| V81 | Hủy báo cáo | `/incidents/cancel-dialog` | Dialog · Có | incidents/presentation/visitor_incident_pages.dart |
| V82 | Đăng xuất | `/auth/logout` | Action/state · Có | profile/presentation/pages/profile_page.dart |
| V83 | Phiên hết hạn | `/auth/session-recovery` | Global overlay/state · Yêu cầu chuẩn hóa | core/network; authentication/data |
| V84 | Hộp xin quyền vị trí OS | `/system/location-permission` | System modal · Có | core/location |
| V85 | Quyền camera và picker OS | `/system/media-picker` | System modal · Có | mobile_scanner; image_picker |
| V86 | Mở bản đồ ngoài app | `/external/maps` | External handoff · Có theo CTA | home/building/poi callers |
| V87 | Lỗi kết nối toàn cục | `/system/network-state` | Banner/inline state · Yêu cầu chuẩn hóa | core/network; page owners |
| V88 | Báo trạng thái thao tác | `/system/feedback` | Overlay/banner · Có | core/widgets/app_top_notification.dart |
| V89 | Tùy chọn POI | `/pois/:poiId/actions` | Popover menu · Có | visitor/presentation/visitor_poi_detail_page.dart |
| V90 | Xóa avatar | `/profile/avatar-delete-dialog` | Dialog · Có | profile/presentation/pages/edit_profile_page.dart |
| V91 | Đăng nhập Google hệ thống | `/system/google-sign-in` | System modal/external · Có entry, cần cấu hình nền tảng | authentication/presentation/pages/login_page.dart |

## 2. DETAILED SCREEN-BY-SCREEN SPECIFICATION (Chi tiết từng màn hình)
Các bảng dưới đây định nghĩa đầy đủ từng destination ở inventory. Trạng thái OS do nền tảng kiểm soát; state không cần dữ liệu không dựng loading/empty giả. Các hành vi yêu cầu mới giữ nhãn ở inventory.

### V01 — Splash · `/splash`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Khôi phục phiên và xác định điểm vào. |
| **Data Contracts — Inputs** | Không; token và trạng thái onboarding local. |
| **Data Contracts — Rendered Info** | Logo, trạng thái khôi phục, lỗi phiên có Retry. |
| **Data Contracts — Outputs** | SessionUser hoặc signedOut; quyết định destination. |
| **State Matrix — Initial/Default State** | Hiển thị logo, trạng thái khôi phục, lỗi phiên có Retry. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Chỉ báo khôi phục; không mô phỏng tiến độ. |
| **State Matrix — Empty State** | Không token → onboarding, không coi là lỗi. |
| **State Matrix — Error State** | Mạng lỗi giữ token; đăng nhập lại chỉ khi phiên thực sự không hợp lệ. |
| **Triggers & Routing Map** | Hết thời gian splash → restore; signedOut → /onboarding; Visitor → /home; khảo sát chưa xong theo policy → /setup/welcome; replace. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V02 — Onboarding · `/onboarding`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Giới thiệu lợi ích trước xác thực. |
| **Data Contracts — Inputs** | onboardingSeen local. |
| **Data Contracts — Rendered Info** | Ba slide artwork, chỉ báo trang, Đăng ký/Đăng nhập. |
| **Data Contracts — Outputs** | Ý định xác thực; slideIndex local. |
| **State Matrix — Initial/Default State** | Hiển thị ba slide artwork, chỉ báo trang, Đăng ký/Đăng nhập. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Ảnh bundled; không gọi API. |
| **State Matrix — Empty State** | Không artwork → giữ nội dung và nền dự phòng. |
| **State Matrix — Error State** | Asset lỗi không chặn CTA. |
| **Triggers & Routing Map** | Swipe/chuyển slide → đổi index; Đăng ký → /auth/register; Đăng nhập → /auth/login; push. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V03 — Đăng nhập · `/auth/login`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xác thực tài khoản Visitor. |
| **Data Contracts — Inputs** | Email tùy chọn; returnTo đề xuất cần kiểm tra scope. |
| **Data Contracts — Rendered Info** | Email, mật khẩu, Google, thông báo validation. |
| **Data Contracts — Outputs** | Token/session từ API; role; user. |
| **State Matrix — Initial/Default State** | Hiển thị email, mật khẩu, Google, thông báo validation. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Khóa nút khi gửi, chỉ một request. |
| **State Matrix — Empty State** | Chưa nhập → chưa gửi; không báo lỗi mạng. |
| **State Matrix — Error State** | Sai thông tin, khóa, chưa xác minh, mạng: thông báo đúng loại. |
| **Triggers & Routing Map** | Login thành công → restore role; Visitor cần setup → /setup/welcome, còn lại /home; reset stack; quên mật khẩu → /auth/forgot-password. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V04 — Đăng ký · `/auth/register`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Tạo tài khoản Visitor. |
| **Data Contracts — Inputs** | Email/họ tên nhập hoặc prefill. |
| **Data Contracts — Rendered Info** | Form và điều kiện mật khẩu. |
| **Data Contracts — Outputs** | Registration email; dữ liệu OTP tối thiểu. |
| **State Matrix — Initial/Default State** | Hiển thị form và điều kiện mật khẩu. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Spinner nút; không gửi lặp. |
| **State Matrix — Empty State** | Form thiếu → validation theo field. |
| **State Matrix — Error State** | Email tồn tại, mật khẩu không hợp lệ, mất mạng giữ form. |
| **Triggers & Routing Map** | Đăng ký thành công → /auth/register/otp push; Back → login/onboarding. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V05 — OTP đăng ký · `/auth/register/otp`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xác minh email đăng ký. |
| **Data Contracts — Inputs** | Email và dữ liệu đăng ký cần thiết trong bộ nhớ. |
| **Data Contracts — Rendered Info** | Email che bớt, ô OTP, cooldown gửi lại. |
| **Data Contracts — Outputs** | Phiên hoặc kết quả xác minh. |
| **State Matrix — Initial/Default State** | Hiển thị email che bớt, ô OTP, cooldown gửi lại. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Khóa Xác nhận/Gửi lại độc lập. |
| **State Matrix — Empty State** | OTP trống → disabled. |
| **State Matrix — Error State** | Sai/hết hạn OTP; 429; resend lỗi không xóa email. |
| **Triggers & Routing Map** | Xác minh → luồng xác thực hiện có rồi /setup/welcome hoặc login; chỉ điều hướng sau API success; Pop giữ email. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V06 — Quên mật khẩu · `/auth/forgot-password`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Yêu cầu mã khôi phục. |
| **Data Contracts — Inputs** | initialEmail?. |
| **Data Contracts — Rendered Info** | Email, gửi mã. |
| **Data Contracts — Outputs** | Email cho reset OTP. |
| **State Matrix — Initial/Default State** | Hiển thị email, gửi mã. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Spinner nút. |
| **State Matrix — Empty State** | Email trống → validation. |
| **State Matrix — Error State** | Mạng/giới hạn gửi; không tiết lộ tồn tại tài khoản ngoài hợp đồng BE. |
| **Triggers & Routing Map** | Gửi thành công → /auth/reset/otp push; Back → login. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V07 — OTP khôi phục · `/auth/reset/otp`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Kiểm tra mã khôi phục. |
| **Data Contracts — Inputs** | Email và loại OTP. |
| **Data Contracts — Rendered Info** | Ô mã, cooldown. |
| **Data Contracts — Outputs** | resetToken theo response; không đặt trong URL/log. |
| **State Matrix — Initial/Default State** | Hiển thị ô mã, cooldown. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Khóa submit. |
| **State Matrix — Empty State** | Chưa đủ OTP → disabled. |
| **State Matrix — Error State** | Hết hạn/sai mã; resend được khi hết cooldown. |
| **Triggers & Routing Map** | Success → /auth/reset-password replace/push; Back → quên mật khẩu. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V08 — Đặt mật khẩu mới · `/auth/reset-password`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Đặt mật khẩu sau xác minh. |
| **Data Contracts — Inputs** | resetToken transient, email. |
| **Data Contracts — Rendered Info** | Mật khẩu mới, xác nhận, quy tắc. |
| **Data Contracts — Outputs** | Reset result. |
| **State Matrix — Initial/Default State** | Hiển thị mật khẩu mới, xác nhận, quy tắc. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Spinner nút. |
| **State Matrix — Empty State** | Form trống → validation. |
| **State Matrix — Error State** | Token hết hạn → quay lại reset OTP; mạng giữ form. |
| **Triggers & Routing Map** | Success → /auth/login và xóa reset stack; không tự suy diễn đăng nhập. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V09 — Khảo sát: chào · `/setup/welcome`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Mời thiết lập sở thích tùy chọn. |
| **Data Contracts — Inputs** | fullName,email từ session. |
| **Data Contracts — Rendered Info** | Tên, artwork mall, Bắt đầu/Để sau. |
| **Data Contracts — Outputs** | VisitorProfileDraft mới; cờ hoàn thành local khi bỏ qua. |
| **State Matrix — Initial/Default State** | Hiển thị tên, artwork mall, Bắt đầu/Để sau. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Khóa hai nút khi xử lý skip. |
| **State Matrix — Empty State** | Tên thiếu → lời chào chung. |
| **State Matrix — Error State** | Local write lỗi giữ màn, cho thử lại. |
| **Triggers & Routing Map** | Bắt đầu → /setup/user-type push; Để sau → local completion → /home reset stack; không tự bật consent. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V10 — Khảo sát: nhóm người dùng · `/setup/user-type`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Chọn một nhóm phù hợp. |
| **Data Contracts — Inputs** | draft. |
| **Data Contracts — Rendered Info** | Options API, icon, single selection, bước 1/3. |
| **Data Contracts — Outputs** | occupationCode/title trong cùng draft. |
| **State Matrix — Initial/Default State** | Hiển thị options API, icon, single selection, bước 1/3. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton hoặc spinner vùng options. |
| **State Matrix — Empty State** | Options rỗng → Retry; không dựng dữ liệu giả. |
| **State Matrix — Error State** | API lỗi giữ lựa chọn cũ. |
| **Triggers & Routing Map** | Chọn → cập nhật draft; Tiếp tục → /setup/visit-purpose; Back → welcome. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V11 — Khảo sát: mục đích · `/setup/visit-purpose`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Chọn một hoặc nhiều mục đích. |
| **Data Contracts — Inputs** | draft, options. |
| **Data Contracts — Rendered Info** | Các purpose, dấu chọn tròn, bước 2/3. |
| **Data Contracts — Outputs** | Set visitPurposeCodes và titles. |
| **State Matrix — Initial/Default State** | Hiển thị các purpose, dấu chọn tròn, bước 2/3. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Options kế thừa; chỉ loading nếu cần fetch. |
| **State Matrix — Empty State** | Chưa chọn → nút tiếp disabled. |
| **State Matrix — Error State** | Catalog lỗi → Retry, không bỏ draft. |
| **Triggers & Routing Map** | Tap toggle; Tiếp tục → /setup/interests; Back → user-type, giữ lựa chọn. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V12 — Khảo sát: sở thích · `/setup/interests`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Chọn các danh mục quan tâm. |
| **Data Contracts — Inputs** | draft, options/category catalog. |
| **Data Contracts — Rendered Info** | Danh mục và selection, bước 3/3. |
| **Data Contracts — Outputs** | preferredCategoryIds và names. |
| **State Matrix — Initial/Default State** | Hiển thị danh mục và selection, bước 3/3. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton danh mục. |
| **State Matrix — Empty State** | Không có catalog → Retry; chưa chọn → disabled theo policy hiện tại. |
| **State Matrix — Error State** | Danh mục bị xóa/inactive → yêu cầu chọn lại; mạng giữ draft. |
| **Triggers & Routing Map** | Toggle đa chọn; Tiếp tục → /setup/location; Back → visit-purpose. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V13 — Giới thiệu quyền vị trí · `/setup/location`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Giải thích vị trí dùng để tìm trung tâm gần người dùng. |
| **Data Contracts — Inputs** | draft. |
| **Data Contracts — Rendered Info** | Tiêu đề, ảnh mall, Để sau/Cho phép vị trí. |
| **Data Contracts — Outputs** | locationAllowed và lat/lng khi lấy được. |
| **State Matrix — Initial/Default State** | Hiển thị tiêu đề, ảnh mall, Để sau/Cho phép vị trí. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Khóa CTA khi đang xin quyền/lấy tọa độ. |
| **State Matrix — Empty State** | Không cấp vẫn được hoàn tất khảo sát. |
| **State Matrix — Error State** | GPS tắt → settings; denied → cho thử; deniedForever → App Settings; unavailable → không kẹt màn. |
| **Triggers & Routing Map** | Cho phép → /system/location-permission; success → /setup/review; Để sau → locationAllowed=false → review; Back giữ draft. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V14 — Xem lại khảo sát · `/setup/review`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Cho xem lựa chọn trước khi lưu. |
| **Data Contracts — Inputs** | draft đầy đủ. |
| **Data Contracts — Rendered Info** | Nhóm, mục đích, sở thích thực; CTA mục tiêu Hoàn thành. |
| **Data Contracts — Outputs** | Preferences API result, completion local sau success. |
| **State Matrix — Initial/Default State** | Hiển thị nhóm, mục đích, sở thích thực; CTA mục tiêu Hoàn thành. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | /setup/saving-overlay. |
| **State Matrix — Empty State** | Trường optional thiếu → Chưa chọn; không tự bịa sở thích. |
| **State Matrix — Error State** | Lưu lỗi giữ draft và mở khóa thử lại. |
| **Triggers & Routing Map** | Sửa lại → pop về bước editable, bỏ qua permission; Hoàn thành → PUT preferences → local completed → /home reset stack. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V15 — Đang lưu khảo sát · `/setup/saving-overlay`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Phản hồi rõ cho thao tác lưu. |
| **Data Contracts — Inputs** | Future lưu sở thích. |
| **Data Contracts — Rendered Info** | Nền blur, icon vị trí và progress; lời nhắc sau 6 giây. |
| **Data Contracts — Outputs** | Success/failure về review. |
| **State Matrix — Initial/Default State** | Hiển thị nền blur, icon vị trí và progress; lời nhắc sau 6 giây. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Indeterminate; không phần trăm giả; Reduce Motion dùng trạng thái tĩnh. |
| **State Matrix — Empty State** | Không có request → overlay không tồn tại. |
| **State Matrix — Error State** | API/local write lỗi → đóng overlay, báo lỗi, giữ draft. |
| **Triggers & Routing Map** | Chặn tap lặp và Back lúc request đang xử lý; success → home; không swipe dismiss. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V16 — Home: bản đồ ngoài nhà · `/home`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Khám phá trung tâm và vào chỉ đường ngoài nhà. |
| **Data Contracts — Inputs** | Session, tọa độ GPS optional, building focus?. |
| **Data Contracts — Rendered Info** | Bản đồ ngoài nhà, marker trung tâm, toolbar, năm tab. |
| **Data Contracts — Outputs** | building selection, search query, outdoor intent. |
| **State Matrix — Initial/Default State** | Hiển thị bản đồ ngoài nhà, marker trung tâm, toolbar, năm tab. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Loading map độc lập loading building; không spinner chặn tab. |
| **State Matrix — Empty State** | Không building gần → mở tìm kiếm; GPS thiếu → vùng mặc định rõ ràng. |
| **State Matrix — Error State** | Map tile lỗi giữ danh sách/fallback; location denied không khóa app. |
| **Triggers & Routing Map** | Marker → /buildings/:id/preview; search → /search; QR → /qr/scan theo entry phù hợp; đổi tab giữ state. |
| **Transition / dismissal** | Tab switch giữ stack/state riêng; detail dùng push, Back pop; Reduce Motion giảm chuyển động. |

### V17 — Xem nhanh tòa nhà · `/buildings/:buildingId/preview`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem nhanh trung tâm được chạm trên bản đồ. |
| **Data Contracts — Inputs** | buildingId, marker summary. |
| **Data Contracts — Rendered Info** | Tên, ảnh, địa chỉ, khoảng cách nếu có GPS. |
| **Data Contracts — Outputs** | Open detail/outdoor route. |
| **State Matrix — Initial/Default State** | Hiển thị tên, ảnh, địa chỉ, khoảng cách nếu có GPS. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton phần summary nếu cần hydrate. |
| **State Matrix — Empty State** | Thiếu ảnh → placeholder, không xem là thiếu building. |
| **State Matrix — Error State** | Building bị gỡ → đóng focus và báo không khả dụng. |
| **Triggers & Routing Map** | Chi tiết → /buildings/:id; Chỉ đường → /outdoor/route; kéo xuống đóng, giữ camera map. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V18 — Chi tiết tòa nhà · `/buildings/:buildingId`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Tổng hợp thông tin và các lối vào khám phá trung tâm. |
| **Data Contracts — Inputs** | buildingId hoặc BuildingModel. |
| **Data Contracts — Rendered Info** | Gallery, địa chỉ, giờ mở, rating, directory, offers, events, recommendations tách vùng. |
| **Data Contracts — Outputs** | favorite result; POI/event/offer selection; navigation intent. |
| **State Matrix — Initial/Default State** | Hiển thị gallery, địa chỉ, giờ mở, rating, directory, offers, events, recommendations tách vùng. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton từng section. |
| **State Matrix — Empty State** | Section không có nội dung → empty gọn; danh mục cửa hàng luôn truy cập được. |
| **State Matrix — Error State** | Lỗi từng section độc lập; building lỗi → Retry/Back. |
| **Triggers & Routing Map** | Khám phá → /indoor/:id; chỉ đường → outdoor; gallery/reviews/catalog/offers/events → route riêng; Back/drag đóng đúng container. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V19 — Thư viện ảnh · `/media/gallery`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem ảnh địa điểm và ảnh nội dung. |
| **Data Contracts — Inputs** | URLs, initialIndex, sourceId. |
| **Data Contracts — Rendered Info** | Ảnh, vị trí hiện tại/tổng số. |
| **Data Contracts — Outputs** | index local; không mutation. |
| **State Matrix — Initial/Default State** | Hiển thị ảnh, vị trí hiện tại/tổng số. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Progress từng ảnh. |
| **State Matrix — Empty State** | Không URL → không mở viewer. |
| **State Matrix — Error State** | Ảnh lỗi → retry từng ảnh, vẫn swipe ảnh khác. |
| **Triggers & Routing Map** | Swipe ngang đổi ảnh; Close/Back pop; swipe dismiss chỉ khi không xung đột zoom. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V20 — Danh mục cửa hàng theo tầng · `/buildings/:buildingId/pois`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Tìm mọi cửa hàng và tiện ích trong trung tâm. |
| **Data Contracts — Inputs** | buildingId, floor/category/query optional. |
| **Data Contracts — Rendered Info** | Nhóm tầng, ảnh/icon, tên, category, trạng thái offer hợp lệ. |
| **Data Contracts — Outputs** | poiId hoặc destination intent. |
| **State Matrix — Initial/Default State** | Hiển thị nhóm tầng, ảnh/icon, tên, category, trạng thái offer hợp lệ. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | List skeleton; load-more cuối danh sách. |
| **State Matrix — Empty State** | Không cửa hàng → thông báo; filter không khớp → Xóa lọc. |
| **State Matrix — Error State** | Load-more lỗi không xóa trang đã tải. |
| **Triggers & Routing Map** | Tap POI → /pois/:id; tầng/category thay filter; Back giữ map. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V21 — Bản đồ trong nhà 2D/3D · `/indoor/:buildingId`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Khám phá sơ đồ đã publish và chọn điểm đến. |
| **Data Contracts — Inputs** | buildingId, initialFloorId?, target?, journey callbacks?. |
| **Data Contracts — Rendered Info** | Map bundle, floor selector, 2D/3D, POI, directory. |
| **Data Contracts — Outputs** | viewFloorId, mapMode, selection; không đồng nghĩa currentFloor. |
| **State Matrix — Initial/Default State** | Hiển thị map bundle, floor selector, 2D/3D, POI, directory. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Loading bundle/renderer có trạng thái riêng. |
| **State Matrix — Empty State** | Chưa publish map → empty với Back/catalog. |
| **State Matrix — Error State** | Asset/bundle/renderer lỗi → Retry hoặc fallback 2D nếu dữ liệu tương thích. |
| **Triggers & Routing Map** | Tap room → /indoor/:id/poi-sheet; 2D/3D giữ selection; pinch/rotate chỉ đổi camera; Back kết thúc context đúng cấp. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V22 — Danh sách trong bản đồ · `/indoor/:buildingId/directory-sheet`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Chọn địa điểm mà không rời bản đồ. |
| **Data Contracts — Inputs** | buildingId, spaces/pois, filters. |
| **Data Contracts — Rendered Info** | Tìm kiếm, nhóm tầng, icon cửa hàng, tổng số. |
| **Data Contracts — Outputs** | MapSpace/poiId selection. |
| **State Matrix — Initial/Default State** | Hiển thị tìm kiếm, nhóm tầng, icon cửa hàng, tổng số. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Dùng map bundle; skeleton nếu hydrate POI. |
| **State Matrix — Empty State** | Không khớp → Xóa tìm kiếm. |
| **State Matrix — Error State** | Bundle thiếu → Retry map; không liệt kê POI khác building. |
| **Triggers & Routing Map** | Tap → focus room và POI sheet; Xem tất cả → catalog; kéo xuống thu gọn, không xóa route. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V23 — Chi tiết POI trên bản đồ · `/indoor/:buildingId/poi-sheet`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem và chọn thao tác cho POI/phòng trên bản đồ. |
| **Data Contracts — Inputs** | MapSpace, metadata, building/floor context. |
| **Data Contracts — Rendered Info** | Tên, category, tầng, giờ mở, rating, mô tả, lưu, báo cáo. |
| **Data Contracts — Outputs** | destination hoặc favorite/report intent. |
| **State Matrix — Initial/Default State** | Hiển thị tên, category, tầng, giờ mở, rating, mô tả, lưu, báo cáo. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton metadata, giữ map tương tác khi phù hợp. |
| **State Matrix — Empty State** | Space không POI → hiển thị tiện ích/phòng theo metadata. |
| **State Matrix — Error State** | Metadata lỗi giữ khả năng đóng và room outline. |
| **Triggers & Routing Map** | Chỉ đường → /route/setup; full detail → /pois/:id; báo cáo → /incidents/new; drag xuống đóng selection. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V24 — Chi tiết POI đầy đủ · `/pois/:poiId`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem thông tin cửa hàng và các nội dung liên quan. |
| **Data Contracts — Inputs** | poiId, building/floor summary optional. |
| **Data Contracts — Rendered Info** | Ảnh, brand, giờ, category, tầng, rating, promotions, save. |
| **Data Contracts — Outputs** | Route destination, review, report, offer selection. |
| **State Matrix — Initial/Default State** | Hiển thị ảnh, brand, giờ, category, tầng, rating, promotions, save. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton từng vùng. |
| **State Matrix — Empty State** | Thiếu giờ/ảnh → Không có thông tin; không giả định đóng. |
| **State Matrix — Error State** | 404/inactive → không cho bắt đầu route mới. |
| **Triggers & Routing Map** | Chỉ đường → route hoặc outdoor→indoor theo context; ưu đãi → offer; review → reviews; Back trả caller. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V25 — Kiosk/điểm bắt đầu · `/indoor/:buildingId/kiosk-sheet`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xác nhận kiosk làm điểm xuất phát. |
| **Data Contracts — Inputs** | kioskId, floor/point. |
| **Data Contracts — Rendered Info** | Nhãn kiosk, tầng. |
| **Data Contracts — Outputs** | StartPoint(KioskEndpoint). |
| **State Matrix — Initial/Default State** | Hiển thị nhãn kiosk, tầng. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Resolve kiosk indicator. |
| **State Matrix — Empty State** | Kiosk không có label → dùng nhãn fallback trung tính. |
| **State Matrix — Error State** | Kiosk inactive/khác building → từ chối. |
| **Triggers & Routing Map** | Dùng vị trí → cập nhật route setup và đóng; swipe → không đổi start. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V26 — Hướng dẫn thao tác bản đồ · `/indoor/help`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Giải thích gesture và ký hiệu. |
| **Data Contracts — Inputs** | mapMode. |
| **Data Contracts — Rendered Info** | Xoay, zoom, chọn POI, ký hiệu route. |
| **Data Contracts — Outputs** | Không. |
| **State Matrix — Initial/Default State** | Hiển thị xoay, zoom, chọn POI, ký hiệu route. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không tải mạng. |
| **State Matrix — Empty State** | Không áp dụng: nội dung local. |
| **State Matrix — Error State** | Không phụ thuộc API. |
| **Triggers & Routing Map** | Đã hiểu/drag/Back → đóng sheet, giữ map và route. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V27 — QR header chưa kết nối · `/indoor/qr-info`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Thông báo hiện trạng entry QR trên header. |
| **Data Contracts — Inputs** | buildingId. |
| **Data Contracts — Rendered Info** | Thông báo tính năng chuẩn bị. |
| **Data Contracts — Outputs** | Không StartPoint thật. |
| **State Matrix — Initial/Default State** | Hiển thị thông báo tính năng chuẩn bị. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không. |
| **State Matrix — Empty State** | Không áp dụng. |
| **State Matrix — Error State** | Không coi hộp này là scan thành công. |
| **Triggers & Routing Map** | Đã hiểu đóng; yêu cầu sản phẩm: thay bằng entry /qr/scan đã resolve building, chưa khẳng định đã nối. |
| **Transition / dismissal** | Modal fade/scale nhẹ; quyết định trả typed result; không pop parent ngoài ý muốn. |

### V28 — Thiết lập lộ trình · `/route/setup`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Chọn điểm đi và cách di chuyển tới đích. |
| **Data Contracts — Inputs** | buildingId, RouteDestination, RouteController. |
| **Data Contracts — Rendered Info** | Destination, start optional, FASTEST/ACCESSIBLE/FEWEST_TRANSFERS. |
| **Data Contracts — Outputs** | route result hoặc bool true về map caller. |
| **State Matrix — Initial/Default State** | Hiển thị destination, start optional, FASTEST/ACCESSIBLE/FEWEST_TRANSFERS. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Progress tính đường; khóa gửi lặp. |
| **State Matrix — Empty State** | Chưa chọn start → Xem lộ trình disabled. |
| **State Matrix — Error State** | No route, blocked, invalid endpoint → thông báo đúng loại. |
| **Triggers & Routing Map** | Chọn POI → /route/start-picker; QR → /qr/scan; mode đổi hủy result cũ; thành công → pop true → overview. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V29 — Chọn điểm đi · `/route/start-picker`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Chọn điểm xuất phát thủ công trong cùng tòa nhà. |
| **Data Contracts — Inputs** | pois,floors,excludePoiId. |
| **Data Contracts — Rendered Info** | Tìm kiếm và danh sách theo tầng. |
| **Data Contracts — Outputs** | StartPoint với Poi/Space endpoint. |
| **State Matrix — Initial/Default State** | Hiển thị tìm kiếm và danh sách theo tầng. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Dùng map catalog; loading nếu cần. |
| **State Matrix — Empty State** | Không có điểm hợp lệ → quay lại/QR. |
| **State Matrix — Error State** | Không nhận đích bị loại hoặc POI building khác. |
| **Triggers & Routing Map** | Tap → pop StartPoint; Back null; không giả định người dùng thực sự đang đứng tại POI. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V30 — Quét QR · `/qr/scan`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Đọc mã điểm định vị WayFlo. |
| **Data Contracts — Inputs** | caller intent và expectedBuildingId giữ ở caller. |
| **Data Contracts — Rendered Info** | Camera, khung scan, flash nếu hỗ trợ, gallery/manual. |
| **Data Contracts — Outputs** | String code sau parse; chưa phải tọa độ đã xác minh. |
| **State Matrix — Initial/Default State** | Hiển thị camera, khung scan, flash nếu hỗ trợ, gallery/manual. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Camera init; suspend khi xử lý một mã. |
| **State Matrix — Empty State** | Chưa thấy QR → tiếp tục camera, không lỗi. |
| **State Matrix — Error State** | Sai format giữ camera; camera denied → gallery/manual/settings. |
| **Triggers & Routing Map** | QR parse hợp lệ → dừng/dispose camera → pop code; caller resolve API → update StartPoint; Back null. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V31 — QR từ thư viện · `/qr/gallery`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Đọc QR từ ảnh có sẵn. |
| **Data Contracts — Inputs** | ImagePick. |
| **Data Contracts — Rendered Info** | System photo picker. |
| **Data Contracts — Outputs** | Image bytes → decoded code. |
| **State Matrix — Initial/Default State** | Hiển thị system photo picker. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Indicator decode. |
| **State Matrix — Empty State** | Hủy picker → null, trở lại scanner. |
| **State Matrix — Error State** | Ảnh không QR hoặc decode lỗi → giữ scanner, thông báo ngắn. |
| **Triggers & Routing Map** | Chọn ảnh → decode → cùng pipeline parse/resolve; không điều hướng từ URL tùy ý. |
| **Transition / dismissal** | Native OS transition; trả kết quả về caller, không dựng lại UI quyền bằng custom dialog. |

### V32 — Nhập mã điểm bắt đầu · `/qr/manual`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Dự phòng camera bằng mã hợp lệ. |
| **Data Contracts — Inputs** | raw text. |
| **Data Contracts — Rendered Info** | Input và validation. |
| **Data Contracts — Outputs** | Parsed code. |
| **State Matrix — Initial/Default State** | Hiển thị input và validation. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Resolve do caller sau pop. |
| **State Matrix — Empty State** | Trống → không submit. |
| **State Matrix — Error State** | Mã không hợp lệ giữ input. |
| **Triggers & Routing Map** | Xác nhận → parse; success → pop code; Back/đổi camera giữ context. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V33 — Nguồn QR từ trợ lý · `/assistant/qr-source-sheet`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Chọn camera, thư viện hoặc nhập mã. |
| **Data Contracts — Inputs** | Assistant context, building optional. |
| **Data Contracts — Rendered Info** | Ba nguồn QR. |
| **Data Contracts — Outputs** | Source choice. |
| **State Matrix — Initial/Default State** | Hiển thị ba nguồn QR. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không tải mạng. |
| **State Matrix — Empty State** | Không áp dụng. |
| **State Matrix — Error State** | Quyền camera/gallery lỗi có fallback manual. |
| **Triggers & Routing Map** | Chọn → scanner/gallery/manual; drag/Cancel null; chỉ một sheet trên màn. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V34 — Tổng quan tuyến trong nhà · `/route/overview`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Kiểm tra tuyến trước bắt đầu. |
| **Data Contracts — Inputs** | RouteResult và start/destination. |
| **Data Contracts — Rendered Info** | Polyline theo tầng, khoảng cách, thời gian nếu BE cung cấp, mode, notices. |
| **Data Contracts — Outputs** | begin/cancel/reconfigure. |
| **State Matrix — Initial/Default State** | Hiển thị polyline theo tầng, khoảng cách, thời gian nếu BE cung cấp, mode, notices. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Progress replan khi block version đổi. |
| **State Matrix — Empty State** | Route chưa có → setup. |
| **State Matrix — Error State** | Route stale/blocked → không cho bắt đầu mù. |
| **Triggers & Routing Map** | Bắt đầu → /route/guidance; Sửa → setup; đóng chỉ thu sheet khi không hủy intent. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V35 — Dẫn đường trong nhà · `/route/guidance`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Hướng dẫn từng bước từ điểm đã xác nhận. |
| **Data Contracts — Inputs** | RouteResult, stepIndex, positioning anchor. |
| **Data Contracts — Rendered Info** | Instruction, current/planned floor, polyline, Next/Previous, end. |
| **Data Contracts — Outputs** | stepIndex, navigation log outcome. |
| **State Matrix — Initial/Default State** | Hiển thị instruction, current/planned floor, polyline, Next/Previous, end. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Chỉ vùng replan; không reload map mỗi bước. |
| **State Matrix — Empty State** | Không instruction → route error, không tự báo đến nơi. |
| **State Matrix — Error State** | Mất anchor/route mismatch → xác định lại; route block → replan. |
| **Triggers & Routing Map** | Next/Previous tiến độ thủ công; Xem lộ trình → step sheet; Kết thúc → /route/stop-dialog; cuối → arrival. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V36 — Danh sách bước · `/route/steps-sheet`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem toàn bộ chặng và chuyển tầng. |
| **Data Contracts — Inputs** | Route steps, current index. |
| **Data Contracts — Rendered Info** | Instructions có floor/connector. |
| **Data Contracts — Outputs** | Chọn xem bước; không xác nhận vị trí thật. |
| **State Matrix — Initial/Default State** | Hiển thị instructions có floor/connector. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không API riêng. |
| **State Matrix — Empty State** | Steps rỗng → đóng và lỗi route. |
| **State Matrix — Error State** | Step lỗi không tăng vị trí. |
| **Triggers & Routing Map** | Tap step chỉ preview theo contract; đóng/drag → guidance; không tự teleport anchor. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V37 — Xác nhận chuyển tầng · `/route/floor-transition`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Tách chuyển tầng thật khỏi việc chỉ xem tầng khác. |
| **Data Contracts — Inputs** | ConnectorStep, from/to floor, anchor. |
| **Data Contracts — Rendered Info** | Tên thang, tầng đích và Quét QR/Xác nhận. |
| **Data Contracts — Outputs** | Confirmed anchor/floor hoặc manual confidence. |
| **State Matrix — Initial/Default State** | Hiển thị tên thang, tầng đích và Quét QR/Xác nhận. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | QR resolve/replan indicator. |
| **State Matrix — Empty State** | Chưa có xác nhận → giữ chặng hiện tại. |
| **State Matrix — Error State** | Sai tầng/connector đóng → retry hoặc replan. |
| **Triggers & Routing Map** | Quét QR → resolve → confirm floor; chuyển viewFloor không đánh dấu bước đã xong; swipe giữ route. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V38 — Xác định lại vị trí · `/route/relocalize`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Khôi phục anchor khi người dùng báo đi sai hoặc quay lại app lâu. |
| **Data Contracts — Inputs** | Destination giữ nguyên; last anchor/time. |
| **Data Contracts — Rendered Info** | Quét QR, chọn vị trí thủ công, mốc gần nhất. |
| **Data Contracts — Outputs** | New StartPoint, confidence, route revision. |
| **State Matrix — Initial/Default State** | Hiển thị quét QR, chọn vị trí thủ công, mốc gần nhất. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Resolve rồi replan; không giả progress. |
| **State Matrix — Empty State** | Không vị trí mới → tiếp tục xem tuyến cũ với nhãn chưa xác nhận. |
| **State Matrix — Error State** | Khác building → yêu cầu chuyển context, không trộn graph. |
| **Triggers & Routing Map** | QR hợp lệ cùng building → setStart, findRoute → overview/guidance theo xác nhận; dismiss không tăng bước. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V39 — Cảnh báo tuyến bị chặn · `/route/blockage-sheet`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Thông báo thay đổi đường đi do phong tỏa. |
| **Data Contracts — Inputs** | Block version/notices. |
| **Data Contracts — Rendered Info** | Khu vực bị chặn, lý do public và tuyến mới nếu có. |
| **Data Contracts — Outputs** | Replan accept hoặc stop. |
| **State Matrix — Initial/Default State** | Hiển thị khu vực bị chặn, lý do public và tuyến mới nếu có. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Replan bounded, giữ map. |
| **State Matrix — Empty State** | Không tuyến thay thế → stop/error, không báo route available. |
| **State Matrix — Error State** | Poll lỗi → giữ tuyến nhưng đánh dấu freshness chưa kiểm tra. |
| **Triggers & Routing Map** | Có tuyến khác → cập nhật revision; không có → chọn mode/start mới; không popup lặp mỗi poll. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V40 — Dừng chỉ đường · `/route/stop-dialog`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xác nhận hủy phiên chỉ đường. |
| **Data Contracts — Inputs** | Route owner, session/log. |
| **Data Contracts — Rendered Info** | Dừng/Tiếp tục. |
| **Data Contracts — Outputs** | NavigationEnd.cancelled. |
| **State Matrix — Initial/Default State** | Hiển thị dừng/Tiếp tục. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không API chặn UI; log best-effort. |
| **State Matrix — Empty State** | Không route active → chỉ đóng dialog. |
| **State Matrix — Error State** | Ghi log lỗi không làm văng app. |
| **Triggers & Routing Map** | Tiếp tục pop false; Dừng → clear route/watch/log rồi trở về map owner; không pop thừa về màn ngoài. |
| **Transition / dismissal** | Modal fade/scale nhẹ; quyết định trả typed result; không pop parent ngoài ý muốn. |

### V41 — Đến đích trong nhà · `/route/arrived`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Kết thúc chuyến đi sau xác nhận. |
| **Data Contracts — Inputs** | Destination, route session. |
| **Data Contracts — Rendered Info** | Tên nơi đến, Hoàn thành, xem chi tiết. |
| **Data Contracts — Outputs** | NavigationEnd.completed; journeyCompleted callback. |
| **State Matrix — Initial/Default State** | Hiển thị tên nơi đến, Hoàn thành, xem chi tiết. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không giữ màn vì analytics. |
| **State Matrix — Empty State** | Đích bị gỡ → vẫn kết thúc phiên, báo thiếu chi tiết. |
| **State Matrix — Error State** | Log failure best-effort. |
| **Triggers & Routing Map** | Hoàn thành → giữ indoor map/POI hoặc event caller; không suy ra arrived chỉ do xem bước cuối. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V42 — Tuyến ngoài nhà · `/outdoor/route`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Đi tới trung tâm trước chặng trong nhà. |
| **Data Contracts — Inputs** | Building destination, GPS optional, arrival callback. |
| **Data Contracts — Rendered Info** | Tuyến ngoài nhà, ETA/distance nếu provider có. |
| **Data Contracts — Outputs** | Building arrival confirmed. |
| **State Matrix — Initial/Default State** | Hiển thị tuyến ngoài nhà, ETA/distance nếu provider có. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Provider progress riêng. |
| **State Matrix — Empty State** | Không GPS → nhập/chọn điểm đi hoặc xem building. |
| **State Matrix — Error State** | Provider lỗi → retry/external maps; không làm mất destination. |
| **Triggers & Routing Map** | Đến tòa nhà → explicit callback → /journey/handoff; stop giữ home/marker context. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V43 — Bàn giao ngoài→trong nhà · `/journey/handoff`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Tiếp tục tới POI/event sau khi đến trung tâm. |
| **Data Contracts — Inputs** | JourneyIntent với building + target optional. |
| **Data Contracts — Rendered Info** | POI/event context nếu có; chọn điểm đi trong nhà. |
| **Data Contracts — Outputs** | Indoor destination context. |
| **State Matrix — Initial/Default State** | Hiển thị pOI/event context nếu có; chọn điểm đi trong nhà. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Hydrate target/map. |
| **State Matrix — Empty State** | Event không POI → mô tả tổ chức, bản đồ building; không bịa tọa độ. |
| **State Matrix — Error State** | Target removed → quay event/building; không loop outdoor. |
| **Triggers & Routing Map** | Target có POI → chi tiết POI hoặc setup; scan QR xác nhận start; tránh thêm trang trung gian dư. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V44 — Tìm kiếm toàn hệ thống · `/search`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Tìm building, cửa hàng, sự kiện và ưu đãi. |
| **Data Contracts — Inputs** | query/category/building optional, location optional. |
| **Data Contracts — Rendered Info** | Query, categories, recent, results theo loại, promotion badges. |
| **Data Contracts — Outputs** | Selected target hoặc BuildingModel trả caller. |
| **State Matrix — Initial/Default State** | Hiển thị query, categories, recent, results theo loại, promotion badges. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Debounce và skeleton kết quả; bỏ response cũ. |
| **State Matrix — Empty State** | Không kết quả → Xóa lọc; query trống → discovery/recent. |
| **State Matrix — Error State** | Lỗi không giả danh sách rỗng; retry giữ query. |
| **Triggers & Routing Map** | Tap building/POI/event/offer → route loại đúng; category → sheet; Back trả focus; không auto-route khi mở offer. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V45 — Bộ lọc danh mục tìm kiếm · `/search/categories-sheet`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Chọn/xóa category. |
| **Data Contracts — Inputs** | Current selection và catalog. |
| **Data Contracts — Rendered Info** | Danh sách icon/category. |
| **Data Contracts — Outputs** | SearchCategorySelection nullable. |
| **State Matrix — Initial/Default State** | Hiển thị danh sách icon/category. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Loading category nếu chưa có. |
| **State Matrix — Empty State** | Catalog trống → tất cả, không fake options. |
| **State Matrix — Error State** | Retry catalog. |
| **Triggers & Routing Map** | Tap → pop selection; Tất cả → clear; drag → không đổi filter. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V46 — Lịch sử tìm kiếm: xóa · `/search/recent-clear`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xóa một hoặc toàn bộ từ khóa đã lưu. |
| **Data Contracts — Inputs** | Recent list local. |
| **Data Contracts — Rendered Info** | Recent query và remove. |
| **Data Contracts — Outputs** | Updated local recent. |
| **State Matrix — Initial/Default State** | Hiển thị recent query và remove. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không spinner toàn màn. |
| **State Matrix — Empty State** | Không history → ẩn section. |
| **State Matrix — Error State** | Local write lỗi → thông báo, không đổi kết quả hiện tại. |
| **Triggers & Routing Map** | Tap query → search; Xóa một/Xóa tất cả → cập nhật local; không cần dialog nếu có undo. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V47 — Tìm POI trong building · `/buildings/:buildingId/search`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Tìm địa điểm trong một building cụ thể. |
| **Data Contracts — Inputs** | buildingId, floors, query optional. |
| **Data Contracts — Rendered Info** | POI/space list, floor, promotion badge. |
| **Data Contracts — Outputs** | poiId/start destination tùy caller. |
| **State Matrix — Initial/Default State** | Hiển thị pOI/space list, floor, promotion badge. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | List skeleton. |
| **State Matrix — Empty State** | Không khớp → chỉnh query/filter. |
| **State Matrix — Error State** | Không có map/cửa hàng → back catalog. |
| **Triggers & Routing Map** | Tap → POI detail/map focus; Back giữ building scope. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V48 — Ưu đãi · `/offers`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Khám phá promotions đang khả dụng. |
| **Data Contracts — Inputs** | buildingId/filter optional, query. |
| **Data Contracts — Rendered Info** | Ảnh, tiêu đề, POI, building, thời gian và trạng thái. |
| **Data Contracts — Outputs** | promotionId. |
| **State Matrix — Initial/Default State** | Hiển thị ảnh, tiêu đề, POI, building, thời gian và trạng thái. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Cards skeleton, pagination nếu endpoint hỗ trợ. |
| **State Matrix — Empty State** | Chưa có ưu đãi → empty, vẫn truy cập cửa hàng. |
| **State Matrix — Error State** | Mạng → Retry; không gọi voucher đã hết hạn là đang diễn ra. |
| **Triggers & Routing Map** | Tap → /offers/:id; đổi building/query → filter; không bắt đầu chỉ đường. |
| **Transition / dismissal** | Tab switch giữ stack/state riêng; detail dùng push, Back pop; Reduce Motion giảm chuyển động. |

### V49 — Ưu đãi trong tòa nhà · `/buildings/:buildingId/offers`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem toàn bộ ưu đãi của building. |
| **Data Contracts — Inputs** | buildingId. |
| **Data Contracts — Rendered Info** | Promotion list có POI linkage. |
| **Data Contracts — Outputs** | promotionId. |
| **State Matrix — Initial/Default State** | Hiển thị promotion list có POI linkage. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | List skeleton. |
| **State Matrix — Empty State** | Không có promotion → empty đúng scope. |
| **State Matrix — Error State** | Không trộn offers các building khi API scope lỗi. |
| **Triggers & Routing Map** | Tap → detail; Back → building giữ scroll. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V50 — Chi tiết ưu đãi · `/offers/:promotionId`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Đọc nội dung và điều kiện ưu đãi. |
| **Data Contracts — Inputs** | Promotion/offer ID, owner poi optional. |
| **Data Contracts — Rendered Info** | Title, ảnh, dates, terms, POI/building. |
| **Data Contracts — Outputs** | Open POI hoặc direction intent. |
| **State Matrix — Initial/Default State** | Hiển thị title, ảnh, dates, terms, POI/building. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Hydrate nếu ID-only. |
| **State Matrix — Empty State** | Chưa gắn POI → ẩn CTA tới POI. |
| **State Matrix — Error State** | Expired/inactive → trạng thái rõ; không cho redeem giả. |
| **Triggers & Routing Map** | Xem cửa hàng → /offers/:id/poi; Chỉ đường chỉ sau CTA explicit; Back → feed. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V51 — POI từ ưu đãi · `/offers/:promotionId/poi`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Resolve cửa hàng gắn ưu đãi. |
| **Data Contracts — Inputs** | Promotion poi/building identifiers. |
| **Data Contracts — Rendered Info** | POI detail sau fetch. |
| **Data Contracts — Outputs** | POI target. |
| **State Matrix — Initial/Default State** | Hiển thị pOI detail sau fetch. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | POI skeleton. |
| **State Matrix — Empty State** | Offer không POI → quay detail với lời nhắc. |
| **State Matrix — Error State** | POI không còn → không điều hướng nhầm. |
| **Triggers & Routing Map** | Resolve → /pois/:id cùng semantics; Back → offer. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V52 — Sự kiện · `/events`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Duyệt sự kiện theo scope. |
| **Data Contracts — Inputs** | buildingId/poiId/filter optional. |
| **Data Contracts — Rendered Info** | Ảnh, title, thời gian, building, địa điểm. |
| **Data Contracts — Outputs** | eventId. |
| **State Matrix — Initial/Default State** | Hiển thị ảnh, title, thời gian, building, địa điểm. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Cards skeleton. |
| **State Matrix — Empty State** | Không sự kiện → empty. |
| **State Matrix — Error State** | Fetch lỗi → Retry giữ scope. |
| **Triggers & Routing Map** | Tap → /events/:id; Back → caller. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V53 — Chi tiết sự kiện · `/events/:eventId`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem nội dung và nơi tổ chức. |
| **Data Contracts — Inputs** | event/ID, building/poi context. |
| **Data Contracts — Rendered Info** | Thời gian, mô tả, ảnh, organizer/location public. |
| **Data Contracts — Outputs** | JourneyIntent hoặc open POI/building. |
| **State Matrix — Initial/Default State** | Hiển thị thời gian, mô tả, ảnh, organizer/location public. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Hydrate skeleton. |
| **State Matrix — Empty State** | Không POI → chỉ hiện mô tả vị trí, không tạo endpoint. |
| **State Matrix — Error State** | Cancelled/expired/missing → nhãn đúng, bảo toàn back. |
| **Triggers & Routing Map** | Đến sự kiện → /events/:id/journey; xem building → scoped adapter; xem POI → scoped adapter. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V54 — Building từ sự kiện · `/events/:eventId/building`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Resolve đúng trung tâm tổ chức. |
| **Data Contracts — Inputs** | event buildingId. |
| **Data Contracts — Rendered Info** | Building details. |
| **Data Contracts — Outputs** | BuildingModel/route intent. |
| **State Matrix — Initial/Default State** | Hiển thị building details. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Building skeleton. |
| **State Matrix — Empty State** | Thiếu building → thông báo địa điểm chưa rõ. |
| **State Matrix — Error State** | Resolve lỗi → event detail. |
| **Triggers & Routing Map** | Success → building detail cùng scope; Back → event. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V55 — POI từ sự kiện · `/events/:eventId/poi`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Resolve POI gắn sự kiện. |
| **Data Contracts — Inputs** | event poiId/buildingId. |
| **Data Contracts — Rendered Info** | POI details. |
| **Data Contracts — Outputs** | Destination. |
| **State Matrix — Initial/Default State** | Hiển thị pOI details. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | POI skeleton. |
| **State Matrix — Empty State** | Không poiId → không mở. |
| **State Matrix — Error State** | POI khác building/missing → lỗi dữ liệu. |
| **Triggers & Routing Map** | Success → POI detail; route dùng event context; Back → event. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V56 — Hành trình sự kiện · `/events/:eventId/journey`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Nối chặng ngoài nhà và trong nhà tới event. |
| **Data Contracts — Inputs** | event, building, linked POI optional. |
| **Data Contracts — Rendered Info** | Current stage, destination, completion. |
| **Data Contracts — Outputs** | arrived/completed/cancelled. |
| **State Matrix — Initial/Default State** | Hiển thị current stage, destination, completion. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Loading từng stage, không mất intent. |
| **State Matrix — Empty State** | Không linked POI → mô tả event và mở bản đồ, không indoor route giả. |
| **State Matrix — Error State** | Hủy stage không báo hoàn thành; context mismatch → quay detail. |
| **Triggers & Routing Map** | Outdoor arrival → indoor handoff; QR/start→guidance; indoor completed→event arrival; Back trở đúng owner. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V57 — Gợi ý cá nhân · `/recommendations`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem gợi ý riêng biệt với directory và promotion. |
| **Data Contracts — Inputs** | Visitor preferences, building scope optional. |
| **Data Contracts — Rendered Info** | Recommended POIs, lý do nếu response có. |
| **Data Contracts — Outputs** | POI selection/attribution. |
| **State Matrix — Initial/Default State** | Hiển thị recommended POIs, lý do nếu response có. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton block. |
| **State Matrix — Empty State** | Không consent/profile → CTA thiết lập, vẫn xem directory. |
| **State Matrix — Error State** | AI/reco lỗi → fallback danh mục, không giả cá nhân hóa. |
| **Triggers & Routing Map** | Tap → POI; thiết lập → preferences; Back giữ scope. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V58 — Trợ lý · `/assistant`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Hỏi và nhận gợi ý hành động có context. |
| **Data Contracts — Inputs** | Session, building/start/location context optional. |
| **Data Contracts — Rendered Info** | Messages, typed cards/actions, clarification. |
| **Data Contracts — Outputs** | Chat request, selected POI/event/building/route intent. |
| **State Matrix — Initial/Default State** | Hiển thị messages, typed cards/actions, clarification. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Typing indicator; mỗi turn request bounded. |
| **State Matrix — Empty State** | Chưa chat → gợi ý prompt ngắn. |
| **State Matrix — Error State** | AI/network/schema lỗi → retry và search fallback. |
| **Triggers & Routing Map** | Send → API; action validated → target route; REQUEST_LOCATION xin consent; QR source → sheet; history → /assistant/history. |
| **Transition / dismissal** | Tab switch giữ stack/state riêng; detail dùng push, Back pop; Reduce Motion giảm chuyển động. |

### V59 — Lịch sử trợ lý · `/assistant/history`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Đọc các phiên hội thoại đã lưu. |
| **Data Contracts — Inputs** | Conversation ID optional. |
| **Data Contracts — Rendered Info** | Conversation/messages và thời gian. |
| **Data Contracts — Outputs** | Conversation selection. |
| **State Matrix — Initial/Default State** | Hiển thị conversation/messages và thời gian. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | List/message skeleton. |
| **State Matrix — Empty State** | Chưa có history → empty. |
| **State Matrix — Error State** | Fetch lỗi → Retry; không lộ vị trí nhạy cảm qua log. |
| **Triggers & Routing Map** | Tap phiên → đọc/khôi phục theo contract; Back → assistant. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V60 — Sự kiện trong trợ lý · `/assistant/event-sheet`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem event card mà không mất chat. |
| **Data Contracts — Inputs** | Validated event payload/ID. |
| **Data Contracts — Rendered Info** | Event facts và CTA. |
| **Data Contracts — Outputs** | Event journey/open detail. |
| **State Matrix — Initial/Default State** | Hiển thị event facts và CTA. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Hydrate indicator. |
| **State Matrix — Empty State** | Event thiếu location → CTA building/detail. |
| **State Matrix — Error State** | Card không còn hợp lệ → lỗi ngắn. |
| **Triggers & Routing Map** | CTA → đóng sheet rồi mở event/journey; swipe → assistant giữ conversation. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V61 — Đã lưu · `/saved`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem building và POI yêu thích. |
| **Data Contracts — Inputs** | Session, type filter. |
| **Data Contracts — Rendered Info** | Favorites grouped/type, availability. |
| **Data Contracts — Outputs** | Open target/remove favorite. |
| **State Matrix — Initial/Default State** | Hiển thị favorites grouped/type, availability. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | List skeleton. |
| **State Matrix — Empty State** | Chưa lưu → CTA tìm địa điểm. |
| **State Matrix — Error State** | 401 → login; deleted target giữ nhãn hoặc cho xóa. |
| **Triggers & Routing Map** | Tap target → đúng detail; bỏ lưu cập nhật sau API success hoặc rollback optimistic. |
| **Transition / dismissal** | Tab switch giữ stack/state riêng; detail dùng push, Back pop; Reduce Motion giảm chuyển động. |

### V62 — Tài khoản · `/profile`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Điểm vào hồ sơ và quản lý Visitor. |
| **Data Contracts — Inputs** | SessionUser. |
| **Data Contracts — Rendered Info** | Account, preferences summary, reviews, incidents, settings, logout. |
| **Data Contracts — Outputs** | Profile/settings intents. |
| **State Matrix — Initial/Default State** | Hiển thị account, preferences summary, reviews, incidents, settings, logout. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton theo vùng. |
| **State Matrix — Empty State** | Thiếu profile → retry; không coi signed-in là guest chỉ vì GET lỗi. |
| **State Matrix — Error State** | ACCOUNT_NOT_ACTIVE khác lỗi mạng; token hết hạn → recovery. |
| **Triggers & Routing Map** | Tap từng mục → route tương ứng; Đăng xuất → clear/revoke flow, reset stack. |
| **Transition / dismissal** | Tab switch giữ stack/state riêng; detail dùng push, Back pop; Reduce Motion giảm chuyển động. |

### V63 — Sửa hồ sơ · `/profile/edit`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Sửa dữ liệu cá nhân. |
| **Data Contracts — Inputs** | UserAccount. |
| **Data Contracts — Rendered Info** | Name, phone/address nếu contract cho phép, avatar. |
| **Data Contracts — Outputs** | Updated UserAccount về caller. |
| **State Matrix — Initial/Default State** | Hiển thị name, phone/address nếu contract cho phép, avatar. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Spinner save/upload riêng. |
| **State Matrix — Empty State** | Trường optional trống được giữ null theo API. |
| **State Matrix — Error State** | Validation field/mạng giữ edits; không pop trước success. |
| **Triggers & Routing Map** | Lưu → pop updated account; avatar → source dialog; Back với edits → discard confirmation. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V64 — Nguồn ảnh hồ sơ · `/profile/avatar-source`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Chọn nguồn hoặc xóa avatar. |
| **Data Contracts — Inputs** | Current avatar URL. |
| **Data Contracts — Rendered Info** | Camera, thư viện, xóa nếu có. |
| **Data Contracts — Outputs** | ImageSource hoặc delete intent. |
| **State Matrix — Initial/Default State** | Hiển thị camera, thư viện, xóa nếu có. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Upload progress do edit page. |
| **State Matrix — Empty State** | Hủy không thay avatar. |
| **State Matrix — Error State** | Denied/upload lỗi giữ avatar trước. |
| **Triggers & Routing Map** | Chọn → system picker → upload; xóa→API success mới clear. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V65 — Sửa sở thích · `/profile/preferences`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Cập nhật consent và sở thích sau onboarding. |
| **Data Contracts — Inputs** | Current preferences + catalogs. |
| **Data Contracts — Rendered Info** | Selections, personalization toggle, route mode. |
| **Data Contracts — Outputs** | Updated preferences, pop true. |
| **State Matrix — Initial/Default State** | Hiển thị selections, personalization toggle, route mode. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton load; save khóa action. |
| **State Matrix — Empty State** | Catalog thiếu → retry; lựa chọn cũ không âm thầm xóa. |
| **State Matrix — Error State** | API validation giữ bản edit; inactive IDs yêu cầu sửa. |
| **Triggers & Routing Map** | Save → PUT → pop true; Back giữ hoặc confirm discard. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V66 — AI hiểu gì về bạn · `/profile/personalization`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Minh bạch dữ liệu cá nhân hóa. |
| **Data Contracts — Inputs** | Preferences/profile response. |
| **Data Contracts — Rendered Info** | Dữ liệu người dùng đã cung cấp và các trường response thực có. |
| **Data Contracts — Outputs** | Edit preferences. |
| **State Matrix — Initial/Default State** | Hiển thị dữ liệu người dùng đã cung cấp và các trường response thực có. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton. |
| **State Matrix — Empty State** | Chưa có profile → giải thích ngắn/Thiết lập. |
| **State Matrix — Error State** | Không diễn giải profile rỗng thành đánh giá cá nhân. |
| **Triggers & Routing Map** | Sửa → /profile/preferences; refresh sau pop; Back profile. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V67 — Thông tin bản đồ và 3D · `/settings/map`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Thông báo các tùy chọn bản đồ hiện hỗ trợ. |
| **Data Contracts — Inputs** | Local capability info. |
| **Data Contracts — Rendered Info** | Thông tin map/3D; khả năng chưa nối ghi rõ. |
| **Data Contracts — Outputs** | Không config thật nếu chưa nối renderer. |
| **State Matrix — Initial/Default State** | Hiển thị thông tin map/3D; khả năng chưa nối ghi rõ. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không API cấu hình map hiện có. |
| **State Matrix — Empty State** | Chưa hỗ trợ → nhãn thay vì toggle giả. |
| **State Matrix — Error State** | Không báo lưu thành công khi chưa có persistence. |
| **Triggers & Routing Map** | Back profile; target PRD chỉ bật toggle sau wiring + tests. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V68 — Thông báo và sở thích nhận tin · `/notifications`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem inbox và điều chỉnh loại thông báo. |
| **Data Contracts — Inputs** | Session, optional target intent. |
| **Data Contracts — Rendered Info** | Inbox, unread, preference switches. |
| **Data Contracts — Outputs** | Read state, preference update, target route. |
| **State Matrix — Initial/Default State** | Hiển thị inbox, unread, preference switches. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton; spinner switch khi save. |
| **State Matrix — Empty State** | Chưa có thông báo → empty. |
| **State Matrix — Error State** | Lỗi fetch/save rollback; target unavailable→fallback detail/list. |
| **Triggers & Routing Map** | Tap incident→own report detail; unsupported type không mở staff route; pagination và các loại còn thiếu là gap. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V69 — Đánh giá công khai · `/reviews`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Đọc đánh giá của building/POI. |
| **Data Contracts — Inputs** | Target kind/id, pagination. |
| **Data Contracts — Rendered Info** | Rating, text, ảnh, author public, replies. |
| **Data Contracts — Outputs** | Compose/detail intent. |
| **State Matrix — Initial/Default State** | Hiển thị rating, text, ảnh, author public, replies. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | List skeleton/load more. |
| **State Matrix — Empty State** | Chưa đánh giá → Viết đánh giá. |
| **State Matrix — Error State** | Fetch lỗi giữ trang cũ. |
| **Triggers & Routing Map** | Viết → /reviews/new; photo → gallery; Back → target; không biến review report wrapper thành UI đã có. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V70 — Viết/sửa đánh giá · `/reviews/new`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Gửi đánh giá cho đúng target. |
| **Data Contracts — Inputs** | Target building/POI; review draft optional. |
| **Data Contracts — Rendered Info** | Stars, comment optional, photo previews. |
| **Data Contracts — Outputs** | Created/updated review. |
| **State Matrix — Initial/Default State** | Hiển thị stars, comment optional, photo previews. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Upload/save indicator, chặn lặp. |
| **State Matrix — Empty State** | Chưa rating → disabled; comment optional theo form. |
| **State Matrix — Error State** | Upload lỗi giữ draft; server validation không xóa ảnh. |
| **Triggers & Routing Map** | Thêm ảnh→media source; Submit success→pop/refresh owner; Back edits→discard. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V71 — Đánh giá của tôi · `/profile/reviews`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem đánh giá của chính mình. |
| **Data Contracts — Inputs** | Session. |
| **Data Contracts — Rendered Info** | Own reviews và status/reply. |
| **Data Contracts — Outputs** | reviewId. |
| **State Matrix — Initial/Default State** | Hiển thị own reviews và status/reply. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton. |
| **State Matrix — Empty State** | Chưa đánh giá → empty. |
| **State Matrix — Error State** | Fetch lỗi Retry; continuation chưa đầy đủ phải bổ sung. |
| **Triggers & Routing Map** | Tap → /profile/reviews/:id; refresh sau edit/delete. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V72 — Chi tiết đánh giá cá nhân · `/profile/reviews/:reviewId`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem/sửa/xóa đánh giá và phản hồi. |
| **Data Contracts — Inputs** | Own reviewId. |
| **Data Contracts — Rendered Info** | Target, rating/comment/photos/replies/status. |
| **Data Contracts — Outputs** | Updated/deleted result. |
| **State Matrix — Initial/Default State** | Hiển thị target, rating/comment/photos/replies/status. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton; delete spinner. |
| **State Matrix — Empty State** | Review removed → back refresh. |
| **State Matrix — Error State** | 403 không truy cập người khác; 404→list. |
| **Triggers & Routing Map** | Sửa → composer; Xóa → confirm; ảnh→gallery; Back trả mutation result. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V73 — Xóa đánh giá · `/reviews/delete-dialog`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xác nhận xóa đánh giá cá nhân. |
| **Data Contracts — Inputs** | Own reviewId. |
| **Data Contracts — Rendered Info** | Hủy/Xóa. |
| **Data Contracts — Outputs** | Delete result. |
| **State Matrix — Initial/Default State** | Hiển thị hủy/Xóa. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Khóa confirm trong request. |
| **State Matrix — Empty State** | Review đã xóa → refresh list. |
| **State Matrix — Error State** | API lỗi giữ detail. |
| **Triggers & Routing Map** | Hủy pop; Xóa success → pop detail và refresh list. |
| **Transition / dismissal** | Modal fade/scale nhẹ; quyết định trả typed result; không pop parent ngoài ý muốn. |

### V74 — Báo cáo đánh giá · `/reviews/report-sheet`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Báo nội dung review không phù hợp. |
| **Data Contracts — Inputs** | reviewId, reason. |
| **Data Contracts — Rendered Info** | Lý do và mô tả optional. |
| **Data Contracts — Outputs** | Report result. |
| **State Matrix — Initial/Default State** | Hiển thị lý do và mô tả optional. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Spinner submit. |
| **State Matrix — Empty State** | Chưa lý do → disabled. |
| **State Matrix — Error State** | Duplicate/permission/network theo BE. |
| **Triggers & Routing Map** | Gửi success đóng sheet; cancel giữ review; cần triển khai UI chứ chưa coi wrapper là feature. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V75 — Báo cáo sự cố · `/incidents/new`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Gửi sự cố theo địa điểm trong building. |
| **Data Contracts — Inputs** | building/poi/space/floor scope, draft optional. |
| **Data Contracts — Rendered Info** | Category, description, attachments, location. |
| **Data Contracts — Outputs** | Incident result; form hiện tại ở lại sau success. |
| **State Matrix — Initial/Default State** | Hiển thị category, description, attachments, location. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Upload và submit riêng; chặn lặp. |
| **State Matrix — Empty State** | Thiếu field bắt buộc → inline validation. |
| **State Matrix — Error State** | Upload/API lỗi giữ form; không nhận staff-only fields. |
| **Triggers & Routing Map** | Gửi success→feedback tại màn, không tự pop theo hiện trạng; Back dirty→discard; ảnh→source/gallery. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V76 — Chọn ảnh đính kèm · `/media/source-sheet`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Chọn camera hoặc thư viện cho review/report. |
| **Data Contracts — Inputs** | Caller, attachment limits. |
| **Data Contracts — Rendered Info** | Camera/Thư viện/Hủy. |
| **Data Contracts — Outputs** | Picked file handles. |
| **State Matrix — Initial/Default State** | Hiển thị camera/Thư viện/Hủy. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | System picker; upload do caller. |
| **State Matrix — Empty State** | Hủy→null. |
| **State Matrix — Error State** | Permission/size/format lỗi giữ draft. |
| **Triggers & Routing Map** | Chọn nguồn→/system/media-picker; swipe đóng sheet; không upload khi đã hủy. |
| **Transition / dismissal** | Slide-up; kéo xuống chỉ dismiss nếu không có mutation/dirty data; giữ state parent. |

### V77 — Bỏ bản nháp · `/draft/discard-dialog`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Ngăn mất nội dung chưa lưu. |
| **Data Contracts — Inputs** | Dirty form và owner route. |
| **Data Contracts — Rendered Info** | Tiếp tục sửa/Bỏ. |
| **Data Contracts — Outputs** | discard bool. |
| **State Matrix — Initial/Default State** | Hiển thị tiếp tục sửa/Bỏ. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không request. |
| **State Matrix — Empty State** | Không dirty → không mở. |
| **State Matrix — Error State** | Không áp dụng API. |
| **Triggers & Routing Map** | Bỏ→pop form đúng một lần; tiếp tục/Back→giữ form; không discard âm thầm do swipe. |
| **Transition / dismissal** | Modal fade/scale nhẹ; quyết định trả typed result; không pop parent ngoài ý muốn. |

### V78 — Gửi báo cáo thành công · `/incidents/submitted-dialog`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xác nhận nhận báo cáo. |
| **Data Contracts — Inputs** | Created report ID nếu response có. |
| **Data Contracts — Rendered Info** | Thông báo thành công, trạng thái tiếp nhận. |
| **Data Contracts — Outputs** | Open own report intent đề xuất. |
| **State Matrix — Initial/Default State** | Hiển thị thông báo thành công, trạng thái tiếp nhận. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không tải thêm để hiển thị success. |
| **State Matrix — Empty State** | Response thiếu ID → không tạo link detail giả. |
| **State Matrix — Error State** | Đã success nhưng refresh lỗi không gửi lại report. |
| **Triggers & Routing Map** | Đóng→ở lại form hiện tại; Xem báo cáo nếu có ID→own detail theo target PRD. |
| **Transition / dismissal** | Modal fade/scale nhẹ; quyết định trả typed result; không pop parent ngoài ý muốn. |

### V79 — Báo cáo của tôi · `/profile/incidents`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Theo dõi các sự cố do mình gửi. |
| **Data Contracts — Inputs** | Session; page/size. |
| **Data Contracts — Rendered Info** | Report status, building/location, ngày, category. |
| **Data Contracts — Outputs** | Incident id; pagination cursor/page. |
| **State Matrix — Initial/Default State** | Hiển thị report status, building/location, ngày, category. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton; load-more cuối list. |
| **State Matrix — Empty State** | Chưa có báo cáo → empty. |
| **State Matrix — Error State** | Load-more lỗi giữ items; payload sai là error. |
| **Triggers & Routing Map** | Tap→/profile/incidents/:id; refresh/pagination chống duplicate. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V80 — Chi tiết báo cáo của tôi · `/profile/incidents/:incidentId`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xem trạng thái và phản hồi xử lý. |
| **Data Contracts — Inputs** | Own incidentId. |
| **Data Contracts — Rendered Info** | Description/photos, location, status, timestamps, resolution note. |
| **Data Contracts — Outputs** | Cancel outcome. |
| **State Matrix — Initial/Default State** | Hiển thị description/photos, location, status, timestamps, resolution note. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Skeleton; cancellation progress riêng. |
| **State Matrix — Empty State** | Đã bị gỡ→return list. |
| **State Matrix — Error State** | 403/404 không lộ staff/khách khác; cancel409 refresh. |
| **Triggers & Routing Map** | Hủy khi SUBMITTED→confirm; ảnh→gallery; Back trả changed result, kể cả system Back. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V81 — Hủy báo cáo · `/incidents/cancel-dialog`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xác nhận rút báo cáo còn cho phép. |
| **Data Contracts — Inputs** | incidentId,status SUBMITTED. |
| **Data Contracts — Rendered Info** | Hủy thao tác/Xác nhận hủy. |
| **Data Contracts — Outputs** | Server status CANCELLED. |
| **State Matrix — Initial/Default State** | Hiển thị hủy thao tác/Xác nhận hủy. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Khóa confirm. |
| **State Matrix — Empty State** | Status không còn SUBMITTED → không mở. |
| **State Matrix — Error State** | Concurrent staff accept→409, refresh; không local CANCELLED trước success. |
| **Triggers & Routing Map** | Success→update detail/list dù refresh sau lỗi; Cancel→giữ report. |
| **Transition / dismissal** | Modal fade/scale nhẹ; quyết định trả typed result; không pop parent ngoài ý muốn. |

### V82 — Đăng xuất · `/auth/logout`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Kết thúc phiên Visitor an toàn. |
| **Data Contracts — Inputs** | Refresh token/session. |
| **Data Contracts — Rendered Info** | Progress ngắn. |
| **Data Contracts — Outputs** | Session cleared; route reset. |
| **State Matrix — Initial/Default State** | Hiển thị progress ngắn. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Khóa logout lặp. |
| **State Matrix — Empty State** | Không session→signedOut. |
| **State Matrix — Error State** | BE revoke lỗi cần policy rõ; local token clear failure không giả đã logout. |
| **Triggers & Routing Map** | Revoke/clear theo auth service → login/onboarding reset stack; xóa private navigation context. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V83 — Phiên hết hạn · `/auth/session-recovery`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Khôi phục xác thực mà không mất intent hợp lệ. |
| **Data Contracts — Inputs** | 401 và bounded refresh state. |
| **Data Contracts — Rendered Info** | Đăng nhập lại khi refresh thất bại thực sự. |
| **Data Contracts — Outputs** | Restored session hoặc signedOut. |
| **State Matrix — Initial/Default State** | Hiển thị đăng nhập lại khi refresh thất bại thực sự. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Single-flight refresh; không nhiều spinner toàn app. |
| **State Matrix — Empty State** | Không refresh token→login. |
| **State Matrix — Error State** | Refresh mạng lỗi giữ session recoverable;403 inactive khác401. |
| **Triggers & Routing Map** | Login success→validate returnTo scope; không replay mutation đã success không rõ. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V84 — Hộp xin quyền vị trí OS · `/system/location-permission`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xin quyền foreground theo nền tảng. |
| **Data Contracts — Inputs** | User explicit permission intent. |
| **Data Contracts — Rendered Info** | Native allow/deny UI. |
| **Data Contracts — Outputs** | Permission status, coordinate optional. |
| **State Matrix — Initial/Default State** | Hiển thị native allow/deny UI. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | OS quản lý; có timeout lấy tọa độ. |
| **State Matrix — Empty State** | User dismiss/deny→không tọa độ. |
| **State Matrix — Error State** | Service disabled/deniedForever tách rõ. |
| **Triggers & Routing Map** | Allow→caller; deny→caller vẫn có Để sau; Settings mở external, resume recheck. |
| **Transition / dismissal** | Native OS transition; trả kết quả về caller, không dựng lại UI quyền bằng custom dialog. |

### V85 — Quyền camera và picker OS · `/system/media-picker`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Cho camera/ảnh phục vụ QR và attachment. |
| **Data Contracts — Inputs** | Purpose, media type, file limits. |
| **Data Contracts — Rendered Info** | Native camera/library permissions. |
| **Data Contracts — Outputs** | File hoặc denied/cancel. |
| **State Matrix — Initial/Default State** | Hiển thị native camera/library permissions. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | OS progress. |
| **State Matrix — Empty State** | Cancel không phải lỗi. |
| **State Matrix — Error State** | Limited library/camera denied→fallback khả dụng. |
| **Triggers & Routing Map** | Back/picker result về đúng owner; dispose camera khi background/route closed. |
| **Transition / dismissal** | Native OS transition; trả kết quả về caller, không dựng lại UI quyền bằng custom dialog. |

### V86 — Mở bản đồ ngoài app · `/external/maps`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Mở ứng dụng bản đồ ngoài khi có tọa độ phù hợp. |
| **Data Contracts — Inputs** | Lat/lng building hoặc external place link. |
| **Data Contracts — Rendered Info** | System chooser/app đích. |
| **Data Contracts — Outputs** | Launch bool, lifecycle resume. |
| **State Matrix — Initial/Default State** | Hiển thị system chooser/app đích. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không spinner vô hạn. |
| **State Matrix — Empty State** | Không tọa độ→ẩn CTA. |
| **State Matrix — Error State** | Không app/link launch fail→thông báo, ở lại WayFlo. |
| **Triggers & Routing Map** | Open validated URI; resume→giữ journey; không đánh dấu arrived chỉ vì external app đóng. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V87 — Lỗi kết nối toàn cục · `/system/network-state`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Giữ trải nghiệm ổn định khi mạng chậm/offline. |
| **Data Contracts — Inputs** | Connectivity hint và lỗi request thực tế. |
| **Data Contracts — Rendered Info** | Offline/stale badge, Retry ở vùng bị lỗi. |
| **Data Contracts — Outputs** | Retry intent. |
| **State Matrix — Initial/Default State** | Hiển thị offline/stale badge, Retry ở vùng bị lỗi. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Progress thật khi biết byte count; spinner khi không biết. |
| **State Matrix — Empty State** | Không cache→empty offline có Retry. |
| **State Matrix — Error State** | Không dialog lặp, không coi connectivity=true là API healthy. |
| **Triggers & Routing Map** | Retry theo owner; không tự gửi lại mutation; dismiss banner không sửa network. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V88 — Báo trạng thái thao tác · `/system/feedback`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Phản hồi thành công/lỗi không phá luồng. |
| **Data Contracts — Inputs** | Message, severity, optional action. |
| **Data Contracts — Rendered Info** | Thông báo ngắn đọc được bằng screen reader. |
| **Data Contracts — Outputs** | Optional action. |
| **State Matrix — Initial/Default State** | Hiển thị thông báo ngắn đọc được bằng screen reader. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không blocking animation. |
| **State Matrix — Empty State** | Không message→không render. |
| **State Matrix — Error State** | Deduplicate lỗi lặp; không lộ exception/PII. |
| **Triggers & Routing Map** | Tự đóng hoặc action theo context; không tự điều hướng chỉ vì toast. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V89 — Tùy chọn POI · `/pois/:poiId/actions`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Mở tác vụ phụ cho POI. |
| **Data Contracts — Inputs** | poiId, building scope. |
| **Data Contracts — Rendered Info** | Báo cáo sự cố địa điểm. |
| **Data Contracts — Outputs** | Report intent. |
| **State Matrix — Initial/Default State** | Hiển thị báo cáo sự cố địa điểm. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Không tải. |
| **State Matrix — Empty State** | Không action hợp lệ → ẩn menu. |
| **State Matrix — Error State** | POI mất quyền → đóng menu và báo ngắn. |
| **Triggers & Routing Map** | Chọn báo cáo → đóng menu rồi /incidents/new; tap ngoài/Back → đóng. |
| **Transition / dismissal** | Page dùng push/pop theo nền tảng; state/overlay giữ cùng route owner; không tạo history giả cho mỗi state. |

### V90 — Xóa avatar · `/profile/avatar-delete-dialog`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Xác nhận xóa ảnh cá nhân. |
| **Data Contracts — Inputs** | Current avatar và account. |
| **Data Contracts — Rendered Info** | Hủy/Xóa ảnh. |
| **Data Contracts — Outputs** | Avatar deleted result. |
| **State Matrix — Initial/Default State** | Hiển thị hủy/Xóa ảnh. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | Khóa confirm khi API đang xử lý. |
| **State Matrix — Empty State** | Không avatar → không mở. |
| **State Matrix — Error State** | Delete lỗi giữ ảnh hiện tại. |
| **Triggers & Routing Map** | Xóa success → refresh profile; Hủy/Back không thay ảnh. |
| **Transition / dismissal** | Modal fade/scale nhẹ; quyết định trả typed result; không pop parent ngoài ý muốn. |

### V91 — Đăng nhập Google hệ thống · `/system/google-sign-in`

| Mục | Đặc tả |
|---|---|
| **Mục đích màn hình** | Lấy xác thực Google rồi đổi lấy phiên WayFlo. |
| **Data Contracts — Inputs** | Client configuration và explicit user intent. |
| **Data Contracts — Rendered Info** | Google account chooser/consent. |
| **Data Contracts — Outputs** | Google credential transient → POST google-login. |
| **State Matrix — Initial/Default State** | Hiển thị google account chooser/consent. Dùng dữ liệu thật và đúng scope. |
| **State Matrix — Loading State** | OS flow và backend exchange indicator. |
| **State Matrix — Empty State** | User cancel → login, không lỗi. |
| **State Matrix — Error State** | Client config, provider/network/token lỗi → login có retry. |
| **Triggers & Routing Map** | Success→WayFlo auth result→role gate; không lưu Google token trong URL. |
| **Transition / dismissal** | Native OS transition; trả kết quả về caller, không dựng lại UI quyền bằng custom dialog. |


## 3. GLOBAL EDGE CASES & ERROR HANDLING (Xử lý sự cố toàn hệ thống)

### 3.1 Invalid QR Code

| Tình huống | Xử lý bắt buộc | State / điều hướng | Hiện trạng đối chiếu |
|---|---|---|---|
| QR URL ngoài hệ thống, QR thanh toán, chuỗi sai format | Parse bằng whitelist format; không mở URL tùy ý; “Mã này không thuộc WayFlo”. | Scanner tiếp tục; giữ start/destination cũ. | parseStartPointCode đã có validation, không trực tiếp coi raw payload là anchor. |
| Format hợp lệ nhưng mã không tồn tại/đã vô hiệu | Resolve server; phản hồi START_POINT_NOT_FOUND/404. | Cho scan lại/chọn thủ công; không tạo tọa độ local. | StartPointRemoteDataSource xử lý 404. |
| QR của building khác | So sánh resolved buildingId với expectedBuildingId. | Hiện tên building thật; giữ context hiện tại. Chỉ chuyển building sau xác nhận explicit và reset map/route cũ. | QrStartSource đã từ chối khác building; chuyển context có xác nhận là yêu cầu bổ sung. |
| Scan liên tiếp một mã | Lock một resolve đang chạy, ignore duplicate; release camera khi pop/background. | Một StartPoint/result duy nhất. | QrScanPage có _done và camera release. |
| Camera không dùng được | Mở lựa chọn thư viện hoặc nhập mã; xin quyền lại chỉ sau thao tác người dùng. | Cancel trả null; không tự hoàn tất route setup. | Có gallery/manual fallback. |
| Resolve offline | QR đọc được chưa phải QR đã xác minh; không báo “Đã xác định vị trí”. | Giữ raw code transient cho Retry; anchor cũ không bị thay. | Cần bảo đảm retry UX rõ ràng. |
| QR thuộc map version cũ | Nếu BE trả version/invalid status phải kiểm tra; nếu chưa có version contract cần bổ sung BE. | Invalidate route; tải map hiện hành rồi resolve lại theo quy tắc BE. | Không giả định ResolvedStartPoint hiện có versionId. |

### 3.2 Floor Transition Failure

| Sự kiện | Quy tắc | UI | State mutation |
|---|---|---|---|
| Chạm nút tầng để xem | Đây là browse, không là định vị. | “Đang xem tầng 2”; route và anchor giữ nguyên. | Chỉ đổi viewFloorId. |
| Chặng đi qua thang | Hiện connector, tầng đi/tới, phương thức; ACCESSIBLE không dùng cầu thang. | Sheet nhỏ “Đi thang máy lên tầng 2”. | Chưa đổi confirmedFloor cho tới xác nhận. |
| QR mới đúng tầng đích | Resolve và kiểm tra building/version/connector context. | Feedback ngắn, tiếp tục từ mốc thật. | Cập nhật anchor, confirmedFloor; tăng route revision sau replan. |
| QR mới ở tầng khác dự kiến | Không ép vị trí lên tuyến cũ. | “Bạn đang ở tầng 1. Tìm lại đường?” | Đích giữ; start=QR mới; replan. |
| Thang máy/thang cuốn bị chặn | Block notices + tính lại tuyến theo mode. | Notice trong context; nếu không có tuyến thì không CTA tiếp mù. | Không đổi route khi response cũ về trễ; generation guard. |
| Không có QR xác nhận | Có thể cho người dùng xác nhận thủ công, phải ghi “Vị trí do bạn chọn”. | Không dùng nhãn vị trí chính xác trực tiếp. | confidence=manual; không tự suy diễn di chuyển. |

**Hiện trạng:** RouteController.next() tăng stepIndex thủ công; ở bước cuối chuyển phase arrived và ghi completed. PRD đích phải gắn hành động đó với xác nhận “Đã tới”, không mô tả hiện trạng là tự nhận biết người dùng đã chuyển tầng. Floor-transition sheet riêng chưa xác nhận đã triển khai.

### 3.3 Lost Location State

| Tình huống | Quy tắc xử lý | Điều cấm |
|---|---|---|
| Người dùng đi chệch tuyến nhưng không quét lại QR | App không có cảm biến định vị liên tục được xác nhận, nên không tự phát hiện chắc chắn. Cung cấp “Xác định lại vị trí”. | Không tuyên bố tự phát hiện lệch đường bằng GPS trong mall. |
| Sau QR ban đầu | Lưu lastConfirmedAnchor và thời điểm; nhãn “Vị trí xác nhận gần nhất”. | Không animate marker như đang theo dõi bước chân thật nếu không có positioning engine. |
| Bấm Next/Previous | Thay navigation progress, không biến thành measured x/y. | Không ghi log tọa độ giả từ bước đang xem. |
| App background/resume lâu | Pause camera, timers cần thiết; recheck route/block/map freshness và đề nghị scan lại theo policy. | Không tự coi anchor cũ còn chính xác vô thời hạn. |
| Re-localize thành công | Destination giữ; start mới cùng building; route cũ invalidated; yêu cầu mới có generation. | Không trộn floor coordinates/graph khác building/version. |
| Người dùng không scan lại | Cho xem tuyến cũ với confidence rõ; có thể dừng. | Không chặn mọi thao tác bằng alert lặp. |

**PositionConfidence đề xuất:** unknown / qrConfirmed / manual / stale. Đây là client view-model, không khẳng định BE DTO đã có enum tương ứng.

### 3.4 Offline / Slow Network — SVG / Graph JSON / Map bundle

| Layer | Chính sách đích | UX | Hiện trạng / khoảng trống |
|---|---|---|---|
| Map manifest hiện hành | Validate schema, building scope, version nếu server cung cấp. | Skeleton canvas; Retry theo vùng. | Có API maps/current; chưa xác nhận offline cache bền vững. |
| SVG/vector/GeoJSON/3D assets | Đây là tài nguyên renderer có thể khác nhau; không khẳng định app hiện tải SVG cho mọi bản đồ. | Asset lỗi riêng; 3D lỗi có thể fallback 2D nếu cùng dữ liệu khả dụng. | Cần thống nhất bundle schema theo renderer thực tế. |
| Graph JSON | BE route endpoint là nguồn tính tuyến hiện tại; chỉ lưu graph local nếu có download contract rõ. | Không báo “đã tính offline” khi chỉ có hình map. | Chưa thấy offline pathfinder hoàn chỉnh. |
| Download/cache | Cache theo building + version + asset hash khi có; atomic commit bundle; bỏ bundle partial. | Hiện version/freshness, tải lại được. | Yêu cầu kiến trúc; chưa là cam kết app đang làm. |
| Đang có route, mạng mất | Giữ geometry/instructions trong bộ nhớ nếu đủ; thông báo không cập nhật chặn lối được. | Dẫn đường dạng tham khảo, trạng thái stale rõ. | Không hứa biết block mới khi offline. |
| Chưa có route, mạng mất | Cho xem cached map nếu có; tính tuyến mới chỉ khi local graph+engine đã được kiểm chứng. | “Cần kết nối để tìm đường” + Retry. | BE route không gọi được thì không dựng route giả. |
| QR resolve offline | Chỉ dùng resolved cache nếu được phép và version/TTL còn hợp lệ; mặc định cần mạng. | Không update anchor từ QR chưa resolve. | Cache QR chưa xác nhận có. |
| Mạng chậm | Read timeout hiện cấu hình 12 giây ở Dio; thông báo chậm trong loading mutation sau 6 giây không phải timeout API. | Chỉ báo vô định; không % giả, không delay cho đẹp. | Đã có saving overlay; phải profile live để biết nguyên nhân latency. |
| Mutation timeout | Kết quả có thể đã ghi trên BE. GET reconcile trước khi retry create; idempotency key chỉ dùng khi BE hỗ trợ. | Giữ draft, cho Retry có kiểm soát. | Không tự retry mù incident/review/transaction. |
| Request chồng | Cancel hoặc bỏ response cũ theo generation và mounted. | Không giật về query/floor/route cũ. | RouteController đã có generation guard; cần áp dụng nhất quán nơi khác. |

### 3.5 Global reliability, accessibility và security

| Vấn đề | Acceptance requirement |
|---|---|
| Auth | Refresh single-flight; 401, 403 inactive và network failure phân biệt; không xóa token do timeout đơn thuần. |
| Authorization | Mọi /me mutation cần session; target từ AI/notification/QR phải hydrate và kiểm tra scope; UI ẩn staff controls không thay thế BE authorization. |
| Map scope | buildingId là khóa bắt buộc; floor phải thuộc building; tất cả endpoint và geometry cùng version tương thích. |
| Ngày/ưu đãi | Parse timezone có chủ đích; ACTIVE không tự đồng nghĩa đang trong khung giờ; ngày thiếu không tạo nhãn “đang diễn ra”. |
| Lưu yêu thích | Optimistic chỉ khi có rollback; tap lặp dedupe; 404 target refresh. |
| Navigation logs | Best-effort, không chặn thao tác hoàn tất/hủy; đúng completed/cancelled, tránh double-close. |
| Back | Hủy overlay trước; sheet trước page; route owner biết có được pop không; không pop hai lần mù ngoài flow đã xác định. |
| Loading | Blur full-screen chỉ cho mutation cần khóa; read skeleton/local progress; không khóa cả app do section promotion lỗi. |
| Draft | Report/review/preferences giữ dữ liệu khi upload/API lỗi; confirm bỏ nội dung; không store password/resetToken vào route persistent. |
| Privacy | Tọa độ, credential và token không vào analytics/log; quyền vị trí optional cho khám phá; không đổi consent khi chỉ skip khảo sát. |
| Accessibility | Text scale 1×/2×; labels tiếng Việt có dấu; focus chuyển tới title khi push, tới lỗi khi submit fail; 44pt touch; không chỉ dùng màu để thể hiện chọn/lỗi. |
| Reduce Motion | Thay pulse/rotation bằng feedback tĩnh; không timer giả; artwork không mang thông tin bắt buộc chỉ bằng animation. |
| Keyboard | Tap ngoài/drag dismiss; focus field lỗi; CTA không che nội dung; các sheet cuộn theo inset. |

## 4. END-TO-END NAVIGATION FLOWCHART

### 4.1 Journey chính

```mermaid
flowchart TD
  A[App open] --> S[Splash: restore session]
  S -->|Signed out| O[Onboarding]
  O --> L[Login / Register / OTP]
  L --> G{Visitor role valid?}
  G -->|No| X[Role-safe destination / auth error]
  G -->|Yes| P{Setup completed or skipped?}
  S -->|Visitor session valid| P
  S -->|Network restore failure| RR[Retry / explicit sign in again]
  RR --> S
  P -->|No| W[Welcome survey]
  W -->|Start| U[User type: single]
  U --> V[Visit purpose: multiple]
  V --> I[Interests: multiple]
  I --> LP[Location explanation]
  LP -->|Allow or Later| REV[Review selections]
  REV -->|Edit| I
  REV -->|Complete| SAVE[Save overlay: PUT preferences]
  SAVE -->|Error| REV
  SAVE -->|Success + local completion| H[Home: outdoor map]
  W -->|Later: local completion, no forced consent| H
  P -->|Yes| H
  H --> SEARCH[Search / Categories]
  H --> AS[Assistant]
  H --> OF[Offers]
  H --> FAV[Saved]
  H --> PRO[Profile]
  SEARCH --> B[Building detail]
  SEARCH --> POI[POI detail]
  SEARCH --> EV[Event detail]
  OF --> OD[Offer detail]
  OD -->|Explicit view store| POI
  FAV --> B
  FAV --> POI
  AS -->|Validated action| B
  AS -->|Validated action| POI
  AS -->|Validated action| EV
  B --> CAT[All stores by floor]
  CAT --> POI
  EV --> J[Event journey intent]
  POI --> NAV{Already at target building?}
  J --> NAV
  B --> NAV
  NAV -->|No / user chooses outdoor route| OUT[Outdoor directions]
  OUT -->|User confirms building arrival| HAND[Handoff: target POI or event context]
  HAND --> MAP[Indoor 2D / 3D map]
  NAV -->|Yes| MAP
  MAP --> SET[Route setup]
  SET --> QR[QR scan / image / manual code]
  SET --> PICK[Manual starting POI or space]
  QR --> RES[Resolve server: building + floor + coordinates]
  RES -->|Invalid / wrong building| SET
  RES -->|Valid same building| START[Confirmed StartPoint]
  PICK --> START
  START --> ROUTE[Find route on published map]
  ROUTE -->|No route / blocked / network| ERR[Retry / new mode / new start]
  ERR --> SET
  ROUTE --> OK[Overview: floors + steps + notices]
  OK -->|Begin| GUIDE[Guidance: manual progress, QR anchor]
  GUIDE --> FT{Floor transition?}
  FT -->|Yes| CONF[Confirm or rescan actual floor]
  CONF --> GUIDE
  FT -->|No| ARR{User confirms arrival?}
  ARR -->|Not yet| GUIDE
  ARR -->|Yes| DONE[Complete log best-effort]
  GUIDE -->|Wrong way / stale anchor| RELOC[Relocalize]
  RELOC --> QR
  GUIDE -->|Stop| STOP[Stop confirmation]
  STOP -->|Keep going| GUIDE
  STOP -->|Confirm| RESET[Clear route/watch; keep map and building]
  DONE --> DET[Destination detail / event context]
  DET --> REVIEW[Review or report incident]
  REVIEW --> DET
  RESET --> MAP
  DET --> H
  PRO --> PREF[Edit preferences / Personalization summary]
  PRO --> IN[My incidents / My reviews / Notifications]
  PRO --> LOGOUT[Logout: clear session and private context]
  LOGOUT --> O
```

### 4.2 Không có POI gắn sự kiện

```mermaid
flowchart LR
  E[Event detail] --> C{Linked POI exists?}
  C -->|Yes| P[POI destination + building]
  C -->|No| D[Organizer description + building map]
  D --> M[Browse indoor directory]
  M -->|User selects actual POI| P
  D --> N[No fabricated indoor route or arrival]
```

### 4.3 State machine chỉ đường

```mermaid
stateDiagram-v2
  [*] --> setup
  setup --> loading: start and destination valid
  loading --> overview: route ready
  loading --> error: API or route failure
  error --> setup: adjust or retry
  overview --> guidance: begin
  guidance --> overview: view overview
  guidance --> guidance: next or previous / confirmed floor
  guidance --> setup: start or mode changed
  guidance --> relocalize: user reports wrong position
  relocalize --> loading: resolved new anchor
  guidance --> arrived: explicit final confirmation
  guidance --> stopped: confirm stop
  overview --> stopped: cancel route
  arrived --> browsing: close completion
  stopped --> browsing: clear route and watcher
  browsing --> setup: new destination
```

**Hiện trạng khác mục tiêu:** source hiện phase arrived được kích hoạt khi Next ở bước cuối. Chưa có bằng chứng cảm biến đo arrival tự động. Mọi màn hình phải tránh lời hứa tracking liên tục hoặc tự phát hiện sai tầng.

## Architecture Mapping — Hợp đồng triển khai production

### A. Route registry và presentation ownership

| Thành phần | Hiện trạng / mục tiêu |
|---|---|
| Root | Navigator hiện tại; đề xuất registry typed routes theo inventory, không bắt buộc thay thư viện router ngay. |
| Tab shell | Năm tab; mỗi tab giữ state/stack hợp lý. Root navigator chứa auth, scanner và global dialogs. |
| Building context | Building3DPage sở hữu camera/view floor/selection. RouteController sở hữu tuyến; đóng POI sheet không dispose tuyến. |
| RouteCoordinator — đề xuất | Quyết định outdoor→indoor→arrival, consume typed results; không dùng chuỗi pop để đoán caller. |
| EventJourneyPage | Adapter điều phối hiện có; target POI optional và callbacks arrived/completed phải phân biệt. |
| Domain boundary | API DTO → repository → domain result → view model. UI không đọc raw Graph JSON rải rác. |
| Read state | idle / loading / data / empty / error / stale; error không được đổi thành empty. |
| Mutation state | idle / submitting / success / failure; một in-flight; optimistic phải rollback. |
| Renderer boundary | 2D/3D dùng chung coordinate contract; renderer mode/camera không thay measured location. |
| App lifecycle | Camera dispose/stop; watcher cancellation khi end/dispose; mounted/generation guards. |

### B. Shared data contracts

Các trường dưới đây là **canonical client contracts đề xuất**, không có nghĩa wire DTO BE đã chứa toàn bộ. Khi ánh xạ phải dùng parser thực và ghi rõ field optional, không sửa endpoint để khớp tài liệu.

| Contract | Fields và invariant |
|---|---|
| SessionContext | accountId, role, email/fullName; token chỉ ở secure storage/service; không đưa token vào route params. |
| VisitorProfileDraft | fullName,email, occupationCode/title, visitPurposeCodes/titles, preferredCategoryIds/names, routeMode, personalizationEnabled, locationAllowed, latitude/longitude optional; giữ cùng draft qua 3 bước. |
| BuildingRef | buildingId required; tên/ảnh chỉ summary optional; hydrate khi cần. |
| PoiRef | poiId, buildingId; floorId optional tới khi hydrate; không suy floor từ tên. |
| EventRef | eventId, buildingId?, poiId?; event không POI vẫn hợp lệ cho detail, không hợp lệ như tọa độ route trong nhà. |
| PromotionRef | promotionId, poiId?/buildingId?, start/end/status/conditions; không tự tạo voucher code hoặc redeem khi BE không hỗ trợ. |
| MapContext | buildingId, publishedVersionId khi nguồn có, schemaVersion/asset hashes nếu nguồn có, floors, geometry, spaces, connectors; bundle partial không được publish vào cache. |
| RouteEndpoint thực tế | Sealed union PoiEndpoint(poiId), SpaceEndpoint(spaceId), KioskEndpoint(kioskId), PointEndpoint(floorId,x,y). Không gửi đồng thời nhiều loại endpoint. |
| ResolvedStartPoint | code, buildingId/buildingName, floorId, x,y, label/subtitle theo parser; version/TTL chỉ có khi BE hỗ trợ; x/y là frame bản đồ, không lat/lng. |
| PositionAnchor — đề xuất | endpoint, source QR/manual, confirmedAt, confidence, buildingId, mapVersion optional; lastConfirmed không đồng nghĩa real-time user position. |
| RouteRequest thực tế | buildingId trong URL; body from,to,mode,language='vi'; modes FASTEST / ACCESSIBLE / FEWEST_TRANSFERS. |
| RouteResult | Geometry/segments/steps từ parser, total distance/time nếu API có, floor references, notices; không hardcode ETA, stairs hay version field chưa có. |
| NavigationSession — đề xuất view model | local sessionId, routeRevision, destination, start, active step, phase, log handle, last block freshness; chỉ một close outcome. |
| JourneyIntent — đề xuất | buildingId, target type/id, linkedPoiId optional, source event/promotion/search/assistant, outdoor-arrived vs indoor-completed; validate on restore. |
| MutationResult | success/updated/deleted/cancelled hoặc typed failure; không dùng null vừa cho cancel vừa cho network error khi caller cần phân biệt. |
| Media | URLs hoặc local file handles + upload state, source/owner IDs; local file không vào URL deep link; sanitize MIME/size theo BE. |
| Pagination | items + page/cursor và hasNext từ API thực; dedupe ID; không giả hasNext dựa số lượng nếu contract có field chính thức. |

### C. API mapping đã đối chiếu tên endpoint

| Use case | Contract nguồn đã kiểm tra | Lưu ý |
|---|---|---|
| Login / Google | POST /api/v1/auth/login; POST /api/v1/auth/google-login | Đổi provider credential lấy WayFlo session. |
| Register / verify | /api/v1/auth/register-visitor; /api/v1/auth/verify-email; /api/v1/auth/verification/resend | Giữ method/request chính xác theo datasource trước triển khai. |
| Password recovery | /api/v1/auth/forgot-password; /api/v1/auth/verify-reset-otp; /api/v1/auth/reset-password | resetToken transient. |
| Refresh / logout | /api/v1/auth/refresh; /api/v1/auth/logout | Không replay mutation không idempotent tùy tiện. |
| Profile | /api/v1/accounts/me; /api/v1/accounts/me/avatar | Chỉ account của session. |
| Survey | /api/v1/personalization/options; /api/v1/poi-categories; GET/PUT /api/v1/accounts/me/preferences | PUT body routeMode,preferredCategories,personalizationEnabled,description. |
| Published map | GET /api/v1/buildings/{buildingId}/maps/current | Map renderer assets theo response thực. |
| QR resolve | GET /api/v1/start-points/{encodedCode}?channel=APP | Parser local rồi server resolve; không dùng scanner output trực tiếp như tọa độ. |
| Route | POST /api/v1/buildings/{buildingId}/map/routes | from,to,mode,language; failure details gồm các mã route/domain. |
| Own incidents | GET /api/v1/accounts/me/incident-reports; GET /{id}; POST /{id}/cancel | SUBMITTED mới có CTA cancel; BE authoritative khi race. |
| Search / event / promotion / review / favorite / notification / assistant | Dùng datasource hiện có trong module tương ứng; inventory không tạo endpoint mới thay BE. | PRD route names không phải REST endpoint. Các phần pagination/FCM/review-report UI cần xác minh và hoàn thiện riêng. |

### D. Startup và consent policy cần chốt trước production

| Vấn đề | Hiện trạng | Yêu cầu |
|---|---|---|
| Splash bình thường | Session restore hợp lệ thường đi home; khảo sát reset là compile flag demo. | Không khẳng định server false hiện đã tự ép khảo sát mỗi cold start. |
| Login gate | Completion hiện dùng server personalizationEnabled OR cờ local. | Tách “đã xem/đã skip onboarding” khỏi “đồng ý cá nhân hóa”; false không tự đồng nghĩa chưa từng khảo sát. |
| Demo reset | Marker revision đã sửa để còn tiếp tục khi local completion false; login cũng nhận reset demo. | Dùng build test; production không đóng gói reset email/revision. |
| Survey submit | Preferences API thành công rồi local completion rồi home; local write lỗi có feedback. | Nếu API success nhưng local thất bại phải reconcile, không nói dữ liệu chưa từng lưu. |
| HIG và ngôn ngữ | Android device thực tế, thiết kế theo tinh thần HIG. | Native OS permissions giữ theo platform; không giả permission iOS trên Android. |

### E. Known gaps / acceptance gates

| Ưu tiên | Khoảng trống / gate | Kết quả cần chứng minh |
|---|---|---|
| P0 | Floor view đang bị người dùng hiểu như location | Thay tầng chỉ view; test anchor không đổi. |
| P0 | QR entry header vẫn dialog giới thiệu | Nối đúng scanner/resolve cùng building, không mở placeholder. |
| P0 | Stop route / marker owner | Stop không pop thừa hoặc văng khỏi app; route log cancelled đúng một lần. |
| P0 | Quyền vị trí và QR | GPS tìm trung tâm ngoài nhà; QR xác định anchor trong nhà; không hứa GPS định vị trong mall. |
| P0 | API latency khảo sát | Đo request/server/secure storage; overlay không được coi là tối ưu latency đã xong. |
| P1 | Đồng bộ offline/version | Download/cache/graph schema và invalidation được BE xác nhận trước khi hứa offline routing. |
| P1 | FCM | Chưa xác nhận device registration và push lifecycle hoàn chỉnh; inbox có không đồng nghĩa push đã hoạt động. |
| P1 | Notification types/pagination | Mở target role-safe, tải tiếp và giữ các preference chưa render khi PUT. |
| P1 | Review report / My Reviews continuation | Wrapper không thay cho UI; list không dừng ở trang đầu. |
| P1 | Assistant | Có thay đổi trên origin/develop chưa merge vào current branch; phải đối chiếu branch trước xác nhận location/building-card capability. |
| P1 | Accessibility | Kiểm thử layout 320×640, 390×844, textScale 1×/2×, screen reader và Reduce Motion. |
| P1 | Long preferences | 1 nhóm, nhiều purpose và nhiều category phải wrap/scroll; footer không che content. |
| P1 | Form mutation | Slow/failure/concurrent submit, back during save, upload partial, retry giữ draft. |
| P2 | Analytics | Content views và navigation logs đúng trigger; không PII hoặc vị trí thô trong chat analytics. |

### F. Evidence và phạm vi kiểm chứng

| Bằng chứng | Nguồn |
|---|---|
| App router chưa tập trung | lib/app/router/temp.dart; call sites Navigator/MaterialPageRoute. |
| Survey và reset demo | lib/features/personalization/presentation/pages; lib/core/storage/onboarding_storage.dart; splash_page.dart; login_page.dart. |
| QR scanner / resolve / scope | lib/features/start_point/presentation/qr_scan_page.dart; data/start_point_remote_data_source.dart; navigation/presentation/start_point_source.dart. |
| Route modes/endpoint/controller | lib/features/navigation/data/models/route_models.dart; data/datasources/route_remote_data_source.dart; presentation/controllers/route_controller.dart. |
| QR header/help và floor UI | lib/features/building/presentation/pages/building_3d_page.dart. |
| Event multi-stage journey | lib/features/visitor/presentation/event_journey_page.dart. |
| Incident cancellation | lib/features/incidents/presentation/visitor_incident_pages.dart; docs/MOBILE_API_ROADMAP_2026_10_27.md. |
| Settings limitations | lib/features/visitor/presentation/visitor_preview_settings_page.dart, mô tả capability trực tiếp trong UI. |
| BE survey save | wayflo-backend/src/main/java/com/wayflo/service/impl/identity/VisitorPreferenceServiceImpl.java: lưu preferences, không chờ tạo animation hay dựng map. |
| Verification level | Static source review + các kết quả test trước đó; không chạy toàn bộ 91 destinations live, không coi PRD là test report. |

**Definition of Done cho triển khai theo PRD:** route registry/typed args được thống nhất, BE schema validated, các gate P0 pass, accessibility và lifecycle tests pass, Android thật và iOS thật/simulator được xác minh riêng; mọi capability chưa có phải giữ nhãn hoặc ẩn CTA, không hiển thị trạng thái thành công giả.

