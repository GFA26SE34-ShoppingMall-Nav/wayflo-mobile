/// Presentation only: never changes floor IDs used by routing or the map.
String indoorFloorLabel(String? title) {
  final value = title?.trim() ?? '';
  return switch (value.toLowerCase()) {
    'g' || 'ground floor' || 'tầng g' => 'Tầng trệt',
    'first floor' => 'Tầng 1',
    'second floor' => 'Tầng 2',
    'third floor' => 'Tầng 3',
    _ => value,
  };
}

/// Published geometry types are not visitor-facing business categories.
String? indoorCategoryLabel(String? category) {
  final value = category?.trim() ?? '';
  if (value.isEmpty ||
      const {
        'room',
        'poi',
        'space',
        'store',
        'shop',
      }.contains(value.toLowerCase())) {
    return null;
  }
  return value;
}
