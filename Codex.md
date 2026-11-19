# Quy ước thiết kế WayFlo Mobile

## Kính nút định vị báo cáo — 19/11/2026

- Đổi nút về tâm trong bộ chọn vị trí sang `LiquidGlassSurface` tròn: nền kính, blur, viền sáng và bóng theo component chung. Giữ 52 × 52, icon xanh 22, vị trí và animation. Chưa xác minh trực quan trên thiết bị; hot reload để xem.

## Bỏ nét thừa trên chấm chọn điểm — 19/11/2026

- Bỏ `drawLine` trong `_IncidentPinPainter` ở `incident_location_picker_page.dart`, nguyên nhân tạo đoạn xanh nhô trên chấm. Giữ vòng sáng, viền trắng, chấm xanh và tọa độ/kích thước ghim. Kiểm tra diff, chưa xem trên thiết bị; hot reload để xem.

## Vị trí nút về tâm — 19/11/2026

- Đưa nút về tâm xuống góc phải, cách mép trên bảng xác nhận 12 và mép phải 16. Nút và bảng nằm chung Column để bám chiều cao nội dung thực tế, bỏ cách đặt theo 48% chiều cao màn hình khiến nút nằm giữa bản đồ. Giữ kích thước và animation. Chưa xem trực tiếp trên thiết bị.

## Nút về tâm và thao tác bản đồ báo cáo — 19/11/2026

- Thêm nút tròn Vừa màn hình trong bộ chọn điểm sự cố, đưa camera về hướng mặc định/zoom vừa mặt bằng bằng animation 380 ms; không thay đổi điểm đã chọn. Đây là về tâm mặt bằng, không xác định GPS trong nhà.
- `incident_location_picker_page.dart`: tách lớp hình học bằng RepaintBoundary, cache kích thước chữ và badge POI để tránh đo/dựng lại mỗi nhịp xoay; thêm trượt giảm tốc khi thả tay. Animation dừng khi bắt đầu thao tác mới và được giải phóng khi đóng màn.
- 12 widget test bộ chọn điểm đã qua, bổ sung kiểm tra về tâm sau xoay/zoom không đổi tọa độ đã chọn. Chưa đo FPS hoặc xác minh trực quan trên điện thoại, chưa khẳng định mượt ngang 3D. Cần hot restart để xem thay đổi State/ticker; chưa build/cài, commit/push.

## Đồng nhất ô nhập báo cáo — 19/11/2026

- Theo yêu cầu xem thử trên app, chỉnh riêng `incident_report_page.dart`: bỏ bóng và lớp nền trang trí kế thừa của ô chọn loại; nút Thêm ảnh nền trắng, viền/chữ xanh, không bóng. Ô mô tả dùng bo control 12; nội dung ô vị trí, ghi chú, chọn loại và mô tả cùng lề trong 16. Giữ thay đổi local có sẵn và luồng gửi/ảnh/vị trí.
- Đã format Dart (formatter hoàn tất, sau đó báo lỗi quyền ghi telemetry); `git diff --check` qua và 9 test `poi_incident_report_test.dart` qua, gồm màn hẹp/chữ lớn, ảnh, gửi lại khi lỗi. Chưa kiểm tra trực quan trên thiết bị; hot reload để xem thử. Chưa commit/push.

## Chọn icon báo cáo sự cố — 19/11/2026

- Người dùng đã chọn mẫu 4: bát giác viền đỏ có dấu chấm than. Đã dùng `Icons.report_outlined` và `WayFloTokens.dangerText` trong `building_3d_page.dart`. Hai nút báo cáo và lấy vị trí dùng chung control 52 × 52, icon 22; giữ thao tác mở form.
- Cập nhật kỳ vọng icon trong `incident_location_picker_test.dart`; 12 test trong file này đã qua, `git diff --check` qua. Dart đã format file nhưng lệnh thoát lỗi do không được ghi telemetry ngoài workspace. Chưa xác minh trên thiết bị; hot reload để xem thay đổi.

## Quy ước làm việc và duy trì ngữ cảnh

- Trao đổi bằng tiếng Việt, ngắn gọn. Đọc code hệ thống trước khi sửa UI; dùng skill `flutter-apple-ui` khi sửa Flutter UI.
- Chỉ commit, push hoặc tạo sub-agent khi người dùng yêu cầu.
- Theo yêu cầu ngày 18/11/2026, cập nhật **liên tục chính file `Codex.md` này** sau mỗi quyết định hoặc thay đổi quan trọng: yêu cầu đã chốt, phạm vi sửa, file liên quan, kết quả kiểm tra, tình trạng build/cài và việc còn chờ. Cập nhật trước khi kết thúc lượt làm việc có thay đổi; không chỉ giữ thông tin trong chat.
- Duy trì một bản trạng thái mới nhất, thay thế thông tin đã lỗi thời; phân biệt kết quả trực tiếp kiểm tra với thông tin bàn giao. Không ghi đã xác minh trên thiết bị nếu mới chỉ build, cài hoặc chạy test.

## Trạng thái bàn giao — 18/11/2026, 11:44 (Asia/Saigon)

### Phạm vi và môi trường

- Chat này tập trung sheet Địa điểm, nền chi tiết POI và bản đồ chỉ đường 3D.
- Repo: `C:\Users\huybe\Desktop\BE_AI\wayflo-mobile`; nhánh đã kiểm tra: `feat/handle-3D`.
- Redmi Note 8: ADB serial `16729b3d`, package `com.wayflo.wayflo_mobile`.
- Các thay đổi đang local; chưa commit hoặc push trong chat này. Trước khi sửa tiếp phải kiểm tra `git status` và diff; không ghi đè thay đổi sẵn có.

### Phương thức chỉ đường: BE và tên trên app

