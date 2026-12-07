import { Vector3 } from 'three';
import { cameraPose } from './scene-framing.mjs';

// Allow a near-horizontal side view, with a small margin above the horizon.
export const maxMapPolarAngle = 87 * Math.PI / 180;

// Bounds follow the visible floor/building, including portrait camera fitting.
export function cameraLimits(frame, aspect, fov = 42, flat = false) {
  const pose = cameraPose(frame, aspect, fov, flat);
  const fitDistance = new Vector3(...pose.position).distanceTo(new Vector3(...pose.target));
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
