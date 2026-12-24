const RIDE_REACH_M = 2.5;
const MAX_ALIGNMENT_M = 0.45;

function landingNear(spaces, point, role) {
  /** @type {[number, number] | null} */
  let best = null;
  let gap = RIDE_REACH_M;
  let secondGap = Infinity;
  for (const space of spaces ?? []) {
    const at = space.landing?.at;
    if (space.spaceType !== 'escalator' || !at) continue;
    const landingRole = space.landing.role;
    if (role && (landingRole === 'board' || landingRole === 'arrive') && landingRole !== role) continue;
    const distance = Math.hypot(at[0] - point[0], at[1] - point[1]);
    if (distance <= gap) {
      if (best && (best[0] !== at[0] || best[1] !== at[1])) secondGap = gap;
      gap = distance;
      best = [at[0], at[1]];
    } else if (distance <= RIDE_REACH_M) {
      secondGap = Math.min(secondGap, distance);
    }
  }
  return role && secondGap - gap < 0.1 ? null : best;
}

export function escalatorRide(from, entry, to, exit) {
  const start = landingNear(from, entry);
  const end = landingNear(to, exit);
  return start && end ? [start, end] : null;
}

// Only adjust a walking line when both ends of the escalator are identifiable.
export function directedEscalatorRide(from, entry, to, exit) {
  const start = landingNear(from, entry, 'board');
  const end = landingNear(to, exit, 'arrive');
  return start && end ? [start, end] : null;
}

export function escalatorEntrance(from, entry, to, exit) {
  return directedEscalatorRide(from, entry, to, exit)?.[0] ?? null;
}

/** Align only a slight sideways offset where a walking leg meets the open end. */
export function alignedEscalatorStop(stop, neighbor, landing, otherLanding, isClear) {
  const dx = landing[0] - otherLanding[0];
  const dy = landing[1] - otherLanding[1];
  const run = Math.hypot(dx, dy);
  if (!neighbor || run < 1) return stop;
  const ux = dx / run, uy = dy / run;
  const along = (point) => (point[0] - landing[0]) * ux + (point[1] - landing[1]) * uy;
  const distance = along(stop);
  if (distance < -MAX_ALIGNMENT_M || distance > RIDE_REACH_M || along(neighbor) < 0) return stop;
  const outside = Math.max(distance, 0);
  const aligned = [landing[0] + ux * outside, landing[1] + uy * outside];
  const shift = Math.hypot(aligned[0] - stop[0], aligned[1] - stop[1]);
  if (shift > MAX_ALIGNMENT_M || shift < 1e-6 || !isClear(neighbor, stop, aligned)) return stop;
  return aligned;
}
