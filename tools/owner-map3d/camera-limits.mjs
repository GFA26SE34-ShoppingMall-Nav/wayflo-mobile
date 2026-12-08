import { Vector3 } from 'three';
import { cameraPose } from './scene-framing.mjs';

// Allow a near-horizontal side view, with a small margin above the horizon.
export const maxMapPolarAngle = 87 * Math.PI / 180;

// Bounds follow the visible floor/building, including portrait camera fitting.
export function cameraLimits(frame, aspect, fov = 42, flat = false) {
  const distance = (pose) => new Vector3(...pose.position).distanceTo(new Vector3(...pose.target));
  // A building of several floors may also be fitted from the low route overview.
  const severalFloors = frame.topY - frame.bottom >= 5;
  const fitDistance = Math.max(distance(cameraPose(frame, aspect, fov, flat)),
    severalFloors && !flat ? distance(cameraPose({ ...frame, routeFloors: 2 }, aspect, fov, flat)) : 0);
  return {
    center: [frame.cx, frame.midY, -frame.cy],
    // A building-scaled minimum stopped zoom several metres before details.
    minDistance: 0.3,
    // Allow a little room beyond fit-to-building, without shrinking it into
    // a small island on the canvas. OrbitControls clamps dolly continuously.
    maxDistance: fitDistance * 1.08,
    maxTargetRadius: Math.hypot(frame.maxX-frame.minX,frame.maxY-frame.minY,frame.topY-frame.bottom) * 0.65,
  };
}
