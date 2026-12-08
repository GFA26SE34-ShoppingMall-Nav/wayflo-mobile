import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/user_preferences.dart';
import 'package:wayflo_mobile/features/personalization/data/datasources/personalization_remote_data_source.dart';
import 'package:wayflo_mobile/features/personalization/data/models/user_preferences_model.dart';

void main() {
  test(
    'Default, legacy, missing and unknown route modes serialize to FASTEST',
    () {
      expect(UserPreferences.defaultPreferences().routeMode, 'FASTEST');
      for (final code in [
        null,
        '',
        'WHEELCHAIR',
        'STAIRS',
        'UNKNOWN',
        'FEWEST_TRANSFERS',
      ]) {
        final model = UserPreferencesModel.fromJson({'routeMode': code});
        expect(model.routeMode, 'FASTEST');
        expect(model.toJson()['routeMode'], 'FASTEST');
      }
      for (final code in ['FASTEST', 'ESCALATOR', 'ELEVATOR']) {
        final model = UserPreferencesModel.fromJson({'routeMode': code});
        expect(model.toJson()['routeMode'], code);
      }
      expect(
        UserPreferencesModel.fromJson({'routeMode': 'AVOID_STAIRS'}).routeMode,
        'ESCALATOR',
      );
      expect(
        UserPreferencesModel.fromJson({'routeMode': 'ACCESSIBLE'}).routeMode,
        'ELEVATOR',
      );
    },
  );
  test(
    'PUT preferences only sends valid BE route codes and preserves other fields',
    () async {
      final requests = <RequestOptions>[];
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (r, h) {
              requests.add(r);
              h.resolve(Response(requestOptions: r, data: {'success': true}));
            },
          ),
        );
      for (final code in [
        'WHEELCHAIR',
        'FEWEST_TRANSFERS',
        'FASTEST',
        'ESCALATOR',
        'ELEVATOR',
      ]) {
        await PersonalizationRemoteDataSource(dio).updatePreferences(
          routeMode: code,
          preferredCategories: ['category-uuid'],
          personalizationEnabled: true,
          occupation: 'OFFICE_WORKER',
          visitPurpose: ['SHOPPING'],
        );
        expect(
          requests.last.data['routeMode'],
          code == 'WHEELCHAIR' || code == 'FEWEST_TRANSFERS' ? 'FASTEST' : code,
        );
        expect(requests.last.data['preferredCategories'], ['category-uuid']);
        expect(requests.last.data['description'], {
          'occupation': 'OFFICE_WORKER',
          'visitPurpose': ['SHOPPING'],
        });
      }
    },
  );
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