- Đã đọc BE local tại `../wayflo-backend`: `RouteMode.java`, `ModeRules.java`, `RoutePlanner.java`, `RouteReq.java`, `MapRouteController.java`. Chưa xác minh phiên bản BE triển khai trên server.
- API: `POST /api/v1/buildings/{buildingId}/map/routes`; `mode` mặc định `FASTEST`.
- `FASTEST`: cho phép mọi loại thang. Dijkstra chọn tổng chi phí thấp nhất, cộng 20 đơn vị tương đương mét mỗi lần vào connector và 50 cho mỗi tầng thang bộ sau tầng đầu trong cùng lượt đi. Không phải tối ưu thời gian chờ thang thực tế.
- `AVOID_STAIRS`: loại thang bộ; cho phép thang cuốn và thang máy.
- `ACCESSIBLE`: loại thang bộ và thang cuốn; chuyển tầng bằng thang máy. Không suy diễn thành chứng nhận toàn tuyến phù hợp xe lăn.
- Đã chốt và sửa tên dùng chung trong `lib/features/navigation/data/models/route_models.dart`:
  - **Lộ trình đề xuất** — Có thể đi thang bộ, thang cuốn hoặc thang máy (`FASTEST`).
  - **Tránh thang bộ** — Chuyển tầng bằng thang cuốn hoặc thang máy (`AVOID_STAIRS`).
  - **Chỉ dùng thang máy** — Chuyển tầng bằng thang máy, phù hợp xe lăn và xe đẩy (`ACCESSIBLE`).
- Tiêu đề đổi từ “Cách di chuyển” thành **“Tùy chọn lộ trình”** ở `route_setup_page.dart` và `route_panels.dart`.
- Theo yêu cầu, bỏ icon bên trái ba lựa chọn trên trang thiết lập, giữ dấu chọn bên phải. Các mã enum, payload, thuật toán và luồng chỉ đường không đổi.
- Cập nhật nhãn trong `route_setup_design_test.dart`, `route_overview_sheet_test.dart`, `profile_design_test.dart`. Lượt test ban đầu treo và đã dừng; sau đó `route_setup_design_test` và `route_overview_sheet_test` đã qua trong lượt 16 test khi triển khai nút báo sự cố. `profile_design_test` chưa chạy lại thành công. Format `route_setup_page.dart` đã chạy thành công.

### Hiển thị 3D: tách dẫn đường theo mốc và tổng quan nhiều tầng

- Người dùng chốt rõ: **khi dẫn đường, chỉ hiện tầng đang đi nhưng giữ tường và gian hàng thành khối 3D**.
- `RealismRig.tsx` trước đây hạ tường khi camera xa và hạ khối gian hàng gần phẳng khi camera gần. Đã thêm `guiding`; trong chế độ này, tường giữ scale chiều cao 1, khối gian hàng giữ `role.base`, không thay đổi theo khoảng cách camera.
- `WebBuildingView3D.tsx` truyền `guiding={followingMilestone && viewMode === "3d"}`. Cơ chế chọn riêng tầng hiện có được giữ. Không tuyên bố đã sửa camera/tuyến đi: chưa xác định lỗi ở các phần đó.
- Yêu cầu mới nhất 19/11 thay thế quy tắc làm mờ: tổng quan hiện đầy đủ các tầng với màu và khối 3D gốc. Chọn một tầng hiện tầng đó, bấm từng mốc lấy nét vào tầng tương ứng. Đã bỏ cơ chế ghost tầng trong tổng quan chỉ đường, giữ ghost khi duyệt tầng ngoài lộ trình như trước.
- Đã đối chiếu nhánh `feat/UI-Promotion` theo yêu cầu. Camera theo mốc vẫn dùng phối cảnh 3D tiến gần từ phía sau mốc. Tổng quan dùng khung các điểm tuyến và cao độ tầng, bỏ lấy nét vào POI cũ. `showRoute`, `showRouteFloor`, `showWholeBuilding` xóa điểm lấy nét trước đó; NativeCamera không chạy animation POI trong tổng quan tuyến.
- “Xem lộ trình” gọi lại tổng quan tuyến, không chỉ mở sheet. Giữ OwnerThreeMapView bằng GlobalKey khi chuyển bố cục để tránh tạo lại WebView giữa các trạng thái.
- Đã xác định lỗi fallback `data`: `_sync` đọc Polygon vùng chặn như LineString rồi ép List thành num. Đã tách chuyển Point/LineString/Polygon bằng `ownerRouteFeatures` và có test vùng chặn đi cùng tuyến. Đây là nguyên nhân cụ thể tìm được khi đối chiếu ảnh có khu vực bị chặn.
- Sheet tổng quan có thêm nấc thu gọn bằng kéo xuống, mở lại bằng “Xem lộ trình”. Sheet từng mốc cũng kéo thanh nắm xuống để thu gọn, kéo lên để mở lại.
- Đã build bundle thành công, 69 test JavaScript qua. Flutter: 10 test model/sheet/guidance/loading qua; lượt bổ sung 17 test GeoJSON/model/sheet qua, có regression cho vùng chặn và xóa focus cũ. APK cuối đang build; chưa xác minh hình ảnh sau cài.

### Sheet Địa điểm và nền POI — thông tin từ bàn giao đầu chat

