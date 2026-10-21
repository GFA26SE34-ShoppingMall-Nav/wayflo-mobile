"use client";

import { useEffect, useLayoutEffect, useMemo, useRef } from "react";
import * as THREE from "three";
import type { Space } from "@/lib/api/floor-maps";
import { distanceToEdge, insideSpace, isOpenSpace } from "./building-shell";

// Vật cảnh trang trí trong trung tâm thương mại: một ít cây trong bồn và ghế băng ở sảnh. Bản vẽ không có dữ liệu vật
// cảnh nên vị trí được chọn tự động: lưới thưa trong các lối đi, cách mép (tường, gian hàng) và cột đủ xa, không rơi vào
// giếng trời; cùng bản vẽ thì cùng vị trí. Dựng bằng các khối cơ bản (không tải mô hình) và vẽ instancing: mỗi tầng 5 lệnh vẽ.

/** Khoảng cách lưới đặt cây (m), khoảng trống tối thiểu tới mép lối đi và tới cột. */
const SPACING = 9;
const EDGE_GAP = 2.4;
const COLUMN_GAP = 1.6;
/** Số cây mỗi tầng: chỉ một ít, gom quanh khu trung tâm của sảnh. */
const MAX_PER_FLOOR = 5;

type Spot = { x: number; y: number; angle: number; scale: number; bench: boolean; centre: number };

function hash(x: number, y: number) {
  const s = Math.sin(x * 12.9898 + y * 78.233) * 43758.5453;
  return s - Math.floor(s);
}

function spotsOf(spaces: Space[]): Spot[] {
  // chỉ sảnh (không đặt ở hành lang)
  const walkways = spaces.filter((space) => space.spaceType === "lobby");
  const columns = spaces.filter((space) => space.spaceType === "column");
  const voids = spaces.filter(isOpenSpace);
  const spots: Spot[] = [];
  for (const walkway of walkways) {
    const ring = walkway.geometry.type === "Polygon" ? walkway.geometry.coordinates[0] : walkway.geometry.type === "MultiPolygon" ? walkway.geometry.coordinates.flatMap((polygon) => polygon[0]) : [];
    if (ring.length === 0) continue;
    const xs = ring.map((point) => point[0]);
    const ys = ring.map((point) => point[1]);
    // lưới neo theo toạ độ tuyệt đối để vị trí ổn định giữa các lần tải
    for (let gx = Math.ceil(Math.min(...xs) / SPACING) * SPACING; gx <= Math.max(...xs); gx += SPACING) {
      for (let gy = Math.ceil(Math.min(...ys) / SPACING) * SPACING; gy <= Math.max(...ys); gy += SPACING) {
        const x = gx + (hash(gx, gy) - 0.5) * SPACING * 0.4;
        const y = gy + (hash(gy, gx) - 0.5) * SPACING * 0.4;
        if (!insideSpace(walkway, x, y) || distanceToEdge(walkway, x, y) < EDGE_GAP) continue;
        if (voids.some((space) => insideSpace(space, x, y) || distanceToEdge(space, x, y) < EDGE_GAP)) continue;
        if (columns.some((space) => Math.hypot(space.anchorX - x, space.anchorY - y) < COLUMN_GAP)) continue;
        const r = hash(x, y);
        spots.push({ x, y, angle: r * Math.PI * 2, scale: 0.85 + r * 0.35, bench: r > 0.6, centre: Math.hypot(x - walkway.anchorX, y - walkway.anchorY) });
      }
    }
  }
  // gom ở khu trung tâm sảnh: lấy các vị trí gần điểm giữa của sảnh nhất
  return spots.sort((a, b) => a.centre - b.centre).slice(0, MAX_PER_FLOOR);
}

const noRaycast = () => null;
const PARTS = {
  planter: { geometry: () => new THREE.CylinderGeometry(0.62, 0.52, 0.55, 16).rotateX(Math.PI / 2).translate(0, 0, 0.275), color: "#d8dde5" },
  trunk: { geometry: () => new THREE.CylinderGeometry(0.07, 0.1, 1.5, 6).rotateX(Math.PI / 2).translate(0, 0, 1.2), color: "#7a5a3c" },
  canopy: { geometry: () => new THREE.IcosahedronGeometry(0.95, 1).scale(1, 1, 1.15).translate(0, 0, 2.35), color: "#ffffff" },
  seat: { geometry: () => new THREE.BoxGeometry(1.7, 0.5, 0.1).translate(0, 1.15, 0.45), color: "#9a7550" },
  legs: { geometry: () => new THREE.BoxGeometry(1.5, 0.42, 0.4).translate(0, 1.15, 0.2), color: "#4b5563" },
} as const;
type Part = keyof typeof PARTS;

