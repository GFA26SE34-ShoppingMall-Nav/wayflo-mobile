import polygonClipping, { type MultiPolygon, type Polygon, type Ring } from "polygon-clipping";
import * as THREE from "three";
import { mergeGeometries } from "three/examples/jsm/utils/BufferGeometryUtils.js";
import type { Geometry, Space } from "@/lib/api/floor-maps";
import type { FloorModel } from "./useBuildingModels";

// Vỏ toà nhà khi nhìn từ ngoài: ghép mặt bằng các phòng, thân tường và cột của một tầng thành đường bao liền (thân tường
// lấp kín khe giữa các phòng), rồi dựng mái liền (khoét lỗ ở giếng trời) và vỏ kính mặt đứng theo vòng ngoài.

const OPEN_TYPES = new Set(["void", "atrium"]);
/** Lỗ nhỏ hơn mức này (m²) trong đường bao là khe hở giữa các phòng, lấp đi. */
const MIN_HOLE = 25; // giếng trời thật rộng hàng trăm m²; lỗ nhỏ hơn là khe giữa các phòng

const polygonsOf = (geometry: Geometry): Polygon[] =>
  geometry.type === "Polygon" ? [geometry.coordinates as Polygon] : geometry.type === "MultiPolygon" ? (geometry.coordinates as MultiPolygon) : [];

function ringArea(ring: Ring): number {
  let sum = 0;
  for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) sum += (ring[j][0] + ring[i][0]) * (ring[j][1] - ring[i][1]);
  return Math.abs(sum / 2);
}

/** Đường bao liền của tầng (không gồm giếng trời: chúng thành lỗ). Null khi không ghép được. */
export function footprintOf(model: FloorModel): MultiPolygon | null {
  const parts: Polygon[] = [
    ...model.spaces.filter((space) => !OPEN_TYPES.has(space.spaceType ?? "")).flatMap((space) => polygonsOf(space.geometry)),
    ...model.structure.solids.features.flatMap((feature) => polygonsOf(feature.geometry)),
    ...model.structure.columns.features.flatMap((feature) => polygonsOf(feature.geometry)),
  ];
  if (parts.length === 0) return null;
  try {
    const merged = polygonClipping.union(parts[0], ...parts.slice(1));
    // bỏ khe hở nhỏ giữa các phòng; giữ lỗ lớn (giếng trời)
    return merged
      .filter((polygon) => ringArea(polygon[0]) >= MIN_HOLE)
      .map((polygon) => [polygon[0], ...polygon.slice(1).filter((hole) => ringArea(hole) >= MIN_HOLE)]);
  } catch {
    return null;
  }
}

const toShape = (polygon: Polygon) => {
  const shape = new THREE.Shape(polygon[0].map(([x, y]) => new THREE.Vector2(x, y)));
  shape.holes = polygon.slice(1).map((hole) => new THREE.Path(hole.map(([x, y]) => new THREE.Vector2(x, y))));
  return shape;
};

/** Mái liền theo đường bao, dày `depth`, đáy ở `z0`. */
export function roofOf(footprint: MultiPolygon, z0: number, depth: number): THREE.BufferGeometry | null {
  const parts = footprint.map((polygon) => new THREE.ExtrudeGeometry(toShape(polygon), { depth, bevelEnabled: false }).translate(0, 0, z0));
  if (parts.length === 0) return null;
  const merged = parts.length === 1 ? parts[0] : mergeGeometries(parts);
  if (parts.length > 1) parts.forEach((part) => part.dispose());
  return merged;
}

/** Tấm phẳng đứng theo đoạn a→b, từ z0 tới z1, lệch ra ngoài `out` mét (pháp tuyến bên phải của vòng ngược chiều kim đồng hồ). */
function band(points: [number, number][], z0: number, z1: number, out: number): THREE.BufferGeometry {
  const positions: number[] = [];
  for (let i = 0; i < points.length; i++) {
    const [ax, ay] = points[i];
    const [bx, by] = points[(i + 1) % points.length];
    const length = Math.hypot(bx - ax, by - ay);
    if (length < 0.05) continue;
    const nx = ((by - ay) / length) * out;
    const ny = (-(bx - ax) / length) * out;
    const [x0, y0, x1, y1] = [ax + nx, ay + ny, bx + nx, by + ny];
    positions.push(x0, y0, z0, x1, y1, z0, x1, y1, z1, x0, y0, z0, x1, y1, z1, x0, y0, z1);
  }
  const geometry = new THREE.BufferGeometry();
  geometry.setAttribute("position", new THREE.Float32BufferAttribute(positions, 3));
  geometry.computeVertexNormals();
  return geometry;
}

