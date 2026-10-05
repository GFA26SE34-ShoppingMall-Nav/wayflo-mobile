import 'package:wayflo_mobile/features/personalization/domain/models/user_preferences.dart';

class UserPreferencesModel extends UserPreferences {
  const UserPreferencesModel({
    required super.routeMode,
    required super.preferredCategories,
    required super.personalizationEnabled,
    required super.occupation,
    required super.visitPurpose,
  });

  factory UserPreferencesModel.fromJson(Map<String, dynamic> json) {
    String occ = 'OFFICE_WORKER';
    List<String> vp = [];

    final desc = json['description'];
    if (desc is Map<String, dynamic>) {
      occ = desc['occupation'] as String? ?? 'OFFICE_WORKER';
      final rawVp = desc['visitPurpose'];
      if (rawVp is List) {
        vp = rawVp.map((e) => e.toString()).toList();
      }
    }

    final rawCats = json['preferredCategories'];
    List<String> cats = [];
    if (rawCats is List) {
      cats = rawCats.map((e) => e.toString()).toList();
    }

    return UserPreferencesModel(
      routeMode: json['routeMode'] as String? ?? 'ELEVATOR',
      preferredCategories: cats,
      personalizationEnabled: json['personalizationEnabled'] as bool? ?? true,
      occupation: occ,
      visitPurpose: vp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'routeMode': routeMode,
      'preferredCategories': preferredCategories,
      'personalizationEnabled': personalizationEnabled,
      'description': {
        'occupation': occupation,
        'visitPurpose': visitPurpose,
      },
    };
  }
}