- Sheet được mô tả đã bám tay và snap ba nấc (gọn, nửa, toàn màn hình), dùng `Transform.translate`; tránh rebuild bản đồ mỗi nhịp kéo.
- Nền được mô tả đã dùng chung `IndoorMapSheetBackground`, neo mép trên, tông trắng xanh nhẹ và mây hiện dần bên dưới.
- Bàn giao báo 24 test liên quan sheet, 17 test nền/POI và analyzer đã qua; **không chạy xác nhận lại trong chat này**.
- Số liệu 46,23% jank là bộ đếm gộp nhiều thao tác ở bản debug, không đại diện riêng thao tác kéo sheet. Chưa đo lại riêng trên Redmi.
- Đầu chat kiểm tra chỉ thấy hai file 3D dirty, khác mô tả bàn giao có Flutter dirty; chưa đối chiếu đầy đủ lịch sử các sửa sheet/nền. Không mặc định chúng đang nằm trong diff local.
- Bàn giao còn nhắc test cũ tìm nhãn “Địa điểm tầng 1”; chưa xử lý trong chat này.

### Việc tiếp theo

- Tích hợp `origin/develop` tại `27002ae` vào `feat/handle-3D`. Xử lý xung đột bộ chọn điểm sự cố bằng cách giữ ghim nhỏ cố định theo màn hình, cử chỉ xoay và nhãn POI. Giữ kiểm tra ghim bám tọa độ từ develop và điều chỉnh cho lớp ghim mới. 34 widget test bản đồ và báo cáo qua sau tích hợp. Các dòng trạng thái local bên dưới ghi lại những lượt làm việc trước khi đồng bộ nhánh.

- Đã triển khai popup xác nhận Báo cáo sự cố theo ảnh người dùng chọn (bản dấu tích tròn đơn, hộp trắng ở giữa). Dùng `Dialog`, `WayFloTokens`, `WfDashColors`, `WayFloTypography`, `AppPrimaryButton`; form nằm sau lớp phủ tối. Hiện loại sự cố và tòa nhà/tầng; Xem báo cáo khi có ID, Quay lại đóng form đã gửi. Bỏ toast thành công trùng với popup. 23 widget test báo cáo đã qua. Chưa cài lên Redmi.

- Người dùng thích pop-up xác nhận ở giữa nhưng muốn thêm điểm nhấn. Mockup mới thêm vòng xanh mảnh quanh dấu tích, nền xanh nhạt ở đầu hộp và icon vị trí trong thẻ tóm tắt. Preview: `C:\Users\huybe\.codex\generated_images\01a1ecbd-9d13-7f61-aa84-42df31bc0b99\exec-2fb7c838-0835-47ee-936d-9f9f3b6e7575.png`. Chưa chuyển sang Flutter.

- Mockup thứ hai cho trạng thái Đã gửi báo cáo dùng sheet từ đáy, tiêu đề cạnh dấu tích và hai nút Xem báo cáo, Quay lại. Preview: `C:\Users\huybe\.codex\generated_images\01a1ecbd-9d13-7f61-aa84-42df31bc0b99\exec-7efaf1d4-71ac-4f9f-95c9-944fac3ced0f.png`. Chưa chốt phương án triển khai.

- Mockup xác nhận gửi báo cáo dạng pop-up giữa màn hình: nền form phủ lớp tối nhẹ, hộp trắng có dấu tích xanh, tóm tắt loại sự cố và tòa nhà/tầng, hai thao tác Xem báo cáo và Quay lại. Ảnh xem lại: `C:\Users\huybe\.codex\generated_images\01a1ecbd-9d13-7f61-aa84-42df31bc0b99\exec-82a041f2-065b-4bdb-9e2e-70665036d31a.png`. Chưa triển khai trong Flutter.

- Đã bỏ icon minh họa cạnh tên loại sự cố trong dropdown. Giữ mũi tên mở/đóng và dấu tích mục đã chọn. Ba widget test form đã qua. Chưa cài bản này lên Redmi.

- Màn chọn vị trí báo cáo có ghim nhỏ vẽ ở lớp phủ kích thước cố định, không phình khi zoom. Đã thêm xoay/thu phóng bằng hai ngón quanh tâm cử chỉ, nhãn POI giữ hướng đọc, tọa độ chạm được đổi ngược về mặt bằng trước khi xác nhận. Đã qua 20 widget test, gồm xoay hai ngón và kiểm tra tọa độ đặt ghim. APK đã build và cài lên Redmi (`Success`). Chưa xác minh cử chỉ trực tiếp trên máy.

- Theo ảnh đối chiếu 3D, bản đồ 2D nay dùng cùng kiểu nhãn viên trắng `wayflo-poi-label` với logo trái và tên phải. Nhãn giữ hướng ngang khi xoay, ưu tiên POI có ảnh và tránh chồng nhau. Tải logo thử URL POI, logo thương hiệu rồi ảnh POI; logo lớn trong giới hạn cũng được thu nhỏ. Bundle đã build, 69 test JavaScript qua gồm kiểm tra SVG có cả ảnh và tên. APK debug đã build và cài lên Redmi (`adb install -r`: `Success`). Chưa xác minh trực quan logo thực tế trên thiết bị.

- Bộ chọn điểm trong Báo cáo sự cố đã hiện tên POI kèm logo từ metadata tòa nhà. Dùng logo thương hiệu nếu POI thiếu logo trực tiếp, rồi ảnh POI hoặc icon nếu thiếu ảnh. Nhãn theo bản đồ khi kéo/zoom, tránh chồng nhau và tránh che ghim. Bộ chọn tầng đã dùng panel kính mở dưới nút, tầng đang chọn màu xanh và dùng chung `IndoorMapDisplayOption` với bản đồ ngoài. Bộ chọn điểm vẫn ở mặt bằng 2D từng tầng. 21 widget test chọn vị trí và giao diện bản đồ đã qua. Chưa cài lên Redmi hoặc đối chiếu logo từ BE đang chạy.

