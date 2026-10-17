# Quy tắc phân nền theo trang

Cập nhật: 17/10/2026. Dùng các PNG gốc đã được người dùng cung cấp; không tạo ảnh mới hoặc sửa nội dung ảnh trong đợt này.

- Các màn trong cùng một nhóm cần có nền khác biệt, nhưng giữ chung tông kính xanh trắng. Không dùng một ảnh mặc định cho mọi màn.
- Mỗi trang profile phải truyền background rõ ràng; không còn mặc định chung trong DashProfilePage.
- Ảnh phủ toàn màn, không bị lớp body trắng che; lề 16 px áp dụng cho nội dung, không phải ảnh nền.
- Giữ nguyên bo 8 px, typography, component và nghiệp vụ. Nền ngang dùng BoxFit.cover, căn điểm ảnh phù hợp và không kéo méo; opacity được chọn theo độ dễ đọc của chữ.

| Trang | Ảnh nền |
| --- | --- |
| Tab Tôi | atrium-corner-portrait.png — sảnh kính |
| Sửa hồ sơ | ice-glass-landscape.png — kính băng, căn phải |
| Sở thích | bag-ice-portrait.png — túi mua sắm kính |
| AI hiểu gì về bạn | glass-loop-portrait.png — vòng kính |
| OTP đăng ký | atrium-light-landscape.png — sảnh mua sắm ngập sáng |
| Quên mật khẩu | soft-waves-portrait.png — sóng kính |
| OTP khôi phục | glass-loop-landscape.png — vòng kính ngang |
| Mật khẩu mới | ice-minimal-portrait.png — kính xanh tối giản |

Login, Register, Splash và ba ảnh Onboarding đã duyệt được giữ nguyên. Một số trang thuộc nhóm khác có thể dùng lại ảnh phù hợp; mục tiêu là sự phong phú có chủ đích, không bốc ngẫu nhiên ảnh mỗi lần mở trang.

Không kiểm tra API live, không sửa BE trong thay đổi này.
