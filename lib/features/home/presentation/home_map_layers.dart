/// Goong's base-map points of interest, not WayFlo's building markers.
bool isHomeBasePoiLayer(String id) =>
    RegExp(r'^poi(?:[-_]|$)', caseSensitive: false).hasMatch(id);

/// Runs after each style load. A missing layer must not break navigation.
Future<void> hideHomeBasePoiLayers({
  required Future<List> Function() getLayerIds,
  required Future<void> Function(String, bool) setVisibility,
}) async {
  try {
    final layers = await getLayerIds();
    for (final id in layers.whereType<String>().where(isHomeBasePoiLayer)) {
      try {
        await setVisibility(id, false);
      } catch (_) {
        // The native style may have been replaced while this call was pending.
      }
    }
  } catch (_) {
    // Cosmetic filtering should not prevent the map, location or route loading.
  }
}
