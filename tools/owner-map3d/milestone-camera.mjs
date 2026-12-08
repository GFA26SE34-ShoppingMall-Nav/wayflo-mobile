import { Vector3 } from "three";

export const milestonePersonHeight = 1.75;
export const milestoneLabelY = 2.35;
const lookAheadMetres = 10;
// Kiosk close-up places its camera up to 12 m back and 7.5 m up.
const closeupLift = 7.5 / 12;
const closeupDistance = Math.hypot(12, 7.5);
const labelHalfWidth = 0.6;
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

/**
 * @param {{ at: number[], elevation: number, points: number[][], direction: number[] | null, aspect: number, fov: number,
 *   blocked?: (eye: Vector3, point: Vector3) => boolean }} options
 */
export function milestoneCameraPose({ at, elevation, points, direction, aspect, fov, blocked }) {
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
  const tanY = Math.tan(fov * Math.PI / 360) * 0.76;
  const tanX = tanY * Math.max(aspect, 0.15);
  const pose = (turn, lift) => {
    const cos = Math.cos(turn), sin = Math.sin(turn);
    const offset = new Vector3(-(dx * cos - dy * sin), lift, dx * sin + dy * cos).normalize();
    const right = new Vector3(0, 1, 0).cross(offset).normalize();
    const up = offset.clone().cross(right);
    let distance = closeupDistance;
    for (const point of [foot, label, ...samples]) {
      const relative = point.clone().sub(target);
      distance = Math.max(distance, relative.dot(offset) + Math.max(
        (Math.abs(relative.dot(right)) + 0.5) / tanX,
        (Math.abs(relative.dot(up)) + 0.25) / tanY,
      ));
    }
    return { target, offset: offset.multiplyScalar(distance) };
  };
  const first = pose(0, closeupLift);
  if (!blocked) return first;
  // Behind the visitor first; when walls hide them (a doorway of a small
  // shop), swing around and look down more steeply until they can be seen.
  // The person and their "Mốc N" label above them.
  const body = [
    foot.clone().add(new Vector3(0, 1, 0)),
    foot.clone().add(new Vector3(0, milestonePersonHeight, 0)),
    foot.clone().add(new Vector3(0, milestoneLabelY, 0)),
  ];
  const ahead = samples.slice(1, 3);
  let best = first, bestScore = Infinity;
  for (const [turn, lift] of cameraCandidates) {
    const candidate = turn === 0 && lift === closeupLift ? first : pose(turn * Math.PI / 180, lift);
    const eye = candidate.target.clone().add(candidate.offset);
    // The label faces the camera and is about 1.2 m wide: check both ends.
    const across = new Vector3(0, 1, 0).cross(candidate.offset).normalize().multiplyScalar(labelHalfWidth);
    const label = body[2];
    const seen = [...body, label.clone().add(across), label.clone().sub(across)];
    const score = (seen.some(point => blocked(eye, point)) ? 2 : 0) +
      (ahead.some(point => blocked(eye, point)) ? 1 : 0);
    if (score < bestScore) {
      best = candidate;
      bestScore = score;
    }
    if (score === 0) break;
  }
  return best;
}

// [degrees turned away from straight behind, camera height per metre back].
const cameraCandidates = [
  [0, closeupLift], [45, closeupLift], [-45, closeupLift], [0, 1.05],
  [45, 1.05], [-45, 1.05], [0, 1.9], [45, 1.9], [-45, 1.9],
  [90, 1.05], [-90, 1.05], [90, 1.9], [-90, 1.9],
  [135, 1.05], [-135, 1.05], [180, 1.05], [135, 1.9], [-135, 1.9], [180, 1.9],
  [0, 4], [90, 4], [-90, 4], [180, 4],
];
