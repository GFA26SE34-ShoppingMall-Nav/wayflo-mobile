import { Vector3 } from 'three';

// Presentation only: expose each floor without changing routing coordinates.
export function mobileFloorSpread(models) {
  if (models.length < 2) return 1;
  const levels = [...models].sort((a, b) => a.elevation - b.elevation);
  const gaps = levels.slice(1).map((m, i) => m.elevation - levels[i].elevation).filter((gap) => gap > 0);
  if (!gaps.length) return 1;
  const reach = Math.max(...models.map((m) => Math.max(m.bounds[2] - m.bounds[0], m.bounds[3] - m.bounds[1])));
  const readableGap = Math.min(24, Math.max(10, reach * 0.12));
  return Math.max(1, readableGap / Math.min(...gaps));
}

export function sceneFrame(models, spread = 1) {
  const factor = Math.max(spread, 1);
  const boxes = models.length ? models : [{ bounds: [0, 0, 10, 10], elevation: 0 }];
  const minX = Math.min(...boxes.map((m) => m.bounds[0]));
  const minY = Math.min(...boxes.map((m) => m.bounds[1]));
  const maxX = Math.max(...boxes.map((m) => m.bounds[2]));
  const maxY = Math.max(...boxes.map((m) => m.bounds[3]));
  // A single upper floor must be centred at its own elevation, not at ground.
  const bottom = Math.min(...boxes.map((m) => m.elevation)) * factor - 0.85;
  const topY = Math.max(...boxes.map((m) => m.elevation)) * factor + 3;
  return { minX, minY, maxX, maxY, bottom, topY,
    cx: (minX + maxX) / 2, cy: (minY + maxY) / 2,
    midY: (bottom + topY) / 2,
    reach: Math.max(maxX - minX, maxY - minY, 10) };
}

export function cameraPose(frame, aspect, fov = 42, flat = false) {
  const target = new Vector3(frame.cx, frame.midY, -frame.cy);
  const singleFloor = frame.topY - frame.bottom < 5;
  const direction = (flat ? new Vector3(0, 1, 0.001)
    : singleFloor ? new Vector3(.15, 1, .35)
    : new Vector3(0.55, 0.95, 0.85)).normalize();
  const right = new Vector3(0, 1, 0).cross(direction).normalize();
  const up = direction.clone().cross(right).normalize();
  const tanY = Math.tan(fov * Math.PI / 360) * (singleFloor && !flat ? .98 : .92);
  const tanX = tanY * Math.max(aspect, 0.15) * (singleFloor && !flat ? .98 : .94);
  let distance = 10;
  for (const x of [frame.minX, frame.maxX]) {
    for (const y of [frame.bottom, frame.topY]) {
      for (const z of [-frame.maxY, -frame.minY]) {
        const offset = new Vector3(x, y, z).sub(target);
        distance = Math.max(distance, offset.dot(direction) + Math.max(
          Math.abs(offset.dot(right)) / tanX, Math.abs(offset.dot(up)) / tanY,
        ));
      }
    }
  }
  return { target: target.toArray(), position: target.addScaledVector(direction, distance).toArray() };
}