- Bản đồ 2D đã nối kho ảnh POI của WebView vào mặt bằng SVG. Ưu tiên logo POI/logo thương hiệu, dùng ảnh đầu tiên từ metadata làm thumbnail khi không tải được logo. Thumbnail ảnh thu nhỏ tối đa 96 px, tải theo đợt cho tầng hiện tại sau khi đồng bộ cảnh. Ở toàn cảnh, lọc các badge ảnh chồng nhau; khi zoom gần, hiện thêm tên POI. Đã build lại `scene.js`; 69 test JavaScript qua và test SVG cập nhật xác nhận ảnh ở toàn cảnh, các test Flutter liên quan dữ liệu POI và mô hình cũng qua. Hai test khác trong `web_sky_redesign_test.dart` lỗi ở chiều cao nút và hiệu ứng reduced motion. Chưa cài bản có thay đổi này lên Redmi hoặc xác minh ảnh từ BE đang chạy.

- Sửa màn “Đang tải bản đồ…” có thể chờ mãi khi mở POI/chỉ đường. Ghi nhận khóa đồng bộ trước khi gửi dữ liệu sang WebView để nhận được phản hồi vẽ đến sớm. Lớp chờ tổng tự nhường chỗ cho trạng thái bản đồ/POI sau 12 giây; tải thông tin tòa nhà từ sự kiện cũng có timeout 12 giây và nút thử lại. Đã qua 5 widget test tải/điều hướng. Log Redmi chưa xác nhận nguyên nhân của lần treo cụ thể. APK đã build và cài thành công lên Redmi. Chưa xác minh lại đúng luồng gây treo trên thiết bị.

- Đã triển khai toàn màn Báo cáo sự cố theo mockup mới bằng `VisitorFlowScaffold`, `WayFloTokens`, `WfDashColors`, `WayFloTypography` và `AppPrimaryButton`. Tên tòa nhà/tầng gợi ý dưới tiêu đề, chọn vị trí gộp một hàng, bỏ dấu sao và chữ dưới nút gửi. Phần Ảnh hiện trường theo màn đánh giá: tiêu đề không có bộ đếm, nút Thêm ảnh viền xanh, thông báo giới hạn ngay dưới nút khi đủ 3 ảnh hoặc có lỗi, thumbnail bo góc có nút xóa. Mockup mới: `C:\Users\huybe\.codex\generated_images\01a1ecbd-9d13-7f61-aa84-42df31bc0b99\exec-9527ae83-0718-4675-b17e-9f4da15f42c9.png`. Đã qua 23 widget test form, ảnh và chọn vị trí. Chưa cài lên Redmi.

- Mockup Báo cáo sự cố mới nhất bỏ thêm dòng “Nội dung chỉ giữ khi trang còn mở.” dưới nút Gửi báo cáo. Ba tiêu đề không có dấu sao, nút Thêm ảnh theo mẫu viền xanh. Preview: `C:\Users\huybe\.codex\generated_images\01a1ecbd-9d13-7f61-aa84-42df31bc0b99\exec-08b8da5d-fae2-4372-9221-20c89dc55cc3.png`. Đây là bản mockup mới nhất, chưa áp dụng bố cục toàn màn vào code.

- Mockup Báo cáo sự cố mới nhất bỏ dấu sao ở ba tiêu đề Vị trí xảy ra sự cố, Loại sự cố và Mô tả sự cố theo yêu cầu. Giữ nút Thêm ảnh nền xanh nhạt, viền xanh. Preview: `C:\Users\huybe\.codex\generated_images\01a1ecbd-9d13-7f61-aa84-42df31bc0b99\exec-93615adf-aa2c-4c41-b056-918077a81129.png`. Thay đổi này áp dụng cho ảnh mockup.

- Mockup toàn màn Báo cáo sự cố mới nhất đã cập nhật nút **Thêm ảnh** theo ảnh mẫu: nền xanh nhạt, viền xanh, icon máy ảnh kèm dấu cộng và chữ căn giữa. Ảnh xem lại: `C:\Users\huybe\.codex\generated_images\01a1ecbd-9d13-7f61-aa84-42df31bc0b99\exec-ddd15a75-72d4-4b47-9641-548752184ed2.png`. Dùng ảnh này thay bản preview form cũ. Trong app hiện mới triển khai riêng nút Thêm ảnh.

- Đã sửa riêng nút **Thêm ảnh** trên form Báo cáo sự cố theo ảnh mẫu. Nút rộng hết form, nền xanh nhạt, viền xanh, bo 12, icon máy ảnh có dấu cộng và nhãn căn giữa. Vùng chạm tối thiểu 44. Nút mở lựa chọn Chụp ảnh hoặc Thư viện và hiện “Đã đủ 3 ảnh” khi đạt giới hạn. Chỉnh `incident_report_page.dart` và cập nhật nhãn trong hai bộ test form. Cả 12 widget test trong `incident_form_design_test.dart` và `poi_incident_report_test.dart` đã qua. Chưa cài lên Redmi.

- **Mockup lại form Báo cáo sự cố theo yêu cầu MobileMockup + flutter-apple-ui**: đã đọc form hiện có và dựng ảnh, chưa sửa code form. Hướng mới: bỏ card giải thích vị trí dài và nút chọn riêng, gom thành một ô chọn vị trí có chevron; tên tòa nhà dưới tiêu đề; ghi chú tùy chọn ngay dưới; giữ dropdown loại sự cố, textarea có đếm 0/1000; gom thêm ảnh thành một hàng gọn; giữ thông báo quyền riêng tư và nút Gửi cố định. Giữ theme mây xanh nhạt WayFlo, chữ navy, input trắng, accent #0066F5. Preview: `C:\Users\huybe\.codex\generated_images\01a1ecbd-9d13-7f61-aa84-42df31bc0b99\exec-1edcd833-d150-4c1f-9203-2f6ba1622db1.png`. Chưa được duyệt triển khai. Vẫn form một màn và dropdown đã chốt từ trước; khi triển khai phải giữ chọn điểm cụ thể, giới hạn ảnh, xác nhận bỏ bản nháp và giữ dữ liệu khi gửi lỗi.

