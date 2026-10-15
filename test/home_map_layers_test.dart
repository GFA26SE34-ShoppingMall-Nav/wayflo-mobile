import 'package:flutter_test/flutter_test.dart';
import 'package:wayflo_mobile/features/home/presentation/home_map_layers.dart';

void main() {
  test('Hide base POIs without hiding roads or WayFlo markers', () async {
    final hidden = <String>[];
    await hideHomeBasePoiLayers(
      getLayerIds: () async => [
        'poi-scalerank-1',
        'poi-park-scalerank-4',
        'poi-airport',
        'poi-railway',
        'poi-tree',
        'road-label',
        'place-city1',
        'building',
        'wayflo-building-pin',
        'wayflo-route',
        'symbols',
      ],
      setVisibility: (id, visible) async {
        expect(visible, isFalse);
        hidden.add(id);
      },
    );
    expect(hidden, [
      'poi-scalerank-1',
      'poi-park-scalerank-4',
      'poi-airport',
      'poi-railway',
      'poi-tree',
    ]);
    expect(isHomeBasePoiLayer('my-poi-selection'), isFalse);
  });

  test('Reapply on style reload and tolerate a removed layer', () async {
    final hidden = <String>[];
    Future<void> apply() => hideHomeBasePoiLayers(
      getLayerIds: () async => ['poi-old', 'poi-scalerank-2'],
      setVisibility: (id, visible) async {
        if (id == 'poi-old') throw StateError('layer removed');
        hidden.add(id);
      },
    );
    await apply();
    await apply();
    expect(hidden, ['poi-scalerank-2', 'poi-scalerank-2']);
  });

  test('Style lookup failure does not interrupt map lifecycle', () async {
    await hideHomeBasePoiLayers(
      getLayerIds: () async => throw StateError('map disposed'),
      setVisibility: (_, visible) async => fail('must not be called'),
    );
  });
}
