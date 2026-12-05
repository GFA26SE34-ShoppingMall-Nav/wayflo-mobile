// Kiosk person model faces -Y in map coordinates; preserve API segment direction.
export function routePersonAngle(points = []) {
  const first = points?.[0];
  if (!first || !first.every(Number.isFinite)) return 0;
  const next = points.find(p => p.every(Number.isFinite) && Math.hypot(p[0] - first[0], p[1] - first[1]) > .001);
  return next ? Math.atan2(next[1] - first[1], next[0] - first[0]) + Math.PI / 2 : 0;
}
