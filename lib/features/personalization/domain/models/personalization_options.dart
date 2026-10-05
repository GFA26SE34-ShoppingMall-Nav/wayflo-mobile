import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';

class OptionItem {
  final String code;
  final String title;

  const OptionItem({required this.code, required this.title});

  factory OptionItem.fromJson(Map<String, dynamic> json) {
    return OptionItem(
      code: (json['code'] as String?) ?? (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? (json['name'] as String?) ?? '',
    );
  }
}

class PersonalizationOptions {
  final List<OptionItem> occupations;
  final List<OptionItem> visitPurposes;
  final List<PoiCategory> poiCategories;

  const PersonalizationOptions({
    required this.occupations,
    required this.visitPurposes,
    required this.poiCategories,
  });
}
