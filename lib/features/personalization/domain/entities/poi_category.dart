class PoiCategory {
  const PoiCategory({
    required this.categoryId,
    required this.name,
    this.iconUrl,
  });

  final String categoryId;
  final String name;
  final String? iconUrl;
}
