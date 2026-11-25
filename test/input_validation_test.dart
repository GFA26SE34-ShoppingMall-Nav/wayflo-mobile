import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:wayflo_mobile/features/personalization/domain/entities/poi_category.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/preference_icons.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:wayflo_mobile/core/utils/input_validation.dart';
import 'package:wayflo_mobile/core/storage/token_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Admin image takes priority and updates when category URL changes',
    (tester) async {
      late BuildContext context;
      await tester.pumpWidget(
        Builder(
          builder: (value) {
            context = value;
            return const SizedBox();
          },
        ),
      );
      final first =
          PoiCategoryIcon(
                const PoiCategory(
                  categoryId: '1',
                  name: 'Cà phê',
                  iconUrl: 'https://example.com/first.png',
                ),
              ).build(context)
              as Image;
      final next =
          PoiCategoryIcon(
                const PoiCategory(
                  categoryId: '1',
                  name: 'Cà phê',
                  iconUrl: 'https://example.com/next.png',
                ),
              ).build(context)
              as Image;
      expect(
        (first.image as NetworkImage).url,
        'https://example.com/first.png',
      );
      expect((next.image as NetworkImage).url, 'https://example.com/next.png');
      expect(first.key, isNot(next.key));
      // Removing the admin image restores the original category icon.
      for (final removed in <String?>[null, '', '   ']) {
        final fallback =
            PoiCategoryIcon(
                  PoiCategory(
                    categoryId: '1',
                    name: 'Cà phê',
                    iconUrl: removed,
                  ),
                ).build(context)
                as Icon;
        expect(fallback.icon, Icons.local_cafe_outlined);
      }
      final failedImage =
          first.errorBuilder!(context, Exception('deleted image'), null)
              as Icon;
      expect(failedImage.icon, Icons.local_cafe_outlined);

      expect(
        PoiCategoryIcon(
          const PoiCategory(
            categoryId: '1',
            name: 'Cà phê',
            iconUrl: 'javascript:bad',
          ),
        ).build(context),
        isA<Icon>(),
      );
    },
  );
  test('Vietnam mobile prefixes and exact length', () {
    for (final prefix in ['03', '05', '07', '08', '09']) {
      expect(isVietnamMobilePhone(' ${prefix}12345678 '), isTrue);
    }
    for (final value in [
      '',
      '0212345678',
      '0612345678',
      '091234567',
      '09123456789',
      '09-1234567',
      '09123abcde',
    ]) {
      expect(isVietnamMobilePhone(value), isFalse, reason: value);
    }
  });
  test(
    'email and unknown sessions cannot change password; logout clears method',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      final storage = TokenStorage(const FlutterSecureStorage());
      expect(await storage.canChangePassword(), isFalse);
      await storage.saveLoginMethod('email');
      expect(await storage.canChangePassword(), isFalse);
      await storage.saveLoginMethod('google');
      expect(await storage.canChangePassword(), isTrue);
      await storage.clear();
      expect(await storage.canChangePassword(), isFalse);
    },
  );
}
