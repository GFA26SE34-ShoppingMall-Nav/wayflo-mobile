import { Vector3 } from "three";

export const milestonePersonHeight = 1.75;
export const milestoneLabelY = 2.35;
const lookAheadMetres = 5;
const minSegment = 0.04;

function segmentDirection(points = []) {
  for (let i = 1; i < points.length; i++) {
    const dx = points[i][0] - points[i - 1][0];
    const dy = points[i][1] - points[i - 1][1];
    const length = Math.hypot(dx, dy);
    if (length > minSegment) return [dx / length, dy / length];
  }
  return null;
}

export function milestoneDirection(at, stepPoints, legs, floorId) {
  const outgoing = segmentDirection(stepPoints);
  if (outgoing) return outgoing;
  // At a lift or destination, keep facing the way the visitor just arrived.
  // A previous leg on another floor must never tell this marker where to face.
  for (const leg of [...legs].reverse()) {
    const end = leg.points.at(-1);
    if (leg.floorId !== floorId || !end || Math.hypot(end[0] - at[0], end[1] - at[1]) > minSegment) continue;
    const back = segmentDirection([...leg.points].reverse());
    if (back) return [-back[0], -back[1]];
  }
  return null;
}

function nearbyRoute(points) {
  if (!points.length) return [];
  const nearby = [points[0]];
  let remaining = lookAheadMetres;
  for (let i = 1; i < points.length && remaining > 0; i++) {
    const [x, y] = points[i - 1];
    const [dx, dy] = [points[i][0] - x, points[i][1] - y];
    const distance = Math.hypot(dx, dy);
    if (distance <= minSegment) continue;
    const fraction = Math.min(1, remaining / distance);
    nearby.push([x + dx * fraction, y + dy * fraction]);
    remaining -= distance;
  }
  return nearby;
}

export function milestoneCameraPose({ at, elevation, points, direction, aspect, fov }) {
  const foot = new Vector3(at[0], elevation, -at[1]);
  const samples = nearbyRoute(points).map(([x, y]) => new Vector3(x, elevation + 0.95, -y));
  const label = foot.clone().add(new Vector3(0, milestoneLabelY + 0.25, 0));
  const target = foot.clone().add(new Vector3(0, milestonePersonHeight * 0.55, 0));
  // The map viewport is already above the Flutter panel. Centre between the
  // person and the visible part of this step, rather than pushing past a turn.
  if (samples.length) {
    const footprint = [foot, ...samples];
    target.x = (Math.min(...footprint.map(p => p.x)) + Math.max(...footprint.map(p => p.x))) / 2;
    target.z = (Math.min(...footprint.map(p => p.z)) + Math.max(...footprint.map(p => p.z))) / 2;
  }
  const [dx, dy] = direction ?? [0, 1];
  const offset = new Vector3(-dx, 1.05, dy).normalize();
  const right = new Vector3(0, 1, 0).cross(offset).normalize();
  const up = offset.clone().cross(right);
  const tanY = Math.tan(fov * Math.PI / 360) * 0.76;
  const tanX = tanY * Math.max(aspect, 0.15);
  let distance = 5;
  for (const point of [foot, label, ...samples]) {
    const relative = point.clone().sub(target);
    distance = Math.max(distance, relative.dot(offset) + Math.max(
      (Math.abs(relative.dot(right)) + 0.5) / tanX,
      (Math.abs(relative.dot(up)) + 0.25) / tanY,
    ));
  }
  return { target, offset: offset.multiplyScalar(distance) };
}
