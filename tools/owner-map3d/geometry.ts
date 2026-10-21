import type { Bounds, Geometry, Position } from "@/lib/api/floor-maps";

export type View = { x: number; y: number; width: number; height: number };

const fixed = (value: number) => Math.round(value * 1000) / 1000;
const point = ([x, y]: Position) => `${fixed(x)} ${fixed(-y)}`;
const ring = (positions: Position[]) => `M${positions.map(point).join("L")}Z`;

/** Đường vẽ SVG của một hình (đa giác có lỗ dùng fill-rule evenodd); điểm thì không có đường. */
export function geometryPath(geometry: Geometry): string {
  switch (geometry.type) {
    case "Polygon":
      return geometry.coordinates.map(ring).join("");
    case "MultiPolygon":
      return geometry.coordinates.map((polygon) => polygon.map(ring).join("")).join("");
    case "LineString":
      return `M${geometry.coordinates.map(point).join("L")}`;
    case "MultiLineString":
      return geometry.coordinates.map((line) => `M${line.map(point).join("L")}`).join("");
    default:
      return "";
  }
}

/** Vùng nhìn vừa khít mặt bằng, chừa lề `margin` (tỉ lệ). */
export function viewOfBounds([minX, minY, maxX, maxY]: Bounds, margin = 0.06): View {
  const width = Math.max(maxX - minX, 1);
  const height = Math.max(maxY - minY, 1);
  return { x: minX - width * margin, y: -maxY - height * margin, width: width * (1 + 2 * margin), height: height * (1 + 2 * margin) };
}

export function zoomView(view: View, factor: number, fx = 0.5, fy = 0.5): View {
  const width = view.width * factor;
  const height = view.height * factor;
  return { x: view.x + (view.width - width) * fx, y: view.y + (view.height - height) * fy, width, height };
}

export function panView(view: View, dx: number, dy: number): View {
  return { ...view, x: view.x + dx, y: view.y + dy };
}

export const viewBox = (view: View) => `${fixed(view.x)} ${fixed(view.y)} ${fixed(view.width)} ${fixed(view.height)}`;

/** Hộp bao [minX, minY, maxX, maxY] của một hình, ở toạ độ mét của backend (y hướng lên). */
export function geometryBounds(geometry: Geometry): Bounds | null {
  let minX = Infinity;
  let minY = Infinity;
  let maxX = -Infinity;
  let maxY = -Infinity;
  const add = ([x, y]: Position) => {
    minX = Math.min(minX, x);
    minY = Math.min(minY, y);
    maxX = Math.max(maxX, x);
    maxY = Math.max(maxY, y);
  };
  switch (geometry.type) {
    case "Polygon":
      geometry.coordinates.forEach((positions) => positions.forEach(add));
      break;
    case "MultiPolygon":
      geometry.coordinates.forEach((polygon) => polygon.forEach((positions) => positions.forEach(add)));
      break;
    case "LineString":
      geometry.coordinates.forEach(add);
      break;
    case "MultiLineString":
      geometry.coordinates.forEach((line) => line.forEach(add));
      break;
    default:
      return null;
  }
  return Number.isFinite(minX) ? [minX, minY, maxX, maxY] : null;
}

export function viewAround([minX, minY, maxX, maxY]: Bounds, aspect: number, minWidth = 12, pad = 1.5): View {
  const cx = (minX + maxX) / 2;
  const cy = -(minY + maxY) / 2;
  const width = Math.max((maxX - minX) * pad, ((maxY - minY) * pad) * aspect, minWidth);
  const height = width / aspect;
  return { x: cx - width / 2, y: cy - height / 2, width, height };
}

/** Độ dài đẹp (1, 2, 5, 10, 20, 50, 100… mét) gần `target` mét nhất, không vượt quá nó. */
export function niceLength(target: number): number {
  if (!(target > 0)) return 1;
  const exponent = Math.floor(Math.log10(target));
  const base = 10 ** exponent;
  const mantissa = target / base;
  const nice = mantissa >= 5 ? 5 : mantissa >= 2 ? 2 : 1;
  return nice * base;
}

