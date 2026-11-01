import 'package:maplibre_gl/maplibre_gl.dart';

/// Configure before creating any maps. MapLibre's historical flag selects a
/// TextureView, avoiding SurfaceView's Virtual Display resize/dispose race.
/// This is not a switch to Flutter's actual Hybrid Composition mode.
void configureNativeMapRendering() {
  MapLibreMap.useHybridComposition = true;
}
