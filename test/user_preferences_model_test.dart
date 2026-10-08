import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/personalization/data/models/user_preferences_model.dart';

void main() {
  group('UserPreferencesModel', () {
    test('keeps personalization enabled when backend returns true', () {
      final preferences = UserPreferencesModel.fromJson({
        'personalizationEnabled': true,
      });

      expect(preferences.personalizationEnabled, isTrue);
    });

    test('defaults personalization to false when backend omits the field', () {
      final preferences = UserPreferencesModel.fromJson(const {});

      expect(preferences.personalizationEnabled, isFalse);
    });

    test(
      'extracts category ids from preference objects returned by backend',
      () {
        final preferences = UserPreferencesModel.fromJson({
          'preferredCategories': [
            {
              'categoryId': '45f8ddf4-89b4-4d96-b831-4cf05ae3cf5f',
              'name': 'Ẩm thực',
              'iconUrl': 'restaurant',
            },
          ],
        });

        expect(preferences.preferredCategories, [
          '45f8ddf4-89b4-4d96-b831-4cf05ae3cf5f',
        ]);
        expect(preferences.preferredCategoryNames, ['Ẩm thực']);
      },
    );
  });
}
