import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/home/presentation/home_map_palette.dart';

void main() {
  test('Fresh blue water and green parks preserve navigation and labels', () {
    expect(homeBaseMapPaint('background', 'background'), {
      'background-color': '#F8FBFF',
    });
    expect(homeBaseMapPaint('water', 'fill'), {'fill-color': '#A9D6FF'});
    expect(homeBaseMapPaint('landuse-park', 'fill'), {'fill-color': '#CBEFD8'});
    expect(homeBaseMapPaint('landcover-grass', 'fill'), {
      'fill-color': '#CBEFD8',
    });
    expect(homeBaseMapPaint('landuse-residential', 'fill'), {
      'fill-color': '#EEF4FC',
    });
    expect(homeBaseMapPaint('building', 'fill'), {'fill-color': '#DAE6F5'});
    for (final id in [
      'road-label',
      'wayflo-route',
      'wayflo-building-pin',
      'symbols',
      'water-label',
    ]) {
      expect(homeBaseMapPaint(id, 'symbol'), isEmpty);
    }
    expect(homeBaseMapPaint('building-extrusion', 'fill-extrusion'), isEmpty);
    expect(
      const HomeMapPaint({'fill-color': '#fff'}).toJson(skipNulls: false),
      {'fill-color': '#fff'},
    );
  });
  test('Removed layers and style failures do not interrupt the map', () async {
    final paints = <String>[];
    await applyHomeMapPalette(
      getLayerIds: () async => [
        'water',
        'water-missing',
        'road-label',
        'landuse-park',
      ],
      getProperties: (id) async {
        if (id == 'water-missing') throw StateError('style replaced');
        return {'type': 'fill'};
      },
      setPaint: (id, _) async => paints.add(id),
    );
    expect(paints, ['water', 'landuse-park']);
    await applyHomeMapPalette(
      getLayerIds: () async => throw StateError('offline'),
      getProperties: (_) async => null,
      setPaint: (_, _) async => fail('not reached'),
    );
  });
}
