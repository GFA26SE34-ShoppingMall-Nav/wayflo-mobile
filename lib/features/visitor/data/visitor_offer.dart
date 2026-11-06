/// Visitor promotion feed data. Fixtures below are opt-in previews only.
class VisitorOffer {
  const VisitorOffer({
    required this.id,
    required this.title,
    required this.description,
    required this.merchantName,
    required this.buildingName,
    required this.terms,
    this.validityLabel,
    this.benefitLabel,
    this.isDemo = false,
    this.buildingId,
    this.poiId,
    this.floorName,
    this.bannerUrl,
    this.imageUrls = const [],
    this.startTime,
    this.endTime,
    this.isOngoing = false,
  });
  final String id, title, description, merchantName, buildingName, terms;
  final String? validityLabel, benefitLabel;
  final bool isDemo;
  final String? buildingId, poiId, floorName, bannerUrl;
  final List<String> imageUrls;
  final DateTime? startTime, endTime;
  final bool isOngoing;
}

const visitorDemoOffers = [
  VisitorOffer(
    id: 'demo-coffee',
    title: 'Một ly cà phê, thêm một niềm vui',
    description:
        'Ghé WayCoffee để tận hưởng cà phê và trò chuyện cùng bạn bè. Chương trình minh họa giảm giá cho đồ uống trong khung giờ chiều.',
    merchantName: 'WayCoffee',
    buildingName: 'Vincom Mega Mall Grand Park',
    terms:
        'Mẫu giao diện: giảm 20% cho đồ uống, tối đa 30.000đ/đơn. Không cộng dồn ưu đãi. Đây không phải chương trình đang áp dụng tại cửa hàng.',
    validityLabel: '14:00 – 17:00 · Lịch minh họa',
    benefitLabel: 'GIẢM 20%',
    isDemo: true,
  ),
  VisitorOffer(
    id: 'demo-food',
    title: 'Bữa ngon cho cả nhóm',
    description:
        'Cùng bạn bè khám phá thực đơn tại Phố Bếp. Ưu đãi mẫu dành cho nhóm từ hai người, bao gồm món chính và đồ uống.',
    merchantName: 'Phố Bếp',
    buildingName: 'Vincom Center Đồng Khởi',
    terms:
        'Mẫu giao diện: giảm 50.000đ cho hóa đơn từ 300.000đ. Một ưu đãi/đơn, không quy đổi tiền mặt. Không thể sử dụng ưu đãi demo.',
    validityLabel: 'Thứ Hai – Thứ Sáu · Lịch minh họa',
    benefitLabel: 'GIẢM 50.000Đ',
    isDemo: true,
  ),
  VisitorOffer(
    id: 'demo-fashion',
    title: 'Làm mới phong cách cuối tuần',
    description:
        'Khám phá bộ sưu tập mới tại Urban Wear. Ưu đãi minh họa cho các sản phẩm thời trang được chọn.',
    merchantName: 'Urban Wear',
    buildingName: 'Crescent Mall',
    terms:
        'Mẫu giao diện: giảm đến 30% trên sản phẩm chọn lọc. Không áp dụng cho phụ kiện hoặc sản phẩm giảm giá khác. Dữ liệu chưa được cửa hàng xác nhận.',
    validityLabel: 'Cuối tuần · Lịch minh họa',
    benefitLabel: 'ĐẾN 30%',
    isDemo: true,
  ),
  VisitorOffer(
    id: 'demo-cinema',
    title: 'Hẹn nhau một buổi xem phim',
    description:
        'Một buổi xem phim thật vui với combo vé và bắp nước tại CinePlay. Chương trình dùng để minh họa giao diện ưu đãi giải trí.',
    merchantName: 'CinePlay',
    buildingName: 'Vincom Mega Mall Thảo Điền',
    terms:
        'Mẫu giao diện: combo hai vé và bắp nước từ 199.000đ. Không áp dụng suất đặc biệt. Không phải giá bán hoặc ưu đãi thực tế.',
    validityLabel: 'Suất trước 18:00 · Lịch minh họa',
    benefitLabel: 'COMBO 199K',
    isDemo: true,
  ),
];
