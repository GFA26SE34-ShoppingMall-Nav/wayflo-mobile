import 'package:maplibre_gl/maplibre_gl.dart';

/// Configure before creating any maps.
///
/// Keep MapLibre on its default GLSurfaceView path. It is the lowest-cost
/// Android renderer and avoids the continuous TextureView acquire-fence spam
/// seen on some vendor GPUs. Flutter overlays are still hosted through the
/// plugin's platform-view container.
void configureNativeMapRendering() {
  MapLibreMap.useHybridComposition = false;
}
