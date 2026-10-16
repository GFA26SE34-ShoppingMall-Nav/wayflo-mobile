import 'package:maplibre_gl/maplibre_gl.dart';

enum HomeMapTheme {
  standard('Tiêu chuẩn'),
  colorful('Nhiều màu'),
  minimal('Tối giản');

  const HomeMapTheme(this.label);
  final String label;
}

/// Style-spec paint deltas only. Typed SDK properties include nulls and could
/// reset unrelated expressions; never change layout, sources or road labels.
class HomeMapPaint implements LayerProperties {
  const HomeMapPaint(this.paint);
  final Map<String, dynamic> paint;
  @override
  Map<String, dynamic> toJson({bool skipNulls = true}) => Map.of(paint);
}

Map<String, dynamic> homeBaseMapPaint(
  String id,
  String? type, {
  HomeMapTheme theme = HomeMapTheme.standard,
}) {
  final name = id.toLowerCase();
  final vivid = theme == HomeMapTheme.colorful;
  final minimal = theme == HomeMapTheme.minimal;
  if (type == 'background' && name == 'background') {
    return {
      'background-color': minimal
          ? '#FAFAFA'
          : vivid
          ? '#FFF8E7'
          : '#F8FBFF',
    };
  }
  if (type != 'fill') return const {};
  if (RegExp(r'^water(?:[-_]|$)').hasMatch(name)) {
    return {
      'fill-color': minimal
          ? '#D7DEE5'
          : vivid
          ? '#60C9F2'
          : '#A9D6FF',
    };
  }
  if (RegExp(r'^(landcover|landuse)(?:[-_]|$)').hasMatch(name)) {
    return {
      'fill-color':
          name.contains('park') ||
              name.contains('wood') ||
              name.contains('grass')
          ? (minimal
                ? '#E3E8E3'
                : vivid
                ? '#8DD8A0'
                : '#CBEFD8')
          : (minimal
                ? '#F1F1F1'
                : vivid
                ? '#FFF0CF'
                : '#EEF4FC'),
    };
  }
  if (name == 'building' || name.startsWith('building-')) {
    return {
      'fill-color': minimal
          ? '#E0E0E0'
          : vivid
          ? '#E4BFA5'
          : '#DAE6F5',
    };
  }
  return const {};
}

Future<void> applyHomeMapPalette({
  HomeMapTheme theme = HomeMapTheme.standard,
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
        final paint = homeBaseMapPaint(
          id,
          properties?['type'] as String?,
          theme: theme,
        );
        if (paint.isNotEmpty) await setPaint(id, HomeMapPaint(paint));
      } catch (_) {
        // A replaced/missing style layer must not interrupt location or routes.
      }
    }
  } catch (_) {
    // Styling is optional; keep the provider's usable map on failure.
  }
}
