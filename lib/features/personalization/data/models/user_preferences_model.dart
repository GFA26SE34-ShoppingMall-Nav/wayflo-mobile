import 'package:wayflo_mobile/features/personalization/domain/models/user_preferences.dart';
import 'package:wayflo_mobile/features/navigation/data/models/route_models.dart';

class UserPreferencesModel extends UserPreferences {
  const UserPreferencesModel({
    required super.routeMode,
    required super.preferredCategories,
    super.preferredCategoryNames,
    required super.personalizationEnabled,
    required super.occupation,
    required super.visitPurpose,
    super.isConfigured,
  });

  factory UserPreferencesModel.fromJson(Map<String, dynamic> json) {
    String occ = 'OFFICE_WORKER';
    List<String> vp = [];

    final desc = json['description'];
    if (desc is Map) {
      occ = desc['occupation']?.toString() ?? 'OFFICE_WORKER';
      final rawVp = desc['visitPurpose'];
      if (rawVp is List) {
        vp = rawVp
            .map((e) => e.toString().trim())
            .where((code) => code.isNotEmpty)
            .toList(growable: false);
      }
    }

    final rawCats = json['preferredCategories'];
    List<String> cats = [];
    List<String> catNames = [];
    if (rawCats is List) {
      cats = rawCats
          .map((item) {
            if (item is Map) {
              return item['categoryId']?.toString().trim() ?? '';
            }
            return item.toString().trim();
          })
          .where((id) => id.isNotEmpty)
          .toList(growable: false);
      catNames = rawCats
          .map(
            (item) => item is Map ? item['name']?.toString().trim() ?? '' : '',
          )
          .where((name) => name.isNotEmpty)
          .toList(growable: false);
    }

    return UserPreferencesModel(
      routeMode: RouteMode.fromPreference(json['routeMode']?.toString()).code,
      preferredCategories: cats,
      preferredCategoryNames: catNames,
      personalizationEnabled: json['personalizationEnabled'] as bool? ?? false,
      occupation: occ,
      visitPurpose: vp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'routeMode': RouteMode.fromPreference(routeMode).code,
      'preferredCategories': preferredCategories,
      'personalizationEnabled': personalizationEnabled,
      'description': {'occupation': occupation, 'visitPurpose': visitPurpose},
    };
  }
}
