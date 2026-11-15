/// Optional read-only fields shared by the building and global POI DTOs.
class PoiMetadata {
  const PoiMetadata({
    this.images = const [],
    this.brandId,
    this.brandName,
    this.logoUrl,
    this.rating,
    this.reviewCount,
  });
  final List<String> images;
  final String? brandId, brandName, logoUrl;
  final double? rating;
  final int? reviewCount;

  factory PoiMetadata.fromJson(Map<String, dynamic> json) => PoiMetadata(
    images: (json['images'] is List ? json['images'] as List : const [])
        .whereType<String>()
        .map((s) => s.trim())
        .where((s) {
          final uri = Uri.tryParse(s);
          return uri != null &&
              ['http', 'https'].contains(uri.scheme) &&
              uri.host.isNotEmpty;
        })
        .toSet()
        .toList(growable: false),
    logoUrl: readLogoUrl(json['logoUrl'] ?? json['brandLogoUrl']),
    brandId: json['brandId']?.toString(),
    brandName: json['brandName']?.toString(),
    rating: double.tryParse(json['googleRating']?.toString() ?? ''),
    reviewCount: int.tryParse(json['googleReviewCount']?.toString() ?? ''),
  );
  static String? readLogoUrl(Object? raw) {
    final value = raw?.toString().trim();
    final uri = Uri.tryParse(value ?? '');
    return uri != null &&
            ['http', 'https'].contains(uri.scheme) &&
            uri.host.isNotEmpty
        ? value
        : null;
  }

  Map<String, dynamic> toJson() => {
    'images': images,
    'logoUrl': logoUrl,
    'brandId': brandId,
    'brandName': brandName,
    'googleRating': rating,
    'googleReviewCount': reviewCount,
  };
}
