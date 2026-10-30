import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/core/location/native_map_rendering.dart';

void main() {
  test('outdoor map uses TextureView backing before native view creation', () {
    final previous = MapLibreMap.useHybridComposition;
    addTearDown(() => MapLibreMap.useHybridComposition = previous);
    MapLibreMap.useHybridComposition = false;
    configureNativeMapRendering();
    expect(MapLibreMap.useHybridComposition, isTrue);
    configureNativeMapRendering();
    expect(MapLibreMap.useHybridComposition, isTrue);
  });
}
