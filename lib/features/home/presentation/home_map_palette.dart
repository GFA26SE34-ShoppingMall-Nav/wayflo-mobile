import 'package:maplibre_gl/maplibre_gl.dart';

/// Style-spec paint deltas only. Typed SDK properties include nulls and could
/// reset unrelated expressions; never change layout, sources or road labels.
class HomeMapPaint implements LayerProperties {
  const HomeMapPaint(this.paint);
  final Map<String, dynamic> paint;
  @override
  Map<String, dynamic> toJson({bool skipNulls = true}) => Map.of(paint);
}

Map<String, dynamic> homeBaseMapPaint(String id, String? type) {
  final name = id.toLowerCase();
  if (type == 'background' && name == 'background') {
    return {'background-color': '#F6F9FE'};
  }
  if (type != 'fill') return const {};
  if (RegExp(r'^water(?:[-_]|$)').hasMatch(name)) {
    return {'fill-color': '#CFE5FC'};
  }
  if (RegExp(r'^(landcover|landuse)(?:[-_]|$)').hasMatch(name)) {
    return {
      'fill-color':
          name.contains('park') ||
              name.contains('wood') ||
              name.contains('grass')
          ? '#EAF5F0'
          : '#F0F4FA',
    };
  }
  if (name == 'building' || name.startsWith('building-')) {
    return {'fill-color': '#E2EAF5'};
  }
  return const {};
}

Future<void> applyHomeMapPalette({
  required Future<List> Function() getLayerIds,
  required Future<Map<String, dynamic>?> Function(String) getProperties,
  required Future<void> Function(String, HomeMapPaint) setPaint,
}) async {
  try {
    for (final id in (await getLayerIds()).whereType<String>()) {
      if (!RegExp(
        r'^(background$|water(?:[-_]|$)|landcover(?:[-_]|$)|landuse(?:[-_]|$)|building(?:[-_]|$))',
        caseSensitive: false,
      ).hasMatch(id)) {
        continue;
      }
      try {
        final properties = await getProperties(id);
        final paint = homeBaseMapPaint(id, properties?['type'] as String?);
        if (paint.isNotEmpty) await setPaint(id, HomeMapPaint(paint));
      } catch (_) {
        // A replaced/missing style layer must not interrupt location or routes.
      }
    }
  } catch (_) {
    // Styling is optional; keep the provider's usable map on failure.
  }
}
