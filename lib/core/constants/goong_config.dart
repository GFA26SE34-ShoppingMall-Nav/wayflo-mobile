abstract final class GoongConfig {
  static const maptilesKey = String.fromEnvironment(
    'GOONG_MAPTILES_KEY',
    defaultValue: '3tmfeaN0MYqxFLsILtK2pL1VMPxeaveYylyhK73C',
  );
  static const apiKey = String.fromEnvironment(
    'GOONG_API_KEY',
    defaultValue: 'zZn07byDKqPfZRH6SMJOh6Q19K9Z1SNshfuWN0EL',
  );

  static bool get hasMaptilesKey => maptilesKey.trim().isNotEmpty;
  static bool get hasApiKey => apiKey.trim().isNotEmpty;

  static String get mapStyleUrl {
    final encodedKey = Uri.encodeQueryComponent(maptilesKey);
    return 'https://tiles.goong.io/assets/goong_map_web.json'
        '?api_key=$encodedKey';
  }
}
