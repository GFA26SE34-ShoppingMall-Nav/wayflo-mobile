import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/personalization/domain/models/personalization_options.dart';
import 'package:wayflo_mobile/features/personalization/presentation/widgets/personalization_option_icon.dart';

void main() {
  test('parses iconKey from a personalization option', () {
    final item = OptionItem.fromJson(const {
      'code': 'QUICK_LUNCH',
      'title': 'Ăn trưa nhanh',
      'iconKey': 'food',
    });

    expect(item.iconKey, 'food');
    expect(
      personalizationOptionIcon(item.iconKey, fallback: Icons.flag),
      Icons.lunch_dining_rounded,
    );
  });

  test('uses fallback for an unknown iconKey', () {
    expect(
      personalizationOptionIcon('future_icon', fallback: Icons.flag_outlined),
      Icons.flag_outlined,
    );
  });

  test('maps POI category icon keys returned by the backend', () {
    const expectedIcons = <String, IconData>{
      'restaurant-icon': Icons.restaurant_outlined,
      'coffee-icon': Icons.local_cafe_outlined,
      'electronics-icon': Icons.devices_other_outlined,
      'cosmetics-icon': Icons.brush_outlined,
      'book-icon': Icons.menu_book_outlined,
      'movie-icon': Icons.local_movies_outlined,
      'supermarket-icon': Icons.local_grocery_store_outlined,
      'apparel-icon': Icons.checkroom_outlined,
      'kids-icon': Icons.toys_outlined,
    };

    for (final entry in expectedIcons.entries) {
      expect(
        personalizationOptionIcon(entry.key, fallback: Icons.storefront),
        entry.value,
        reason: entry.key,
      );
    }
  });
}
