export const angleDelta = (from, to) => Math.atan2(Math.sin(to - from), Math.cos(to - from));
// SVG flips the backend's north-positive Y. Turn the outgoing segment upward.
export function routeHeading(points) {
  const first = points?.[0];
  if (!first) return null;
  const next = points.find(p => Math.hypot(p[0] - first[0], p[1] - first[1]) > .001);
  return next ? -Math.PI / 2 - Math.atan2(-(next[1] - first[1]), next[0] - first[0]) : null;
}
export function unrotate(dx, dy, angle) {
  return [dx * Math.cos(angle) + dy * Math.sin(angle), -dx * Math.sin(angle) + dy * Math.cos(angle)];
}
