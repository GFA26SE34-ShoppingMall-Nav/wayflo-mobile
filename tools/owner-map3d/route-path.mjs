import { escalatorRide } from './escalator-ride.mjs';

// Thang bộ vẫn nối xéo giữa hai chặng; thang máy (và lần đổi tầng không rõ loại) đi thẳng đứng như Kiosk.
const SLOPED_RIDES = new Set(['stairs', 'stair']);

export function routePath(models, legs, spread = 1, rides = [], displayPoints, transitions) {
  const path = [];
  const height = (model) => model.elevation * Math.max(1, spread) + 0.9;
  const add = (point) => {
    const previous = path.at(-1);
    if (!previous || Math.hypot(...point.map((v, i) => v - previous[i])) > 1e-6) path.push(point);
  };
  let last = null;
  legs.forEach((leg, index) => {
    const model = models.find((m) => m.floorId === leg.floorId);
    if (!model) return;
    const rideType = (transitions
      ? transitions.find(ride => ride.afterLeg === last?.index &&
        ride.fromFloorId === last.model.floorId && ride.toFloorId === leg.floorId)?.type
      : rides[index - 1])?.toLowerCase();
    if (last && last.model !== model && leg.points.length > 0) {
      const ride = rideType === 'escalator'
        ? escalatorRide(last.model.spaces, last.point, model.spaces, leg.points[0])
        : null;
      if (ride) {
        add([ride[0][0], height(last.model), -ride[0][1]]);
        add([ride[1][0], height(model), -ride[1][1]]);
      } else if (rideType !== 'escalator' && !SLOPED_RIDES.has(rideType) && path.length > 0) {
        // Kiosk (BuildingView3D tourPath): thang máy đứng tại điểm cuối chặng trước rồi mới nối sang đầu chặng sau,
        // nên hai điểm BE lệch nhau không thành một nét xéo xuyên sàn.
        const [x, , z] = path.at(-1);
        add([x, height(model), z]);
      }
    }
    for (const [x, y] of displayPoints ? displayPoints(leg.points, model) : leg.points) {
      add([x, height(model), -y]);
    }
    if (leg.points.length > 0) last = { model, index, point: leg.points[leg.points.length - 1] };
  });
  return path;
}