- **Đã được yêu cầu triển khai nút mockup**: chọn bản bong bóng thoại có chấm than (bản đầu đã hiện lúc người dùng yêu cầu chuyển code), dùng `Icons.feedback_outlined`. Đã đặt nút tròn trắng 52 × 52 bên phải, trên nút về tâm 8 px; dùng chung helper `_buildMapActionButton`, tooltip “Báo cáo sự cố”. Xóa nút cờ cạnh Back và API `onReport` không còn dùng ở `IndoorMapHeader`. Các mô tả “chưa sửa UI” bên dưới là lịch sử đề xuất trước triển khai.
- Nút mới dùng nguyên `_reportIncident`, giữ ngữ cảnh tòa nhà/tầng và form chọn vị trí hiện có. Có mặt trong nhóm control của canvas, bao gồm lúc chỉ đường; các overlay sheet vẫn giữ cơ chế che control hiện có. Chưa triển khai thêm lối vào trong sheet phủ kín.
- File triển khai: `lib/features/building/presentation/pages/building_3d_page.dart`, `lib/features/building/presentation/widgets/indoor_map_ui.dart`; thêm kiểm tra nút nằm trên/cùng trục với recenter và không còn icon cờ trong test mở báo cáo tại `test/incident_location_picker_test.dart`.
- Lượt kiểm tra mới nhất: **16 widget test qua** (`incident_location_picker_test`, `route_setup_design_test`, `route_overview_sheet_test`), xác nhận cả nhãn mới của tùy chọn lộ trình. Analyzer ba file sửa không báo lỗi; format hoàn tất. APK debug có nút bong bóng chấm than đã build thành công và cài lên Redmi (`adb install -r`: `Success`). Chưa trực tiếp xác minh hình ảnh nút trên thiết bị; cần mở lại app. Chưa commit/push.
- Hai biến thể icon đã tạo: bong bóng thoại `exec-3ffbdb1f-3dcc-4f86-ba54-247bcd1fce58.png`, tam giác `exec-45d9bdc7-b59a-482d-8409-fe9e3ae84eb0.png`, cùng thư mục preview dưới đây. Triển khai hiện dùng bong bóng thoại.

- Cập nhật mockup Báo sự cố: người dùng yêu cầu gọn hơn bản capsule có chữ. Đã tạo biến thể nút tròn chỉ có cờ xanh, xếp trên nút về tâm cùng trục phải; bỏ nhãn thường trực, khi triển khai vẫn cần tooltip/semantic “Báo cáo sự cố” và vùng chạm tối thiểu 44. Preview mới: `C:\Users\huybe\.codex\generated_images\01a1ecbd-9d13-7f61-aa84-42df31bc0b99\exec-b22015fb-ac73-437e-9acc-6f4d6d5bbde0.png`. Chưa được duyệt triển khai; chưa sửa UI app. Biến thể này là đề xuất mới nhất thay bản capsule ở dưới.

- Nghiên cứu vị trí Báo cáo sự cố (18/11/2026): người dùng cung cấp ảnh nút cờ nằm cạnh Back ở góc trên trái. Đã đọc `IndoorMapHeader`, `_reportIncident` và form `IncidentReportPage`: đây là báo cáo vấn đề trong tòa nhà (vệ sinh, thiết bị, an toàn, bản đồ, lối đi…), mở form có ngữ cảnh tòa nhà/tầng; chưa tự có vị trí cụ thể nếu chưa chọn điểm.
- **Đề xuất, chưa được người dùng chốt và chưa sửa UI**: đưa Báo cáo sự cố sang cạnh phải bản đồ, ngay trên nút đưa bản đồ về tâm; dùng nút trắng nhẹ với cờ xanh và nhãn “Báo sự cố”, giữ vùng chạm tối thiểu 44 và khoảng cách 8–12. Nhóm nút nổi đi theo mép trên sheet khi sheet đổi nấc; ẩn khi sheet phủ kín. Giữ lối vào trong sheet mở rộng khi không còn chỗ hiển thị nút nổi. Khi dẫn đường, vẫn cần lối báo cáo, không làm mất trạng thái tuyến khi mở/đóng form. Không tự coi tâm bản đồ là vị trí sự cố.
- Đã tạo mockup ảnh theo yêu cầu: bỏ cờ cạnh Back, đặt capsule “Báo sự cố” phía trên nút về tâm ở góc dưới phải. Ảnh preview: `C:\Users\huybe\.codex\generated_images\01a1ecbd-9d13-7f61-aa84-42df31bc0b99\exec-6cc96d24-ea52-443d-b79a-98f355074da6.png`. Đây là ảnh ý tưởng, chưa phải UI đã triển khai và chưa được người dùng duyệt.
- Tham khảo chính thức: Apple Maps có nút báo sự cố ở cạnh bản đồ trong lúc dẫn đường (`https://support.apple.com/en-in/105024`). Vị trí đề xuất cho WayFlo là suy luận từ bố cục hiện có, chưa kiểm thử người dùng. Bước tiếp theo nếu được yêu cầu là dựng hoặc triển khai vị trí này, xác minh mọi nấc sheet và chế độ dẫn đường.

- Xác minh trực quan trên Redmi sau lần cài cuối: tầng đang dẫn đường giữ khối 3D; tổng quan nhiều tầng đủ rõ ở nhiều góc xoay; tuyến và mốc còn dễ đọc.
- Còn chạy lại `profile_design_test` đã cập nhật nhãn; không gộp kết quả 69 test JavaScript hoặc 16 widget test thành xác nhận trực quan trên thiết bị.
- Kiểm tra thực tế nền sheet/POI và đo độ mượt riêng thao tác kéo sheet.
- Cập nhật mục trạng thái này sau mỗi thay đổi hoặc kết quả mới.

