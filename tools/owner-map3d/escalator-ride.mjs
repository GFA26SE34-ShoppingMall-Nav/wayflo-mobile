const RIDE_REACH_M = 2.5;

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

// Only extend a walking line when both ends of the escalator are identifiable.
export function escalatorEntrance(from, entry, to, exit) {
  const start = landingNear(from, entry, 'board');
  return start && landingNear(to, exit, 'arrive') ? start : null;
}
