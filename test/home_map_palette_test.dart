import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/home/presentation/home_map_palette.dart';

void main() {
  test(
    'Home keeps Goong provider colors instead of applying a custom palette',
    () {
      final source = File(
        'lib/features/home/presentation/pages/home_page.dart',
      ).readAsStringSync();
      expect(source, contains('styleString: GoongConfig.mapStyleUrl'));
      expect(source, isNot(contains('applyHomeMapPalette(')));
      expect(
        source,
        isNot(
          contains(
            "import 'package:wayflo_mobile/features/home/presentation/home_map_palette.dart'",
          ),
        ),
      );
      expect(source, contains('_renderBuildingMarkers()'));
      expect(source, contains('_drawRoute(route)'));
    },
  );
  test(
    'All map choices change actual colors and preserve route/label layers',
    () {
      expect(
        HomeMapTheme.values
            .map(
              (t) => homeBaseMapPaint('water', 'fill', theme: t)['fill-color'],
            )
            .toSet(),
        hasLength(3),
      );
      for (final theme in HomeMapTheme.values) {
        expect(homeBaseMapPaint('wayflo-route', 'line', theme: theme), isEmpty);
        expect(homeBaseMapPaint('road-label', 'symbol', theme: theme), isEmpty);
      }
    },
  );
  test(
    'Selected palette is applied and can be reset to standard without reloading style',
    () async {
      final water = <Object?>[];
      for (final theme in [
        HomeMapTheme.colorful,
        HomeMapTheme.minimal,
        HomeMapTheme.standard,
      ]) {
        await applyHomeMapPalette(
          theme: theme,
          getLayerIds: () async => ['water', 'wayflo-route'],
          getProperties: (_) async => {'type': 'fill'},
          setPaint: (id, p) async {
            expect(id, 'water');
            water.add(p.paint['fill-color']);
          },
        );
      }
      expect(water, ['#60C9F2', '#D7DEE5', '#B9DEF5']);
    },
  );
  test(
    'Quiet Apple-inspired land, sea and sage parks preserve navigation and labels',
    () {
      expect(homeBaseMapPaint('background', 'background'), {
        'background-color': '#F7F8FA',
      });
      expect(homeBaseMapPaint('water', 'fill'), {'fill-color': '#B9DEF5'});
      expect(homeBaseMapPaint('water-shadow', 'fill'), {
        'fill-color': '#B9DEF5',
      });
      expect(homeBaseMapPaint('landuse-park', 'fill'), {
        'fill-color': '#D8EBD8',
      });
      expect(homeBaseMapPaint('landuser-park', 'fill'), {
        'fill-color': '#D8EBD8',
      });
      expect(homeBaseMapPaint('landcover-grass', 'fill'), {
        'fill-color': '#D8EBD8',
      });
      expect(homeBaseMapPaint('landuse-residential', 'fill'), {
        'fill-color': '#F2F3F3',
      });
      expect(homeBaseMapPaint('building', 'fill'), {'fill-color': '#E8EBF0'});
      expect(homeBaseMapPaint('road-street', 'line'), {
        'line-color': '#FFFFFF',
      });
      expect(homeBaseMapPaint('road-street-case', 'line'), {
        'line-color': '#DDE1E6',
      });
      expect(homeBaseMapPaint('boundary-country', 'line'), {
        'line-color': '#B9C4CF',
        'line-opacity': .55,
      });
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
    },
  );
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
