import 'package:flutter_test/flutter_test.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:wayflo_mobile/core/location/native_map_rendering.dart';

void main() {
  test('maps use the lower-cost GLSurfaceView backing before creation', () {
    final previous = MapLibreMap.useHybridComposition;
    addTearDown(() => MapLibreMap.useHybridComposition = previous);
    MapLibreMap.useHybridComposition = false;
    configureNativeMapRendering();
    expect(MapLibreMap.useHybridComposition, isFalse);
    configureNativeMapRendering();
    expect(MapLibreMap.useHybridComposition, isFalse);
  });
}