/** Hướng vòng ngoài ngược chiều kim đồng hồ (để pháp tuyến bên phải chỉ ra ngoài). */
function counterClockwise(ring: Ring): [number, number][] {
  let sum = 0;
  for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) sum += (ring[j][0] - ring[i][0]) * (ring[j][1] + ring[i][1]);
  const points = ring.slice(0, ring.length > 1 && ring[0][0] === ring[ring.length - 1][0] && ring[0][1] === ring[ring.length - 1][1] ? -1 : undefined) as [number, number][];
  return sum < 0 ? [...points].reverse() : points;
}

/** Vỏ mặt đứng của một tầng cao `height`: kính, dải ốp ở mép sàn (che bản sàn) và đố kính đứng mỗi khoảng 3 m. */
export function facadeOf(footprint: MultiPolygon, height: number): { glass: THREE.BufferGeometry | null; frame: THREE.BufferGeometry | null } {
  const SPANDREL = 0.9;
  const glass: THREE.BufferGeometry[] = [];
  const frame: THREE.BufferGeometry[] = [];
  for (const polygon of footprint) {
    const ring = counterClockwise(polygon[0]);
    glass.push(band(ring, 0, height - SPANDREL, 0.12));
    frame.push(band(ring, height - SPANDREL, height, 0.14));
    // đố kính: thanh đứng tại các góc và chia đều mỗi cạnh dài thành khoảng ~3 m
    for (let i = 0; i < ring.length; i++) {
      const [ax, ay] = ring[i];
      const [bx, by] = ring[(i + 1) % ring.length];
      const length = Math.hypot(bx - ax, by - ay);
      if (length < 0.05) continue;
      const pieces = Math.max(1, Math.round(length / 3));
      const angle = Math.atan2(by - ay, bx - ax);
      const nx = ((by - ay) / length) * 0.16;
      const ny = (-(bx - ax) / length) * 0.16;
      for (let k = 0; k < pieces; k++) {
        const t = k / pieces;
        const mullion = new THREE.BoxGeometry(0.1, 0.1, height - SPANDREL);
        mullion.applyMatrix4(new THREE.Matrix4().compose(new THREE.Vector3(ax + (bx - ax) * t + nx, ay + (by - ay) * t + ny, (height - SPANDREL) / 2), new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 0, 1), angle), new THREE.Vector3(1, 1, 1)));
        frame.push(mullion.toNonIndexed());
        mullion.dispose();
      }
    }
  }
  const join = (parts: THREE.BufferGeometry[]) => {
    if (parts.length === 0) return null;
    const merged = mergeGeometries(parts.map((part) => (part.index ? part.toNonIndexed() : part)));
    parts.forEach((part) => part.dispose());
    return merged;
  };
  return { glass: join(glass), frame: join(frame) };
}

/** Điểm (x, y) có nằm trong phòng không. */
export function insideSpace(space: Space, x: number, y: number): boolean {
  return polygonsOf(space.geometry).some((polygon) => {
    const ring = polygon[0] ?? [];
    let hit = false;
    for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) {
      const [xi, yi] = ring[i];
      const [xj, yj] = ring[j];
      if (yi > y !== yj > y && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) hit = !hit;
    }
    return hit;
  });
}

/** Khoảng cách từ điểm tới cạnh gần nhất của phòng (m). */
export function distanceToEdge(space: Space, x: number, y: number): number {
  let best = Infinity;
  for (const polygon of polygonsOf(space.geometry)) {
    for (const ring of polygon) {
      for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) {
        const [ax, ay] = ring[j];
        const [bx, by] = ring[i];
        const dx = bx - ax;
        const dy = by - ay;
        const t = Math.max(0, Math.min(1, ((x - ax) * dx + (y - ay) * dy) / (dx * dx + dy * dy || 1)));
        best = Math.min(best, Math.hypot(x - (ax + t * dx), y - (ay + t * dy)));
      }
    }
  }
  return best;
}

