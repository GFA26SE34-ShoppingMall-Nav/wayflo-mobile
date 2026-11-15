import 'package:maplibre_gl/maplibre_gl.dart';

// Keep touch-driven camera motion at the usual 60 Hz display cadence without
// asking 90/120 Hz devices to render extra native map frames.
const nativeMapMaximumFps = 60;

/// Configure before creating any maps.
///
/// Keep MapLibre on its default GLSurfaceView path. It is the lowest-cost
/// Android renderer and avoids the continuous TextureView acquire-fence spam
/// seen on some vendor GPUs. Flutter overlays are still hosted through the
/// plugin's platform-view container.
void configureNativeMapRendering() {
  MapLibreMap.useHybridComposition = false;
}
