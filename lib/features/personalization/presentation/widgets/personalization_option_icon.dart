import 'package:flutter/material.dart';

IconData personalizationOptionIcon(
  String? iconKey, {
  required IconData fallback,
}) {
  final normalizedKey = iconKey
      ?.trim()
      .toLowerCase()
      .replaceAll('-', '_')
      .replaceFirst(RegExp(r'_icon$'), '');

  return switch (normalizedKey) {
    'work' => Icons.business_center_outlined,
    'family' => Icons.family_restroom_rounded,
    'education' => Icons.school_outlined,
    'explore' => Icons.travel_explore_rounded,
    'person' => Icons.person_outline_rounded,
    'laptop' => Icons.laptop_mac_rounded,
    'business' => Icons.storefront_outlined,
    'accessibility' => Icons.accessible_rounded,
    'home' => Icons.home_outlined,
    'camera' => Icons.photo_camera_outlined,
    'support' => Icons.volunteer_activism_outlined,
    'handshake' => Icons.handshake_outlined,
    'new_visitor' => Icons.waving_hand_outlined,
    'repeat' => Icons.replay_rounded,
    'food' => Icons.lunch_dining_rounded,
    'coffee' => Icons.local_cafe_outlined,
    'shopping' => Icons.shopping_bag_outlined,
    'entertainment' => Icons.movie_outlined,
    'grocery' => Icons.shopping_cart_outlined,
    'friends' => Icons.groups_outlined,
    'wellness' => Icons.spa_outlined,
    'services' => Icons.miscellaneous_services_outlined,
    'event' => Icons.event_outlined,
    'package' => Icons.inventory_2_outlined,
    'celebration' => Icons.celebration_outlined,
    'errands' => Icons.task_alt_outlined,
    'category' => Icons.category_outlined,
    'restaurant' => Icons.restaurant_outlined,
    'electronics' => Icons.devices_other_outlined,
    'cosmetics' => Icons.brush_outlined,
    'book' => Icons.menu_book_outlined,
    'movie' => Icons.local_movies_outlined,
    'supermarket' => Icons.local_grocery_store_outlined,
    'apparel' => Icons.checkroom_outlined,
    'kids' => Icons.toys_outlined,
    _ => fallback,
  };
}