export const isOpenSpace = (space: Space) => OPEN_TYPES.has(space.spaceType ?? "");

/** Các lỗ giếng trời của đường bao tầng (mỗi lỗ thành một đa giác). */
export const openingsOf = (footprint: MultiPolygon): Polygon[] => footprint.flatMap((polygon) => polygon.slice(1).map((hole) => [hole] as Polygon));

/** Mặt kính phẳng phủ các lỗ giếng trời ở độ cao z. */
export function skylightGlassOf(openings: Polygon[], z: number): THREE.BufferGeometry | null {
  if (openings.length === 0) return null;
  const parts = openings.map((polygon) => new THREE.ShapeGeometry(toShape(polygon)).translate(0, 0, z));
  const merged = parts.length === 1 ? parts[0] : mergeGeometries(parts);
  if (parts.length > 1) parts.forEach((part) => part.dispose());
  return merged;
}

/** Khung thép của mái kính trên các giếng trời: lưới thanh rộng 12 cm mỗi 2,5 m cộng viền quanh mép, cắt đúng hình giếng trời. */
export function skylightFrameOf(voids: Polygon[], z: number): THREE.BufferGeometry | null {
  if (voids.length === 0) return null;
  const STEP = 2.5;
  const BAR = 0.12;
  try {
    const area = polygonClipping.union(voids[0], ...voids.slice(1));
    const xs = area.flatMap((polygon) => polygon[0].map((point) => point[0]));
    const ys = area.flatMap((polygon) => polygon[0].map((point) => point[1]));
    const [x0, x1, y0, y1] = [Math.min(...xs), Math.max(...xs), Math.min(...ys), Math.max(...ys)];
    const bars: Polygon[] = [];
    for (let x = Math.ceil(x0 / STEP) * STEP; x <= x1; x += STEP) bars.push([[[x - BAR / 2, y0], [x + BAR / 2, y0], [x + BAR / 2, y1], [x - BAR / 2, y1], [x - BAR / 2, y0]]]);
    for (let y = Math.ceil(y0 / STEP) * STEP; y <= y1; y += STEP) bars.push([[[x0, y - BAR / 2], [x1, y - BAR / 2], [x1, y + BAR / 2], [x0, y + BAR / 2], [x0, y - BAR / 2]]]);
    const grid = bars.length > 0 ? polygonClipping.intersection(polygonClipping.union(bars[0], ...bars.slice(1)), area) : [];
    // viền: vành 20 cm phía trong mép giếng trời
    const parts: THREE.BufferGeometry[] = [];
    for (const polygon of grid) parts.push(new THREE.ExtrudeGeometry(toShape(polygon), { depth: 0.1, bevelEnabled: false }).translate(0, 0, z));
    for (const polygon of area) {
      const outline = new THREE.Shape(polygon[0].map(([x, y]) => new THREE.Vector2(x, y)));
      const ring = polygon[0];
      // tâm để thu nhỏ vòng trong (gần đúng, đủ cho viền mảnh)
      const [cx, cy] = [ring.reduce((sum, p) => sum + p[0], 0) / ring.length, ring.reduce((sum, p) => sum + p[1], 0) / ring.length];
      const span = Math.max(Math.max(...ring.map((p) => Math.abs(p[0] - cx))), Math.max(...ring.map((p) => Math.abs(p[1] - cy))), 1);
      const k = 1 - 0.2 / span;
      outline.holes = [new THREE.Path(ring.map(([x, y]) => new THREE.Vector2(cx + (x - cx) * k, cy + (y - cy) * k)))];
      parts.push(new THREE.ExtrudeGeometry(outline, { depth: 0.14, bevelEnabled: false }).translate(0, 0, z));
    }
    if (parts.length === 0) return null;
    const merged = mergeGeometries(parts.map((part) => (part.index ? part.toNonIndexed() : part)));
    parts.forEach((part) => part.dispose());
    return merged;
  } catch {
    return null;
  }
}

