# Ghép API mục 2 — Visitor & Building Staff

## Visitor

Chi tiết tòa nhà → **Cửa hàng & tiện ích** → danh sách POI phân trang.

- `GET /api/v1/buildings/{buildingId}/pois/visitor/all?page=…&size=20`
- Chi tiết POI giữ context của tòa nhà đã chọn; có thể mở 3D nếu POI đã gắn vào space.
- Tên tầng lấy từ map đã xuất bản. Tầng chưa xuất bản không bị thay bằng UUID trên UI.
- Không có quyền ghi trong datasource Visitor.

## Staff

Tổng quan → Vận hành tòa nhà → **Quản lý POI** → Chi tiết → **Định vị POI trên bản đồ 3D**. Staff chỉ xem thông tin, không có màn hình sửa hoặc thao tác đổi trạng thái POI.

- Danh sách: `GET /api/v1/buildings/{buildingId}/pois/search` với keyword, floorId, categoryId, displayStatus, page và size.
- Chi tiết: `GET /api/v1/buildings/{buildingId}/pois/{poiId}`.
- Bộ lọc gọn: thanh tìm tên và các nút Tầng / Danh mục / Trạng thái. Nút đang chọn tô xanh; Xóa bộ lọc đặt lại toàn bộ.
- Chi tiết không gọi API cập nhật thông tin hoặc trạng thái. Bộ lọc trạng thái trong danh sách chỉ phục vụ tra cứu.
- POI chưa gắn vị trí có nút định vị 3D bị vô hiệu hóa.
- Không thêm chức năng chuyển tầng, đổi placement, tạo/xóa POI hoặc chỉnh routing.

## Chi tiết ca

- Tải `GET /api/v1/shifts/{shiftId}` khi mở và sau các thao tác.
- Kiểm tra shiftId, buildingId và staffId trước khi cho cập nhật. Tải lỗi thì khóa các thao tác trên dữ liệu cũ và hiện thử lại.

## Giới hạn theo yêu cầu

- Không sửa `GET /api/v1/pois/search` đang dùng trong tìm kiếm toàn hệ thống.
- Không sửa DTO hoặc quyền BE ở mục 1. Không thay đổi dữ liệu DB để kiểm thử API ghi.
- Các tên tầng/danh mục là metadata riêng, không làm giả trường chưa có trong PoiDto.
- API thực tế vẫn có thể từ chối khi tổ chức không ACTIVE, phiên hết hạn hoặc tài khoản chưa được phân công đúng tòa nhà. Không fallback thành mock thành công.
