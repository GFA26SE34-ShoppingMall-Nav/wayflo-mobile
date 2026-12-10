import { useEffect } from 'react';
import { useThree } from '@react-three/fiber';
import { cameraPose, sceneFrame } from './scene-framing.mjs';

export function SceneFitRig({ frame, flat = false, nonce, paused = false }: { frame: ReturnType<typeof sceneFrame>; flat?: boolean; nonce?: string; paused?: boolean }) {
  const { camera, controls, size, invalidate } = useThree();
  const { minX, minY, maxX, maxY, bottom, topY, cx, cy, midY, reach, routeFloors } =
    frame as ReturnType<typeof sceneFrame> & { routeFloors?: number };
  useEffect(() => {
    const orbit = controls as any;
    if (!orbit?.target || paused) return;
    const pose = cameraPose({ minX, minY, maxX, maxY, bottom, topY, cx, cy, midY, reach, routeFloors },
      size.width / Math.max(size.height, 1), (camera as any).fov ?? 42, flat);
    orbit.target.fromArray(pose.target);
    camera.position.fromArray(pose.position);
    camera.lookAt(orbit.target);
    orbit.update();
    invalidate();
  }, [camera, controls, size.width, size.height, minX, minY, maxX, maxY,
    bottom, topY, cx, cy, midY, reach, routeFloors, invalidate, flat, nonce, paused]);
  return null;
}
