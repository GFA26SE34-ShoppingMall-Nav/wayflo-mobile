import { escalatorRide } from './escalator-ride.mjs';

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
    const rideType = transitions
      ? transitions.find(ride => ride.afterLeg === last?.index &&
        ride.fromFloorId === last.model.floorId && ride.toFloorId === leg.floorId)?.type
      : rides[index - 1];
    if (last && last.model !== model && rideType === 'escalator' && leg.points.length > 0) {
      const ride = escalatorRide(last.model.spaces, last.point, model.spaces, leg.points[0]);
      if (ride) {
        add([ride[0][0], height(last.model), -ride[0][1]]);
        add([ride[1][0], height(model), -ride[1][1]]);
      }
    }
    for (const [x, y] of displayPoints ? displayPoints(leg.points, model) : leg.points) {
      add([x, height(model), -y]);
    }
    if (leg.points.length > 0) last = { model, index, point: leg.points[leg.points.length - 1] };
  });
  return path;
}
