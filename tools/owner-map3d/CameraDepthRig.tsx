import { useFrame } from '@react-three/fiber';
import { cameraDepthRange } from './camera-depth.mjs';
import { sceneFrame } from './scene-framing.mjs';

export function CameraDepthRig({ frame }: { frame: ReturnType<typeof sceneFrame> }) {
  useFrame(({ camera, controls }) => {
    const target = (controls as any)?.target;
    if (!target) return;
    const range = cameraDepthRange(camera.position, camera.position.distanceTo(target), frame);
    const lens = camera as any;
    if (Math.abs(lens.near-range.near) > range.near*.01 || Math.abs(lens.far-range.far) > 1) {
      lens.near = range.near; lens.far = range.far;
      lens.updateProjectionMatrix();
    }
  }, -0.5);
  return null;
}