### Lệnh môi trường đã dùng

- Đặt `APPDATA=C:\Users\huybe\Desktop\BE_AI\.dart_appdata` khi chạy Dart/Flutter.
- Sau sửa nguồn 3D, chạy `npm run build` trong `tools/owner-map3d` trước khi build APK.
- Build: `flutter build apk --debug --no-pub --dart-define-from-file=env/web-local.json`.
- `flutter.bat` từng không trả đầu ra trong sandbox; đã build thành công bằng `C:/SDK_Flutter_ ADR/flutter/bin/cache/dart-sdk/bin/dart.exe` chạy `C:/SDK_Flutter_ ADR/flutter/bin/cache/flutter_tools.snapshot` với các đối số build trên. Cache SDK cần quyền ghi ngoài workspace.
- ADB tại `C:/Users/huybe/AppData/Local/Android/Sdk/platform-tools/adb.exe`; kết nối thành công khi chạy với quyền cần thiết. Cài giữ dữ liệu: `adb -s 16729b3d install -r build/app/outputs/flutter-apk/app-debug.apk`.

## Chọn điểm xảy ra sự cố — 18/11/2026

- Cập nhật 19/11: tắt xoay bằng hai ngón trong bản đồ chọn điểm sự cố. Giữ kéo bản đồ và pinch zoom, cập nhật câu hướng dẫn. Test gesture xác nhận ma trận không xoay và tọa độ chọn vẫn đúng. 13 test `incident_location_picker_test.dart` qua, đã format và kiểm tra diff, chưa kiểm tra trên điện thoại.

- Cập nhật 19/11 theo yêu cầu mới: khi xem tổng quan chỉ hiện logo POI trong ô 28 pt. Từ mức zoom 2.2× hiện thêm tên. Logo vẫn ở đúng điểm neo, không bị loại vì va chạm nhãn khác. Nhãn sát mép vẫn hiện phần còn trong màn hình.
- Test Innisfree/Tous les Jours kiểm tra logo tồn tại và tên bật/tắt đúng khi zoom vào/ra. Đã chạy 13 test `incident_location_picker_test.dart`, tất cả qua, đã format và kiểm tra diff. Chưa kiểm tra trực tiếp trên điện thoại.

- Đã chuyển mockup được chốt sang Flutter tại `lib/features/incidents/presentation/incident_location_picker_page.dart`. Bản đồ 2D phủ toàn màn hình, nút quay lại và bộ chọn `2D · Tầng 1` nổi phía trên, bảng xác nhận gọn ở đáy.
- Mặt bằng lấy hình học tầng thực tế, tô màu theo loại khu vực và dùng dữ liệu màu gian hàng từ cùng nguồn với bản đồ chính khi tải được. Nền lưới, nét tường và cửa màu cam theo ảnh tham chiếu. Ẩn nhãn gian hàng.
- Chụm hoặc tách hai ngón để thu phóng 1×–3×. Chạm để đặt ghim theo tọa độ X/Y, đổi tầng sẽ xóa ghim cũ. Tọa độ vẫn do bộ vẽ Flutter xử lý.
- Đã format Dart. 24 test qua trong `incident_location_picker_test.dart`, `incident_location_test.dart` và `poi_incident_report_test.dart`, gồm bố cục toàn màn hình, đổi tầng và tọa độ sau thu phóng. Chưa build, cài hoặc xác minh trực quan trên điện thoại.

## Biểu mẫu báo cáo sự cố — 18/11/2026

- Cập nhật 19/11: nút “Thêm ảnh” hiện nền xanh nhạt và viền xanh theo ảnh mẫu, bỏ lớp nền trắng do theme vẽ đè. Bỏ icon ghim bên trái ô chọn vị trí và câu “Chạm để xác định vị trí”.
- Đã format, kiểm tra diff và chạy 12 test trong `incident_form_design_test.dart` và `poi_incident_report_test.dart`, tất cả qua. Chưa kiểm tra thay đổi trên điện thoại.

- Đã bỏ icon thông tin ở ô “Chọn loại sự cố” khi chưa chọn và dòng nhắc quyền riêng tư dưới mục “Ảnh hiện trường” trong `incident_report_page.dart`.
- Đã chạy Dart format và `git diff --check` cho thay đổi này. Chưa kiểm tra trên thiết bị.

## Chi tiết báo cáo — 18/11/2026

- Đã dựng mockup MobileMockup cho trạng thái “Chờ tiếp nhận”. Đưa loại sự cố và trạng thái lên trên, gom tên tòa nhà và tầng thành một mục, giữ mô tả và thời gian gửi trong cùng nhóm. Nút “Hủy báo cáo” có viền đỏ ở đáy màn hình.
- Phương án 2 đưa trạng thái “Chờ tiếp nhận” lên một dải vàng nhạt riêng. Bên dưới là danh sách hai cột gồm loại sự cố, địa điểm, tầng và thời gian gửi, tiếp theo là mục mô tả. Nút “Hủy báo cáo” dùng nền hồng nhạt ở đáy.
- Đã triển khai phương án 1 theo ảnh người dùng chọn trong `visitor_incident_pages.dart`: tiêu đề căn giữa, nút làm mới dạng tròn, loại sự cố và trạng thái đặt trên card, tòa nhà và tầng chung một mục, nút “Hủy báo cáo” viền đỏ trên nền trắng ở đáy. Dùng tùy chọn căn giữa của `MapFlowAppBar` và chấm trạng thái của `VisitorStatusBadge`.
- Đã format Dart, kiểm tra diff và chạy 17 test trong `visitor_incident_pages_test.dart`, tất cả đều qua. Chưa build, cài hoặc kiểm tra trực quan trên điện thoại.

