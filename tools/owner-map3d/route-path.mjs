import { alignedEscalatorStop, directedEscalatorRide, escalatorRide } from './escalator-ride.mjs';
import { routeTriangleClear } from './rounded-route.mjs';

// Thang bộ vẫn nối xéo giữa hai chặng; thang máy (và lần đổi tầng không rõ loại) đi thẳng đứng như Kiosk.
const SLOPED_RIDES = new Set(['stairs', 'stair']);

function alignWalk(points, model, arriving, leaving) {
  if (!arriving && !leaving) return points;
  const walk = points.filter(([x, y], i) => i === 0 || x !== points[i - 1][0] || y !== points[i - 1][1]);
  if (walk.length < 2) return walk;
  const isClear = (start, corner, end) => routeTriangleClear(model, start, corner, end);
  if (arriving) walk[0] = alignedEscalatorStop(walk[0], walk[1], arriving[1], arriving[0], isClear);
  const last = walk.length - 1;
  if (leaving) walk[last] = alignedEscalatorStop(walk[last], walk[last - 1], leaving[0], leaving[1], isClear);
  // Round any real turn on the landing's own floor before joining the slope.
  if (arriving) walk.unshift(arriving[1]);
  if (leaving) walk.push(leaving[0]);
  return walk;
}

export function routePath(models, legs, spread = 1, rides = [], displayPoints, transitions) {
  const walks = legs.flatMap((leg, index) => {
    const model = models.find(m => m.floorId === leg.floorId);
    return model && leg.points.length ? [{ model, index, points: leg.points }] : [];
  });
  const connections = walks.map(({model, index, points}, i) => {
    const last = walks[i - 1];
    if (!last || last.model === model) return null;
    const type = (transitions
      ? transitions.find(ride => ride.afterLeg === last.index &&
        ride.fromFloorId === last.model.floorId && ride.toFloorId === model.floorId)?.type
      : rides[index - 1])?.toLowerCase();
    if (type !== 'escalator') return { type };
    const from = last.model.spaces, entry = last.points.at(-1), exit = points[0];
    const directed = directedEscalatorRide(from, entry, model.spaces, exit);
    return { type, directed, landings: directed ?? escalatorRide(from, entry, model.spaces, exit) };
  });
  const path = [];
  const height = (model) => model.elevation * Math.max(1, spread) + 0.9;
  const add = (point) => {
    const previous = path.at(-1);
    if (!previous || Math.hypot(...point.map((v, i) => v - previous[i])) > 1e-6) path.push(point);
  };
  walks.forEach(({ model, points }, i) => {
    const connection = connections[i];
    if (connection) {
      const { type, landings } = connection;
      if (landings) {
        add([landings[0][0], height(walks[i - 1].model), -landings[0][1]]);
        add([landings[1][0], height(model), -landings[1][1]]);
      } else if (type !== 'escalator' && !SLOPED_RIDES.has(type) && path.length > 0) {
        // Kiosk (BuildingView3D tourPath): thang máy đứng tại điểm cuối chặng trước rồi mới nối sang đầu chặng sau,
        // nên hai điểm BE lệch nhau không thành một nét xéo xuyên sàn.
        const [x, , z] = path.at(-1);
        add([x, height(model), z]);
      }
    }
    const walk = alignWalk(points, model, connection?.directed, connections[i + 1]?.directed);
    for (const [x, y] of displayPoints ? displayPoints(walk, model) : walk) {
      add([x, height(model), -y]);
    }
  });
  return path;
}
