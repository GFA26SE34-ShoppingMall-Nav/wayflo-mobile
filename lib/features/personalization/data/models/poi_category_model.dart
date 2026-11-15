import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';

class PoiCategoryModel {
  const PoiCategoryModel({
    required this.categoryId,
    required this.name,
    this.iconUrl,
  });

  final String categoryId;
  final String name;
  final String? iconUrl;

  factory PoiCategoryModel.fromJson(Map<String, dynamic> json) {
    final categoryId = json['categoryId'];
    final name = json['name'];

    if (categoryId is! String ||
        categoryId.isEmpty ||
        name is! String ||
        name.isEmpty) {
      throw const FormatException('Invalid POI category');
    }

    return PoiCategoryModel(
      categoryId: categoryId,
      name: name,
      iconUrl: (json['iconUrl'] ?? json['icon_url']) as String?,
    );
  }

  PoiCategory toEntity() {
    return PoiCategory(categoryId: categoryId, name: name, iconUrl: iconUrl);
  }
}
