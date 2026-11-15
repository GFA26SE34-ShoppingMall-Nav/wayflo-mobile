import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';

class OptionItem {
  final String code;
  final String title;
  final String? iconKey;

  const OptionItem({required this.code, required this.title, this.iconKey});

  factory OptionItem.fromJson(Map<String, dynamic> json) {
    return OptionItem(
      code: (json['code'] as String?) ?? (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? (json['name'] as String?) ?? '',
      iconKey: (json['iconKey'] as String?)?.trim(),
    );
  }
}

class PersonalizationOptions {
  final List<OptionItem> visitorTypes;
  final List<OptionItem> visitPurposes;
  final List<PoiCategory> poiCategories;

  const PersonalizationOptions({
    required this.visitorTypes,
    required this.visitPurposes,
    required this.poiCategories,
  });
}