## Bóng thẻ thông tin tòa nhà — 19/11/2026

- Thêm bóng nhẹ từ `WayFloTokens.shadowControl` cho các thẻ trạng thái mở cửa, giờ hoạt động, khoảng cách và các nút Chỉ đường, Xem 3D, Chia sẻ trong `map_building_preview.dart` để nổi trên nền artwork.
- Đã format Dart, kiểm tra diff và chạy 7 test trong `building_details_page_test.dart`, tất cả qua. Chưa kiểm tra trực quan trên điện thoại.

## Thanh tab và nút quay lại kính — 19/11/2026

- Tăng bóng đổ riêng cho nút quay lại, bộ chọn 2D/3D/tầng, báo sự cố và vừa màn hình trên bản đồ trong nhà bằng `shadowRaisedControl` (hai lớp bóng sát và lan). `LiquidGlassSurface` nhận tùy chọn `boxShadow`; `AppBackButton` nhận `raised`. Đã format, kiểm tra diff và chạy 14 test nút quay lại/chọn điểm, tất cả qua. Chưa kiểm tra trực quan trên thiết bị.

- Nút “Cập nhật vị trí của tôi” trên bản đồ Home đã dùng kính qua tùy chọn `glass` của `WayFloMapControl`, blur 22, giữ icon xanh và trạng thái theo dõi. Đã format, kiểm tra diff và chạy 9 test `wayflo_components_test.dart`, tất cả qua. Chưa kiểm tra trực quan trên thiết bị.

- Hai nút nổi Báo cáo sự cố và Vừa màn hình trong `building_3d_page.dart` đã dùng `LiquidGlassSurface`, blur 22, góc tròn 26 pt và nền Material trong suốt. Đã format, kiểm tra diff và chạy 12 test `incident_location_picker_test.dart`, tất cả qua. Chưa kiểm tra trực quan trên điện thoại.

- Thanh tab Visitor trong `app_bottom_navigation.dart` dùng chung `LiquidGlassSurface` với thanh tìm kiếm, blur 22 và viền phản sáng. Nền chọn trượt nhẹ 180 ms theo tab, tôn trọng Reduce Motion.
- `AppBackButton` dùng cùng bề mặt kính, áp dụng cho các màn sử dụng nút quay lại chung. Cỡ nút 48 pt.
- Đã format và kiểm tra diff. Test thanh tab và thanh tìm kiếm qua 12 ca, test nút quay lại qua 2 ca sau cập nhật kiểm tra bề mặt kính. Đã xem ảnh render nút quay lại từ widget test, chưa kiểm tra trên điện thoại.

## Cài bản sửa 3D lên Redmi — 19/11/2026

- Đã bỏ nhãn số tầng 1/2/3 khỏi cảnh 3D trong `WebBuildingView3D.tsx`. Quy tắc hiển thị tầng mới nhất được ghi tại mục Hiển thị 3D phía trên.
- Lượt trước chỉ build JavaScript, chưa cập nhật APK nên reload bản đang cài chưa có bundle mới. Lượt này đã build bundle, 70 test JavaScript qua, build APK debug thành công, kiểm tra hash `scene.js` trong APK trùng bundle mới và cài lên Redmi `16729b3d` trả `Success`.
- Đã mở lại app để nạp asset mới. Chưa trực tiếp xác minh hình ảnh lộ trình sau cài.

## Git và trạng thái kiểm tra — 19/11/2026

- Theo yêu cầu người dùng, tạo nhánh `feat/route-inmap` từ checkout `develop`, pull `origin develop` trả `Already up to date`, chuẩn bị commit/push toàn bộ thay đổi local.
- APK cuối có sửa Polygon vùng chặn đã build và cài Redmi thành công. Log xác nhận WebView 3D khởi tạo và tải fixture/logo. Sau cài đã xem trực tiếp màn tổng quan Nike → KFC nhưng camera vẫn đang quá gần một góc; chưa kết luận sửa camera hoàn tất. Việc kiểm tra/sửa tiếp tạm dừng theo yêu cầu chuyển sang thao tác Git.
- ADB chụp màn hình hoạt động, thao tác chạm bị thiết bị chặn bởi quyền `INJECT_EVENTS`. Cần thao tác trên máy để tái hiện từng mốc.

## Bước 0

Lấy Building Detail, POI Detail và Search làm chuẩn tham chiếu. Giao diện theo phong cách iPhone, bố cục phẳng, khoảng cách gọn, đường phân cách mảnh và chữ xanh đậm. Dùng xanh WayFlo làm màu nhấn chính. Dành màu trạng thái cho thông báo thành công, cảnh báo và lỗi.

### Bảng màu

| Token thiết kế | Mã màu | Công dụng |
| --- | --- | --- |
| `primary` | `#0066F5` | CTA chính, liên kết và trạng thái được chọn |
| `background` / `surface` | `#FFFFFF` | Nền dự phòng và bề mặt card, sheet, hộp thoại |
| `surfaceSubtle` | `#F2F4F7` | Ô nhập và bề mặt phụ |
| `textPrimary` | `#101C33` | Tiêu đề và nội dung chính |
| `textSecondary` | `#526078` | Chú thích và thông tin phụ |
| `border` | `#E1E6EF` | Đường viền và đường phân cách |
| `success` | `#187548` | Thành công |
| `warning` | `#8A5600` | Cảnh báo |
| `error` | `#B42332` | Lỗi và hành động phá hủy |

### Chữ

Dùng font hệ thống iOS và hỗ trợ Dynamic Type. Các thông số dưới đây là cỡ chữ và chiều cao dòng cơ sở, tính bằng pt.

