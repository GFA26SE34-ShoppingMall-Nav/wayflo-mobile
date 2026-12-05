const RIDE_REACH_M = 2.5;

function landingNear(spaces, point) {
  let best = null;
  let gap = RIDE_REACH_M;
  for (const space of spaces ?? []) {
    const at = space.landing?.at;
    if (space.spaceType !== 'escalator' || !at) continue;
    const distance = Math.hypot(at[0] - point[0], at[1] - point[1]);
    if (distance <= gap) {
      gap = distance;
      best = [at[0], at[1]];
    }
  }
  return best;
}

export function escalatorRide(from, entry, to, exit) {
  const start = landingNear(from, entry);
  const end = landingNear(to, exit);
  return start && end ? [start, end] : null;
}
