import { Curve, TubeGeometry, Vector3 } from 'three';

/** @param {[number, number, number][]} source */
export function createRouteTrail(source) {
  /** @type {[number, number, number][]} */
  const points = [];
  const lengths = [];
  let total = 0;
  for (const point of source) {
    const previous = points.at(-1);
    if (previous) {
      const length = Math.hypot(point[0] - previous[0], point[1] - previous[1], point[2] - previous[2]);
      if (length <= 0.001) continue;
      total += length;
    }
    points.push(point);
    lengths.push(total);
  }
  return points.length > 1 ? { points, lengths, total } : null;
}

/** @param {NonNullable<ReturnType<typeof createRouteTrail>>} trail */
export function routePointAt({ points, lengths, total }, distance, result = new Vector3()) {
  if (distance <= 0) return result.set(...points[0]);
  if (distance >= total) return result.set(...points.at(-1));
  const end = lengths.findIndex(length => length >= distance);
  const [x, y, z] = points[end - 1];
  const [nextX, nextY, nextZ] = points[end];
  const fraction = (distance - lengths[end - 1]) / (lengths[end] - lengths[end - 1]);
  return result.set(x + (nextX - x) * fraction, y + (nextY - y) * fraction, z + (nextZ - z) * fraction);
}

// TubeGeometry samples at equally spaced parameters. Map those parameters to
// exactly one ring per display point so a narrow turn or landing is retained.
class RouteCurve extends Curve {
  constructor(points) {
    super();
    this.vertices = points.map(point => new Vector3(...point));
  }

  getPoint(t, target = new Vector3()) {
    const position = t * (this.vertices.length - 1);
    const i = Math.min(Math.floor(position), this.vertices.length - 2);
    return target.lerpVectors(this.vertices[i], this.vertices[i + 1], position - i);
  }

  getPointAt(t, target) {
    return this.getPoint(t, target);
  }

  getTangentAt(t, target = new Vector3()) {
    const last = this.vertices.length - 1;
    const i = Math.round(t * last);
    const vertex = this.vertices[i];
    const next = this.vertices[Math.min(i + 1, last)].clone().sub(vertex).normalize();
    target.subVectors(vertex, this.vertices[Math.max(0, i - 1)]).normalize().add(next);
    return target.lengthSq() < 1e-6 ? target.copy(next) : target.normalize();
  }
}

/** @param {NonNullable<ReturnType<typeof createRouteTrail>>} trail */
export function routeStrokeGeometry({ points, lengths, total }) {
  const radialSegments = 8;
  const geometry = new TubeGeometry(new RouteCurve(points), points.length - 1, 1, radialSegments, false);
  const uv = geometry.getAttribute('uv');
  lengths.forEach((distance, index) => {
    for (let side = 0; side <= radialSegments; side++) {
      uv.setX(index * (radialSegments + 1) + side, distance / total);
    }
  });
  return geometry;
}