| Kiểu | Cỡ chữ / dòng | Độ đậm |
| --- | --- | --- |
| Display | 34 / 41 | Bold |
| Title | 28 / 34 | Bold |
| Headline | 17 / 22 | Semibold |
| Body | 16 / 22 | Regular |
| Caption | 13 / 18 | Medium |

Dùng `WayFloTypography.title1` cho tiêu đề chính của trang. Dùng `WayFloTypography.headline` cho tiêu đề nhóm. Thanh dẫn đường, tiêu đề thu gọn và sheet có kiểu chữ riêng theo không gian hiển thị.

### Hình học và component

- Dùng hệ khoảng cách 4/8 pt.
- Bo 12 pt cho button, input, dropdown và segmented control. Bo 16 pt cho card và ảnh. Bo 24 pt ở hai góc trên của sheet.
- Nút icon dạng tròn, vùng chạm tối thiểu 44 × 44 pt.
- Ưu tiên component chung cho header, nút, tìm kiếm, dropdown, segmented control, sheet, card và trạng thái tải, trống, lỗi. Kiểm tra component hiện có trước khi thêm biến thể.
- Dùng Liquid Glass nhẹ cho nút nổi và ô tìm kiếm nổi. Giữ đủ tương phản cho chữ và icon.
- Ảnh trong cùng dãy ngang dùng cùng kích thước. Ảnh thiếu hoặc tải lỗi dùng placeholder cùng khung. Chữ trên ảnh phải dễ đọc.

### Màn Bản đồ Visitor

- Bản đồ phủ toàn màn hình. Giữ vùng giữa thoáng để xem và thao tác trên bản đồ.
- Ô tìm kiếm nổi dưới thanh trạng thái, dùng chữ Body 16/22, kính lúp bên trái và micro bên phải. Ba lối tắt **Gần tôi · Sự kiện · Ưu đãi** nằm ngay dưới, dùng nhãn Caption và icon nét xanh.
- Ô tìm kiếm và ba lối tắt dùng dáng **viên thuốc**, với Liquid Glass nhẹ. Đây là biến thể riêng của thanh công cụ Bản đồ. Các control thông thường dùng bo 12 pt. Lối tắt đang chọn có nền xanh nhạt và chữ xanh WayFlo.
- Nút định vị dạng tròn ở góc dưới phải, phía trên thanh tab. Thông tin bản đồ ở góc dưới trái.
- Thanh tab nổi dùng nền kính trắng nhẹ và giữ thứ tự **Bản đồ · Trợ lý · Dành cho bạn · Đã lưu · Tôi**. Tab đang chọn có nền xanh nhạt, icon và chữ xanh WayFlo.
- Code chính nằm ở `lib/features/home/presentation/widgets/home_map_toolbar.dart`, `lib/features/home/presentation/pages/home_page.dart` và `lib/core/widgets/app_bottom_navigation.dart`.

### Loading chi tiết POI

- Khi mở POI (trang hoặc sheet trên bản đồ), dùng `WayFloSkeleton` cho toàn bộ nội dung và vùng hành động. Chỉ hiện nội dung cùng nút Chỉ đường sau khi chi tiết, đánh giá/tổng hợp điểm, ảnh POI, ưu đãi và sự kiện đã hoàn tất tải. Không hiện lần lượt từng phần. Nếu tải lỗi, kết thúc skeleton và giữ trạng thái lỗi/thử lại hoặc placeholder tương ứng; không chờ vô hạn chỉ vì một request đã thất bại.

### Nền chung

Nền trang dùng artwork Splash do `ApprovedEntryBackground` cung cấp. `MaterialApp.builder` giữ nền dự phòng phía sau Navigator. Mỗi `MaterialPageRoute` có canvas riêng qua `WayFloPageTransitionsBuilder`, nằm bên trong animation để nội dung màn trước không xuyên qua màn mới. Dùng `MaterialPageRoute` cho trang toàn màn hình; route tùy chỉnh phải tự cung cấp canvas kín cùng chuyển động. Không đặt nền trang lên dialog hoặc modal sheet. Khi sửa một màn toàn trang, kiểm tra cả `Scaffold` và các lớp `Material`, `Container` hoặc `ColoredBox` phủ toàn vùng nội dung để artwork hiện xuyên suốt trong chính trang đó.

Card, sheet trên bản đồ, hộp thoại, canvas bản đồ và trình xem ảnh dùng bề mặt phù hợp với nội dung. Với widget chi tiết dùng chung cho cả trang và sheet, chọn bề mặt theo ngữ cảnh hiển thị.

### Điểm chỉnh trong Flutter

- Khi chuyển mockup của luồng Visitor sang Flutter, dùng `VisitorFlowScaffold` cho khung trang, `WayFloTokens` / `WfDashColors` cho màu và hình học, `WayFloTypography` cho chữ và `AppPrimaryButton` cho hành động chính.

- Màu, chữ, khoảng cách và bo góc dùng `WayFloTokens` và `WayFloTypography` trong `lib/app/theme/wayflo_dash_tokens.dart`.
- Theme mặc định và các trạng thái tương tác dùng `DashVisitorTheme.themeData` trong `lib/core/widgets/dash_visitor_ui.dart`.
- Component dùng chung nằm trong `lib/core/widgets/wayflo_components.dart`.
- Blur, viền và bóng Liquid Glass nằm trong `lib/core/widgets/liquid_glass_surface.dart`.
- Gradient và ảnh mây của nền Splash nằm trong `lib/core/widgets/approved_entry_background.dart`.

Khi rà một màn, kiểm tra cỡ chữ lớn, màn hình hẹp, nội dung dài, ảnh lỗi và trạng thái tải, trống, lỗi. Với thay đổi giao diện, giữ nội dung, API và luồng điều hướng hiện có.
