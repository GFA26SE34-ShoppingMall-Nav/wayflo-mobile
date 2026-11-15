class BuildingModel {
  const BuildingModel({
    required this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.shortName,
    this.description,
    this.openingTime,
    this.closingTime,
    this.logoUrl,
    this.website,
    this.hotline,
    this.images = const [],
  });

  final String id;
  final String name;
  final String? shortName;
  final String address;
  final double? latitude;
  final double? longitude;
  final String? description;
  final String? openingTime;
  final String? closingTime;
  final String? logoUrl;
  final String? website;
  final String? hotline;
  final List<String> images;

  bool get hasCoordinates => latitude != null && longitude != null;

  factory BuildingModel.fromJson(Map<String, dynamic> json) {
    return BuildingModel(
      id: _readString(json, const ['building_id', 'buildingId', 'id', '_id']),
      name: _readString(json, const ['building_name', 'buildingName', 'name']),
      shortName: _readOptionalString(json, const ['shortName', 'short_name']),
      address: _readString(json, const ['address', 'addressLabel']),
      latitude: _readDouble(json, const ['latitude', 'lat']),
      longitude: _readDouble(json, const ['longitude', 'lng', 'lon']),
      description: _readOptionalString(json, const ['description']),
      openingTime: _readOptionalString(json, const [
        'opening_time',
        'openingTime',
      ]),
      closingTime: _readOptionalString(json, const [
        'closing_time',
        'closingTime',
      ]),
      logoUrl: _readOptionalString(json, const ['logo_url', 'logoUrl', 'logo']),
      website: _readOptionalString(json, const ['website']),
      hotline: _readOptionalString(json, const ['hotline']),
      images: json['images'] is List
          ? (json['images'] as List)
                .whereType<String>()
                .where((url) => url.trim().isNotEmpty)
                .toList()
          : const [],
    );
  }

  static String _readString(Map<String, dynamic> json, List<String> keys) {
    return _readOptionalString(json, keys) ?? '';
  }

  static String? _readOptionalString(
    Map<String, dynamic> json,
    List<String> keys,
  ) {
    for (final key in keys) {
      final value = json[key]?.toString().trim();
      if (value != null && value.isNotEmpty && value != 'null') return value;
    }
    return null;
  }

  static double? _readDouble(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = json[key];
      if (value is num) return value.toDouble();
      final parsed = double.tryParse(value?.toString() ?? '');
      if (parsed != null) return parsed;
    }
    return null;
  }
}
