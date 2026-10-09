class BuildingPoiSearchResult {
  const BuildingPoiSearchResult({
    required this.id,
    required this.name,
    required this.category,
    required this.floorId,
    required this.floorName,
    this.anchor = const [],
  });

  final String id;
  final String name;
  final String category;
  final String floorId;
  final String floorName;
  final List<double> anchor;

  factory BuildingPoiSearchResult.fromJson(Map<String, dynamic> json) {
    final rawAnchor = json['anchor'];
    return BuildingPoiSearchResult(
      id: (json['id'] ?? json['poiId'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      category: (json['category'] ?? '').toString(),
      floorId: (json['floorId'] ?? json['floor_id'] ?? '').toString(),
      floorName: (json['floorName'] ?? json['floor_name'] ?? '').toString(),
      anchor: rawAnchor is List
          ? rawAnchor
                .map(
                  (value) => value is num
                      ? value.toDouble()
                      : double.tryParse('$value'),
                )
                .whereType<double>()
                .toList(growable: false)
          : const [],
    );
  }
}
