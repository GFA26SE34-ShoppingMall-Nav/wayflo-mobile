abstract final class GoongConfig {
  static const maptilesKey = String.fromEnvironment('GOONG_MAPTILES_KEY');
  static const apiKey = String.fromEnvironment('GOONG_API_KEY');

  static bool get hasMaptilesKey => maptilesKey.trim().isNotEmpty;
  static bool get hasApiKey => apiKey.trim().isNotEmpty;

  static String get mapStyleUrl {
    final encodedKey = Uri.encodeQueryComponent(maptilesKey);
    return 'https://tiles.goong.io/assets/goong_map_web.json'
        '?api_key=$encodedKey';
  }
}
