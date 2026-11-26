import * as THREE from "three";
import type { Feature, OpeningProps, Space } from "@/lib/api/floor-maps";

/** Một máy ATM trong cảnh 3D: toạ độ mặt bằng của tầng và hướng mặt máy (radian, 0 = trục +X). */
export type AtmSpot = { spaceId: string; x: number; y: number; facing: number };

/** Chiều cao máy ATM khi dựng (m). */
export const ATM_HEIGHT_M = 2.2;
/** Khoảng lùi của máy ra khỏi tường khi phòng không có cửa (m). */
const WALL_GAP_M = 0.7;

type Ring = number[][];
const ringsOf = (space: Space): Ring[] =>
  space.geometry.type === "Polygon" ? [space.geometry.coordinates[0] as Ring]
    : space.geometry.type === "MultiPolygon" ? (space.geometry.coordinates as Ring[][]).map((polygon) => polygon[0])
      : [];

function nearestOnRings(rings: Ring[], x: number, y: number) {
  let best: { x: number; y: number; d: number } | null = null;
  for (const ring of rings) for (let i = 0; i + 1 < ring.length; i++) {
    const [ax, ay] = ring[i], [bx, by] = ring[i + 1];
    const dx = bx - ax, dy = by - ay, len = dx * dx + dy * dy;
    const t = len > 0 ? Math.min(1, Math.max(0, ((x - ax) * dx + (y - ay) * dy) / len)) : 0;
    const px = ax + t * dx, py = ay + t * dy, d = Math.hypot(px - x, py - y);
    if (!best || d < best.d) best = { x: px, y: py, d };
  }
  return best;
}

/**
 * Máy ATM của các phòng là tiện ích ATM. Phòng có cửa: máy đứng ở điểm neo của phòng, mặt quay ra cửa.
 * Phòng không có cửa (quầy mở): máy tựa lưng vào cạnh phòng gần điểm neo nhất, mặt quay vào trong.
 */
export function atmSpots(spaces: Space[], openings: Feature<OpeningProps>[]): AtmSpot[] {
  return spaces.flatMap((space) => {
    if (space.amenityKind !== "ATM") return [];
    const { anchorX: x, anchorY: y } = space;
    if (!Number.isFinite(x) || !Number.isFinite(y)) return [];
    const doors = openings.flatMap((opening) => {
      const props = opening.properties;
      if (opening.geometry.type !== "LineString" || props.openingType !== "door") return [];
      if (props.spaceAId !== space.spaceId && props.spaceBId !== space.spaceId) return [];
      const line = opening.geometry.coordinates as number[][];
      if (line.length < 2) return [];
      const [ax, ay] = line[0], [bx, by] = line[line.length - 1];
      return [{ x: (ax + bx) / 2, y: (ay + by) / 2 }];
    });
    if (doors.length) {
      const door = doors.reduce((a, b) => (Math.hypot(a.x - x, a.y - y) <= Math.hypot(b.x - x, b.y - y) ? a : b));
      if (Math.hypot(door.x - x, door.y - y) > 1e-3) return [{ spaceId: space.spaceId, x, y, facing: Math.atan2(door.y - y, door.x - x) }];
    }
    const wall = nearestOnRings(ringsOf(space), x, y);
    if (!wall || wall.d < 1e-3) return [{ spaceId: space.spaceId, x, y, facing: 0 }];
    const facing = Math.atan2(y - wall.y, x - wall.x);
    const gap = Math.min(WALL_GAP_M, wall.d);
    return [{ spaceId: space.spaceId, x: wall.x + Math.cos(facing) * gap, y: wall.y + Math.sin(facing) * gap, facing }];
  });
}

/**
 * Mô hình gốc là glTF (trục Y hướng lên), mặt màn hình quay về −Y sau khi dựng đứng theo trục Z của bản đồ.
 * Trả về khung đã dựng đứng, đặt đáy ở z = 0 và tâm ở gốc, cùng tỉ lệ đưa máy về chiều cao ATM_HEIGHT_M.
 */
export function prepareAtmModel(scene: THREE.Object3D) {
  const upright = new THREE.Group();
  upright.rotation.x = Math.PI / 2;
  upright.add(scene);
  upright.updateMatrixWorld(true);
  const bounds = new THREE.Box3().setFromObject(upright);
  const center = bounds.getCenter(new THREE.Vector3());
  const size = bounds.getSize(new THREE.Vector3());
  const root = new THREE.Group();
  upright.position.set(-center.x, -center.y, -bounds.min.z);
  root.add(upright);
  return { root, scale: size.z > 0 ? ATM_HEIGHT_M / size.z : 1, size };
}

/** Góc quay quanh trục Z để mặt máy (−Y của mô hình) nhìn theo hướng `facing`. */
export const atmRotation = (facing: number) => facing + Math.PI / 2;
