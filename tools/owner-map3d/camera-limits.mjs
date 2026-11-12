import { Vector3 } from 'three';
import { cameraPose } from './scene-framing.mjs';

// Bounds follow the visible floor/building, including portrait camera fitting.
export function cameraLimits(frame, aspect, fov = 42, flat = false) {
  const pose = cameraPose(frame, aspect, fov, flat);
  const fitDistance = new Vector3(...pose.position).distanceTo(new Vector3(...pose.target));
  return {
    center: [frame.cx, frame.midY, -frame.cy],
    minDistance: Math.max(2, Math.min(frame.reach * 0.04, 6)),
    maxDistance: fitDistance * 1.35,
    maxTargetRadius: Math.hypot(frame.maxX-frame.minX,frame.maxY-frame.minY,frame.topY-frame.bottom) * 0.65,
  };
}
