import { useEffect } from 'react';
import { useThree } from '@react-three/fiber';
import { cameraPose } from './scene-framing.mjs';

export function SceneFitRig({ frame, flat = false }: { frame: any; flat?: boolean }) {
  const { camera, controls, size, invalidate } = useThree();
  const { minX, minY, maxX, maxY, bottom, topY, cx, cy, midY, reach } = frame;
  useEffect(() => {
    const orbit = controls as any;
    if (!orbit?.target) return;
    const pose = cameraPose({ minX, minY, maxX, maxY, bottom, topY, cx, cy, midY, reach },
      size.width / Math.max(size.height, 1), (camera as any).fov ?? 42, flat);
    orbit.target.fromArray(pose.target);
    camera.position.fromArray(pose.position);
    camera.lookAt(orbit.target);
    orbit.update();
    invalidate();
  }, [camera, controls, size.width, size.height, minX, minY, maxX, maxY,
    bottom, topY, cx, cy, midY, reach, invalidate, flat]);
  return null;
}