/** Một bộ phận vẽ instancing tại các vị trí `spots`. */
function Instances({ part, spots, shadows }: { part: Part; spots: Spot[]; shadows: boolean }) {
  const mesh = useRef<THREE.InstancedMesh>(null);
  const geometry = useMemo(() => PARTS[part].geometry(), [part]);
  useEffect(() => () => geometry.dispose(), [geometry]);
  useLayoutEffect(() => {
    const target = mesh.current;
    if (!target) return;
    const matrix = new THREE.Matrix4();
    const color = new THREE.Color();
    spots.forEach((spot, index) => {
      const s = part === "seat" || part === "legs" ? 1 : spot.scale;
      matrix.compose(new THREE.Vector3(spot.x, spot.y, 0), new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 0, 1), spot.angle), new THREE.Vector3(s, s, s));
      target.setMatrixAt(index, matrix);
      // tán lá mỗi cây một sắc xanh
      if (part === "canopy") target.setColorAt(index, color.setHSL(0.27 + hash(spot.x, spot.angle) * 0.08, 0.42, 0.36 + hash(spot.y, spot.angle) * 0.1));
    });
    target.count = spots.length;
    target.instanceMatrix.needsUpdate = true;
    if (target.instanceColor) target.instanceColor.needsUpdate = true;
    target.computeBoundingSphere();
  }, [spots, part]);
  if (spots.length === 0) return null;
  return (
    <instancedMesh ref={mesh} args={[geometry, undefined, spots.length]} raycast={noRaycast} castShadow={shadows} receiveShadow={shadows}>
      <meshStandardMaterial color={PARTS[part].color} roughness={part === "canopy" ? 0.9 : 0.6} flatShading={part === "canopy"} />
    </instancedMesh>
  );
}

export default function Decor3D({ spaces, shadows }: { spaces: Space[]; shadows: boolean }) {
  const spots = useMemo(() => spotsOf(spaces), [spaces]);
  const benches = useMemo(() => spots.filter((spot) => spot.bench), [spots]);
  return (
    <group>
      <Instances part="planter" spots={spots} shadows={shadows} />
      <Instances part="trunk" spots={spots} shadows={shadows} />
      <Instances part="canopy" spots={spots} shadows={shadows} />
      <Instances part="seat" spots={benches} shadows={shadows} />
      <Instances part="legs" spots={benches} shadows={shadows} />
    </group>
  );
}

/** Hàng cây ngoài trời quanh toà nhà (nhìn từ ngoài), to hơn cây trong sảnh. */
export function OutdoorTrees({ points, shadows }: { points: [number, number][]; shadows: boolean }) {
  const spots = useMemo(() => points.map(([x, y]) => ({ x, y, angle: hash(x, y) * Math.PI * 2, scale: 1.45 + hash(y, x) * 0.35, bench: false, centre: 0 })), [points]);
  return (
    <group>
      <Instances part="planter" spots={spots} shadows={shadows} />
      <Instances part="trunk" spots={spots} shadows={shadows} />
      <Instances part="canopy" spots={spots} shadows={shadows} />
    </group>
  );
}

/** Đèn âm trần: chấm sáng mỗi 4,5 m trên mặt dưới bản sàn, phía trên lối đi của tầng (nhìn thấy khi nhìn lên, qua giếng trời).
 *  Một lệnh vẽ mỗi tầng; vật liệu tự sáng, không chịu ánh sáng của cảnh. */
export function CeilingLights({ spaces, z }: { spaces: Space[]; z: number }) {
  const mesh = useRef<THREE.InstancedMesh>(null);
  const points = useMemo(() => {
    const STEP = 4.5;
    const out: [number, number][] = [];
    for (const walkway of spaces.filter((space) => space.spaceType === "lobby" || space.spaceType === "corridor")) {
      const ring = walkway.geometry.type === "Polygon" ? walkway.geometry.coordinates[0] : walkway.geometry.type === "MultiPolygon" ? walkway.geometry.coordinates.flatMap((polygon) => polygon[0]) : [];
      if (ring.length === 0) continue;
      const xs = ring.map((point) => point[0]);
      const ys = ring.map((point) => point[1]);
      for (let x = Math.ceil(Math.min(...xs) / STEP) * STEP; x <= Math.max(...xs); x += STEP)
        for (let y = Math.ceil(Math.min(...ys) / STEP) * STEP; y <= Math.max(...ys); y += STEP)
          if (insideSpace(walkway, x, y) && distanceToEdge(walkway, x, y) > 0.8) out.push([x, y]);
      if (out.length > 400) break;
    }
    return out.slice(0, 400);
  }, [spaces]);
  const geometry = useMemo(() => new THREE.CircleGeometry(0.16, 12).rotateX(Math.PI), []);
  useEffect(() => () => geometry.dispose(), [geometry]);
  useLayoutEffect(() => {
    const target = mesh.current;
    if (!target) return;
    const matrix = new THREE.Matrix4();
    points.forEach(([x, y], index) => target.setMatrixAt(index, matrix.makeTranslation(x, y, z)));
    target.count = points.length;
    target.instanceMatrix.needsUpdate = true;
    target.computeBoundingSphere();
  }, [points, z]);
  if (points.length === 0) return null;
  return (
    <instancedMesh ref={mesh} args={[geometry, undefined, points.length]} raycast={noRaycast}>
      <meshBasicMaterial color="#fff4dc" toneMapped={false} />
    </instancedMesh>
  );
}

