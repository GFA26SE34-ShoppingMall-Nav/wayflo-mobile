import 'package:flutter/material.dart';
import 'package:wayflo_mobile/core/constants/api_constants.dart';
import '../../domain/entities/poi_category.dart';
import '../../domain/models/personalization_options.dart';
import 'setup_widgets.dart';

/// Shared icon vocabulary for onboarding and editing saved preferences.
IconData visitorTypeIcon(OptionItem item) {
  final code = item.code.trim().toUpperCase();
  final iconByCode = switch (code) {
    'OFFICE_WORKER' => Icons.badge_outlined,
    'FAMILY' => Icons.family_restroom_rounded,
    'STUDENT' => Icons.school_outlined,
    'TOURIST' => Icons.travel_explore_rounded,
    'FREELANCER' => Icons.person_outline_rounded,
    'REMOTE_WORKER' => Icons.laptop_mac_rounded,
    'BUSINESS_OWNER' => Icons.storefront_outlined,
    'SENIOR_VISITOR' => Icons.elderly_rounded,
    'LOCAL_RESIDENT' => Icons.home_outlined,
    'CONTENT_CREATOR' => Icons.photo_camera_outlined,
    'CAREGIVER' => Icons.volunteer_activism_outlined,
    'BUSINESS_GUEST' => Icons.handshake_outlined,
    'FIRST_TIME_VISITOR' => Icons.waving_hand_outlined,
    'REGULAR_VISITOR' => Icons.replay_rounded,
    'SOLO_VISITOR' => Icons.person_pin_circle_outlined,
    _ => null,
  };
  return iconByCode ??
      personalizationOptionIcon(
        item.iconKey,
        fallback: Icons.person_outline_rounded,
      );
}

IconData visitPurposeIcon(OptionItem item) {
  final code = item.code.trim().toUpperCase();

  // Keep the catalog visually scannable. These icons intentionally use
  // different silhouettes so they remain distinguishable at 20-24dp.
  final iconByCode = switch (code) {
    'QUICK_LUNCH' => Icons.restaurant_outlined,
    'WEEKEND_OUTING' => Icons.family_restroom_rounded,
    'WORK_STUDY' => Icons.laptop_mac_rounded,
    'SHOPPING' => Icons.shopping_bag_outlined,
    'ENTERTAINMENT' => Icons.local_movies_rounded,
    'GROCERY' => Icons.local_grocery_store_rounded,
    'MEET_FRIENDS' => Icons.people_alt_rounded,
    'BUSINESS_MEETING' => Icons.business_center_rounded,
    'FAMILY_ACTIVITIES' => Icons.child_friendly_rounded,
    'HEALTH_WELLNESS' => Icons.favorite_rounded,
    'USE_SERVICES' => Icons.home_repair_service_rounded,
    'ATTEND_EVENT' => Icons.confirmation_number_rounded,
    'PICKUP_RETURN' => Icons.swap_horiz_rounded,
    'CELEBRATION_DINING' => Icons.cake_rounded,
    'QUICK_ERRANDS' => Icons.checklist_rounded,
    'EXPLORE_MALL' => Icons.explore_rounded,
    _ => null,
  };
  if (iconByCode != null) return iconByCode;

  final iconFromApi = personalizationOptionIcon(
    item.iconKey,
    fallback: Icons.flag_outlined,
  );

  // Prefer a valid icon key supplied by the API. Older API data does not
  // provide iconKey, so use the stable purpose code/title as a fallback.
  if (iconFromApi != Icons.flag_outlined) return iconFromApi;

  final title = item.title.trim().toLowerCase();

  if (code.contains('LUNCH') ||
      code.contains('DINING') ||
      code.contains('FOOD') ||
      title.contains('ăn trưa') ||
      title.contains('ăn uống')) {
    return Icons.lunch_dining_rounded;
  }
  if (code.contains('FAMILY') || title.contains('gia đình')) {
    return Icons.family_restroom_rounded;
  }
  if (code.contains('COFFEE') ||
      code.contains('WORK') ||
      title.contains('cà phê') ||
      title.contains('học bài')) {
    return Icons.local_cafe_rounded;
  }
  if (code.contains('FASHION') ||
      code.contains('APPAREL') ||
      title.contains('thời trang')) {
    return Icons.checkroom_rounded;
  }
  if (code.contains('MOVIE') ||
      code.contains('ENTERTAINMENT') ||
      title.contains('xem phim') ||
      title.contains('giải trí')) {
    return Icons.local_movies_rounded;
  }
  if (code.contains('GROCERY') ||
      code.contains('SUPERMARKET') ||
      title.contains('siêu thị')) {
    return Icons.local_grocery_store_rounded;
  }
  if (code.contains('FRIEND') || title.contains('bạn bè')) {
    return Icons.groups_rounded;
  }
  if (code.contains('SHOPPING') || title.contains('mua sắm')) {
    return Icons.shopping_bag_rounded;
  }

  return Icons.explore_outlined;
}

IconData preferenceCategoryIcon(PoiCategory category) {
  final fromApi = personalizationOptionIcon(
    category.iconUrl,
    fallback: Icons.category_outlined,
  );
  if (fromApi != Icons.category_outlined) return fromApi;
  final name = category.name.toLowerCase();
  if (name.contains('cà phê') || name.contains('đồ uống')) {
    return Icons.local_cafe_outlined;
  }
  if (name.contains('ẩm thực') || name.contains('ăn uống')) {
    return Icons.restaurant_outlined;
  }
  if (name.contains('thời trang')) return Icons.checkroom_outlined;
  if (name.contains('điện tử') || name.contains('công nghệ')) {
    return Icons.devices_outlined;
  }
  if (name.contains('làm đẹp') || name.contains('mỹ phẩm')) {
    return Icons.face_retouching_natural_outlined;
  }
  if (name.contains('giải trí')) return Icons.sports_esports_outlined;
  if (name.contains('điện ảnh') || name.contains('phim')) {
    return Icons.local_movies_outlined;
  }
  if (name.contains('sức khỏe') ||
      name.contains('gym') ||
      category.iconUrl == 'gym-icon' ||
      category.iconUrl == 'fitness-icon') {
    return Icons.fitness_center_outlined;
  }
  if (name.contains('siêu thị')) return Icons.local_grocery_store_outlined;
  return personalizationOptionIcon(
    category.iconUrl,
    fallback: Icons.category_outlined,
  );
}

/// API images take precedence over the legacy name-based icon vocabulary.
/// Deleted, empty or unavailable images restore the original category icon.
class PoiCategoryIcon extends StatelessWidget {
  const PoiCategoryIcon(this.category, {super.key, this.size = 24, this.color});
  final PoiCategory category;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      preferenceCategoryIcon(category),
      size: size,
      color: color,
    );
    final raw = category.iconUrl?.trim() ?? '';
    final uri = Uri.tryParse(raw);
    if (uri == null || raw.isEmpty) return fallback;
    final url = raw.startsWith('/')
        ? Uri.parse(ApiConstants.baseUrl).resolve(raw)
        : uri;
    if (!['http', 'https'].contains(url.scheme) || url.host.isEmpty) {
      return fallback;
    }
    return Image.network(
      url.toString(),
      key: ValueKey(url.toString()),
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
