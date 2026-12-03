// Content mirrored from wayflo-frontend/src/app/(marketing)/terms/page.tsx.
// The web privacy link points to the privacy section of the same document.
class LegalSection {
  const LegalSection(this.id, this.title, this.paragraphs);
  final String id, title;
  final List<String> paragraphs;
}

const legalSections = <LegalSection>[
  LegalSection("pham-vi", "Phạm vi dịch vụ", [
    "Chào mừng bạn đến với WayFlo — nền tảng bản đồ và chỉ đường trong nhà dành cho trung tâm thương mại. Điều khoản này áp dụng khi bạn truy cập website, tạo tài khoản hoặc sử dụng các dịch vụ của WayFlo.",
    "WayFlo hỗ trợ quản lý bản đồ, tòa nhà, gian hàng, kiosk và các công cụ phân tích, tùy theo vai trò tài khoản và gói dịch vụ. Khi đăng ký hoặc mua gói, bạn cần đọc và đồng ý với các điều khoản áp dụng trước khi tiếp tục.",
  ]),
  LegalSection("tai-khoan", "Tài khoản và quyền truy cập", [
    "Bạn có trách nhiệm cung cấp thông tin đăng ký chính xác, cập nhật thông tin khi có thay đổi và bảo mật mật khẩu, mã xác thực cùng các phương thức truy cập tài khoản. Không chia sẻ thông tin đăng nhập hoặc sử dụng tài khoản của người khác khi chưa được phép.",
    "Người đại diện tổ chức cần có quyền thực hiện việc đăng ký, mua gói và quản lý dữ liệu thay mặt tổ chức. Quyền truy cập của chủ tổ chức, quản lý tòa nhà và chủ thương hiệu được giới hạn theo vai trò được cấp.",
    "Khi nghi ngờ tài khoản bị truy cập trái phép, hãy đổi mật khẩu và liên hệ WayFlo để được hỗ trợ.",
  ]),
  LegalSection("su-dung", "Sử dụng dịch vụ có trách nhiệm", [
    "Chỉ sử dụng WayFlo cho mục đích hợp pháp và trong phạm vi được cấp quyền. Không can thiệp vào hoạt động hệ thống, vượt qua cơ chế bảo mật, thu thập dữ liệu trái phép hoặc phát tán mã độc.",
    "Bạn chịu trách nhiệm về bản đồ, thông tin gian hàng, hình ảnh, sự kiện, chương trình khuyến mãi và tài liệu do mình cung cấp. Nội dung cần chính xác, phù hợp và không xâm phạm quyền của cá nhân hoặc tổ chức khác.",
    "Không mạo danh tổ chức, đăng thông tin gây hiểu nhầm hoặc sử dụng công cụ của WayFlo để gửi nội dung quấy rối, lừa đảo hay vi phạm quyền riêng tư.",
  ]),
  LegalSection("thanh-toan", "Gói dịch vụ và thanh toán", [
    "Tính năng, hạn mức, thời hạn và mức phí được hiển thị tại thời điểm lựa chọn gói và xác nhận đơn hàng. Hãy kiểm tra thông tin tổ chức, chu kỳ sử dụng, số lượng kiosk và tổng tiền trước khi thanh toán.",
    "Thực hiện thanh toán theo đúng hướng dẫn và nội dung chuyển khoản của đơn hàng. Việc kích hoạt hoặc cập nhật gói phụ thuộc vào kết quả xác nhận thanh toán của hệ thống.",
    "Thông tin gia hạn, nâng cấp và mua thêm kiosk được hiển thị trong quá trình thực hiện giao dịch. Nếu phát sinh thanh toán sai, trùng hoặc yêu cầu hoàn tiền, hãy liên hệ WayFlo kèm mã đơn và chứng từ để được kiểm tra theo thỏa thuận áp dụng cho đơn hàng.",
  ]),
  LegalSection("quyen-rieng-tu", "Dữ liệu và quyền riêng tư", [
    "Trong quá trình sử dụng, bạn có thể cung cấp thông tin tài khoản, thông tin tổ chức, hồ sơ thương hiệu và nội dung vận hành tòa nhà. Dữ liệu này phục vụ việc cung cấp dịch vụ, xác thực, phân quyền, xử lý giao dịch và hỗ trợ người dùng.",
    "Chỉ tải lên dữ liệu mà bạn có quyền cung cấp và hạn chế đưa thông tin cá nhân không cần thiết vào bản đồ, hình ảnh hoặc tài liệu. Khi thay mặt tổ chức cung cấp dữ liệu cá nhân của người khác, bạn cần bảo đảm có căn cứ phù hợp để thực hiện việc đó.",
    "Quyền xem và quản lý nội dung phụ thuộc vào vai trò tài khoản. Một số thông tin gian hàng, bản đồ, sự kiện và khuyến mãi được đưa lên kênh công khai theo tính năng xuất bản của dịch vụ; hãy kiểm tra nội dung trước khi công bố.",
    "Bạn có thể cập nhật thông tin qua phần cài đặt tài khoản. Với yêu cầu truy cập, chỉnh sửa, xóa dữ liệu hoặc câu hỏi về quyền riêng tư, hãy liên hệ WayFlo để được hướng dẫn và xác minh yêu cầu. Phạm vi xử lý phụ thuộc vào loại dữ liệu, quyền của người yêu cầu và các nghĩa vụ lưu trữ áp dụng.",
  ]),
  LegalSection("so-huu-tri-tue", "Nội dung và sở hữu trí tuệ", [
    "Bạn giữ các quyền hợp pháp đối với nội dung do mình cung cấp. Việc đưa nội dung lên WayFlo cho phép nền tảng xử lý và hiển thị nội dung đó trong phạm vi cần thiết để cung cấp các tính năng bạn sử dụng.",
    "Tên gọi, nhận diện, phần mềm và thiết kế của WayFlo thuộc về chủ thể có quyền tương ứng. Không sao chép, phân phối hoặc khai thác các thành phần này ngoài phạm vi được cho phép.",
  ]),
  LegalSection("trach-nhiem", "Thông tin chỉ đường và trách nhiệm", [
    "Bản đồ, chỉ đường và kết quả từ công cụ AI mang tính hỗ trợ, có thể chịu ảnh hưởng bởi dữ liệu đầu vào, thay đổi tại tòa nhà hoặc điều kiện kết nối. Đơn vị vận hành cần thường xuyên kiểm tra và cập nhật thông tin.",
    "Khi di chuyển, hãy tuân thủ biển báo thực tế, khu vực hạn chế và hướng dẫn của nhân viên tòa nhà. Trong tình huống khẩn cấp, ưu tiên chỉ dẫn an toàn và phương án sơ tán tại chỗ.",
    "Nếu phát hiện dữ liệu sai hoặc sự cố ảnh hưởng đến việc sử dụng, hãy thông báo để được kiểm tra. Trách nhiệm của các bên được xác định theo thỏa thuận dịch vụ và quy định áp dụng.",
  ]),
  LegalSection("tam-ngung", "Tạm ngưng và chấm dứt sử dụng", [
    "Quyền truy cập một số tính năng có thể bị giới hạn khi gói hết hạn, vượt hạn mức, tài khoản bị vô hiệu hóa hoặc phát hiện hành vi ảnh hưởng đến an toàn hệ thống. Hãy kiểm tra thông báo trong tài khoản và liên hệ người quản lý tổ chức khi cần.",
    "Nếu muốn ngừng sử dụng hoặc đóng tài khoản, hãy liên hệ WayFlo để được hướng dẫn xử lý dữ liệu và các giao dịch còn liên quan. Việc dừng sử dụng không tự động hủy các nghĩa vụ đã phát sinh theo đơn hàng hoặc thỏa thuận hiện có.",
  ]),
  LegalSection("thay-doi", "Thay đổi điều khoản", [
    "Điều khoản có thể được cập nhật để phản ánh thay đổi của dịch vụ. Phiên bản cập nhật sẽ được đăng trên trang này; những thay đổi cần xác nhận lại sẽ được thông báo trong luồng sử dụng liên quan.",
    "Hãy xem lại điều khoản trước khi đăng ký, mua hoặc gia hạn gói. Nếu có thỏa thuận riêng giữa tổ chức và WayFlo, các nội dung tương ứng được thực hiện theo thỏa thuận đó.",
  ]),
  LegalSection('lien-he', 'Liên hệ và hỗ trợ', [
    'Nếu có câu hỏi về điều khoản, dữ liệu cá nhân hoặc giao dịch, vui lòng gửi email đến staff@wayflo.vn. Với yêu cầu liên quan đến tài khoản hoặc thanh toán, hãy cung cấp email đăng ký và mã đơn hàng nếu có; không gửi mật khẩu hoặc mã xác thực.',
  ]),
];
