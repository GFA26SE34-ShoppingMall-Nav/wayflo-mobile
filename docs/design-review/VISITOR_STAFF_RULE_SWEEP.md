# Rà soát Visitor → Staff theo rule

## Phạm vi

Đối chiếu lại màn Visitor, Staff, các màn tài khoản/thiết lập/xác thực dùng chung và các thành phần được mở từ chúng. Không chỉ kiểm tra mã trang: rà cả theme gốc, menu, dialog, bảng trượt, điều khiển trên bản đồ, trạng thái dự phòng và helper tương thích cũ.

Giữ nguyên file rule trong Downloads, ảnh nền theo từng trang, bản đồ thật, phân quyền và nghiệp vụ. Không sửa source API, model, controller hoặc gọi API thật trong lượt này.

## Các điểm còn lệch đã sửa

| Khu vực | Điểm phát hiện | Sửa theo rule |
| --- | --- | --- |
| Theme gốc — ảnh hưởng cả Visitor/Staff | AppTheme/AppColors/AppUi còn palette, bo 14/20/28 và kiểu nút cũ; popup mở ngoài scope trang có thể nhận chúng | Theme gốc và theme trang dùng chung một hàm dựng dashboard; alias màu/kích thước trỏ về token mới |
| Popup, dialog, bảng trượt, bộ chọn ngày | Kế thừa theme không đồng nhất | Bo 8, font Geist/token typography, menu hàng 48, vùng chạm chuẩn, lề dialog 16; giữ hành vi đóng/xác nhận |
| Helper Sky/controls dùng chung | Còn nhánh tạo pill/nút có padding và text khác nhau | Helper cũ chuyển thành adapter của dashboard; không tái sinh kiểu pill ở nơi chưa có scope |
| Bản đồ trong nhà Visitor/Staff | Nút 2D/3D đặt chiều cao 36; nút đóng route dùng compact density | Nút 2D/3D tối thiểu 44, nút đóng có ràng buộc 44×44; test đo kích thước render và giữ nguyên route khi chuyển tab |
| Dialog QR trên bản đồ 3D | Icon tile hình tròn, lề ngang 24 | Tile bo 8, lề ngang 16, không thay trạng thái tính năng chưa khả dụng |
| Thông báo dự phòng 3D | Chữ 11, padding/nền chưa theo token | Caption 12/18, nền kính, padding 16, bo 8; không đổi cơ chế fallback bản đồ |
| Credit bản đồ — helper hiện có | Chữ 10, vùng chạm cao 28, bo 6 | Typography token, vùng chạm tối thiểu 44, bo 8; không bật lại credit vào màn đã ẩn trước đó |
| CTA trong thẻ/bảng chi tiết tòa nhà | Một số label nút dùng caption 12 thay vì button 14/22 | Dùng role button; bảng chi tiết trên mobile tách CTA chính ra một hàng, nút phụ không bị ép thành cột quá hẹp |
| Màu Material mặc định | Có thể còn secondary/container/outline theo palette seed mặc định | Gán các role màu nền/viền/secondary/error về token dashboard |

Những nhóm đã chuẩn hóa ở lượt trước được kiểm tra hồi quy: bản đồ ngoài trời; tìm tòa nhà/POI; chi tiết tòa nhà/POI; thiết lập tuyến/chọn điểm xuất phát; báo sự cố; Trợ lý/Ưu đãi/Đã lưu/Sự kiện/Cài đặt; Hồ sơ/Sở thích/Tóm tắt cá nhân; Tổng quan/Ca trực/Bàn giao/Vận hành/POI/Kích hoạt/Đổi mật khẩu Staff; xác thực và thiết lập Visitor ban đầu.

## Kiểm chứng

- Guard nguồn mở rộng từ 56 lên 59 file feature UI, thêm fallback 3D, helper credit và layout xác thực.
- Thêm test theme gốc/scoped có cùng token; dialog mở ngoài scope; popup menu; helper tương thích không tạo pill; nhóm nút chi tiết tòa nhà tại 320 và 390 px.
- Giữ test quyền Staff, trạng thái ca/bàn giao, callback, retry, selection và cache map/route. Không thay các kiểm tra này bằng kiểm tra chỉ có ảnh.
- Đã render lại và xem ảnh đại diện Visitor/Staff bằng font Geist cùng asset nền đã đăng ký. Bố cục màn nhỏ, landscape, chữ lớn và bàn phím tiếp tục được kiểm thử.
- Dart analyze: không có vấn đề. APK debug build thành công.
- Lượt xác nhận cuối: 566 test đạt, 2 test bỏ qua; APK đã cài đè thành công lên điện thoại test, không xóa dữ liệu.

## Lưu ý có sẵn trong rule, không tự ý đổi

Chữ phụ #64748B trên nền #F5F8FC có tương phản khoảng 4,47:1, thấp hơn nhẹ ngưỡng 4,5:1. Trên card trắng, cặp màu này vượt 4,5:1. Các hằng màu được giữ đúng rule của bạn; test ghi nhận phép đo, không tuyên bố cặp chữ phụ/nền đạt AA. Nếu muốn tăng tương phản, cần duyệt thay đổi token riêng, không sửa rải rác từng trang.

Avatar/chấm trạng thái/thanh tiến độ giữ ngoại lệ hình tròn; wordmark WayFlo là nhận diện thương hiệu. Hình học và màu phân loại dữ liệu bản đồ không bị biến thành hình thức card/nút của UI.

Kiểm tra tự động và ảnh render là bằng chứng cho phạm vi/điều kiện đã kiểm tra, không phải tuyên bố mọi thiết bị và mọi dữ liệu động đều đã được nhìn bằng mắt. Bước tiếp theo vẫn là bạn review UI, chưa chuyển sang test API.
