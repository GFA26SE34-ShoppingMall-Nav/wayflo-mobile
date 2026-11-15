/// Local presentation fixtures only. Never posted to BE or saved as feedback.
class BuildingPhoto {
  const BuildingPhoto(this.source, {this.isMock = false});
  final String source;
  final bool isMock;
  bool get isAsset => source.startsWith('assets/');
}

const buildingPreviewPhotos = [
  BuildingPhoto('assets/images/sky_glass/facade.png', isMock: true),
  BuildingPhoto(
    'assets/backgrounds/entry/atrium-light-landscape.png',
    isMock: true,
  ),
  BuildingPhoto('assets/images/sky_glass/coffee.png', isMock: true),
];

class BuildingReview {
  const BuildingReview({
    this.id,
    required this.name,
    required this.initials,
    required this.dateLabel,
    required this.stars,
    required this.comment,
    this.avatarUrl,
    this.photos = const [],
    this.poiId,
    this.poiName,
    this.replyContent,
    this.replyBy,
    this.replyDateLabel,
    this.replyToEarlierVersion = false,
  });
  final String? id;
  final String name, initials, dateLabel, comment;
  final String? avatarUrl;
  final int stars;
  final List<BuildingPhoto> photos;
  final String? poiId, poiName, replyContent, replyBy, replyDateLabel;
  final bool replyToEarlierVersion;
}

class BuildingReviewCollection {
  const BuildingReviewCollection({
    required this.items,
    required this.isMock,
    this.totalCount,
    this.ratingAverage,
    this.loadNext,
    this.myReview,
  });
  final List<BuildingReview> items;
  final bool isMock;
  final int? totalCount;
  final double? ratingAverage;
  final BuildingReview? myReview;
  final Future<BuildingReviewCollection> Function()? loadNext;
  int get count => totalCount ?? items.length;
  double get average =>
      ratingAverage ??
      (items.isEmpty
          ? 0
          : items.fold<int>(0, (sum, item) => sum + item.stars) / items.length);

  // Explicitly mock until a building-review contract is supplied by BE.
  static const preview = BuildingReviewCollection(
    isMock: true,
    items: [
      BuildingReview(
        name: 'Minh Lê',
        initials: 'ML',
        dateLabel: '2 ngày trước',
        stars: 5,
        comment: 'Không gian rộng, nhiều quán ăn. Cuối tuần khá đông.',
        photos: [
          BuildingPhoto(
            'assets/backgrounds/entry/atrium-light-landscape.png',
            isMock: true,
          ),
          BuildingPhoto('assets/images/sky_glass/food.png', isMock: true),
          BuildingPhoto('assets/images/sky_glass/coffee.png', isMock: true),
        ],
      ),
      BuildingReview(
        name: 'Thu Nguyễn',
        initials: 'TN',
        dateLabel: '5 ngày trước',
        stars: 4,
        comment: 'Nhiều cửa hàng để lựa chọn, khu cà phê khá dễ tìm.',
        photos: [
          BuildingPhoto('assets/images/sky_glass/coffee.png', isMock: true),
        ],
      ),
      BuildingReview(
        name: 'Hoàng Anh',
        initials: 'HA',
        dateLabel: '1 tuần trước',
        stars: 5,
        comment: 'Đi cùng gia đình rất tiện. Sảnh sáng và thoáng.',
        photos: [
          BuildingPhoto(
            'assets/backgrounds/entry/atrium-light-landscape.png',
            isMock: true,
          ),
        ],
      ),
    ],
  );
}
