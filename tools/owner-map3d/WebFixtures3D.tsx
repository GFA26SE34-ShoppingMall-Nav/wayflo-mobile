"use client";

import { useEffect, useMemo } from "react";
import * as THREE from "three";
import Escalators3D from "./Escalators3D";
import { fallbackFixtures } from "./escalator-visibility.mjs";
import { useFixtureModel } from "./fixture-models";
import { mergeGeometries } from "three/examples/jsm/utils/BufferGeometryUtils.js";
import type { Space } from "@/lib/api/floor-maps";

// Mô hình thang máy, thang cuốn, cầu thang trong cảnh 3D. Dựng bằng các khối hộp (không tải mô hình ngoài), đặt theo hộp
// bao xoay nhỏ nhất của phòng tương ứng nên tự khớp hướng và kích thước của bản vẽ.
// Hiệu năng: mỗi bậc thang, tấm kính, trụ là một khối; vẽ từng khối thành mesh riêng thì một toà vài tầng lên hàng nghìn
// lệnh vẽ mỗi khung hình. Nên mọi khối của một tầng được tính sẵn vị trí rồi GỘP thành một mesh đặc (tô màu theo đỉnh) và
// một mesh cho mỗi độ trong của kính.

export {
  type FixtureKind,
  type Fixture,
  fixtureKind,
  orientedBox,
  fixturesOf,
  rampOf,
  stairPath,
} from "./fixtures";
import { fixturesOf, stairLayout, type Fixture, type StairLayout } from "./fixtures";

const colors = { metal: "#c5ccd8", dark: "#39414f", tread: "#5b6474", glass: "#9fd0f5", car: "#f3f5f9", accent: "#1f5fd0", step: "#e4e8ef" };
// Mô hình chỉ để nhìn: bấm xuyên qua nó vẫn chọn được phòng bên dưới.
const noRaycast = () => null;

type Vec3 = [number, number, number];
/** Một khối hộp đã đặt vào hệ toạ độ của tầng. */
type Block = { size: Vec3; matrix: THREE.Matrix4; color: string; opacity?: number };

/** Ghi các khối theo một hệ toạ độ cục bộ (như <group> lồng nhau): `at` trả về bộ ghi đã dời / xoay thêm. */
class Builder {
  constructor(
    private readonly out: Block[],
    private readonly frame: THREE.Matrix4 = new THREE.Matrix4(),
  ) {}

  at(position: Vec3, rotation: Vec3 = [0, 0, 0]) {
    const local = new THREE.Matrix4().compose(new THREE.Vector3(...position), new THREE.Quaternion().setFromEuler(new THREE.Euler(...rotation)), new THREE.Vector3(1, 1, 1));
    return new Builder(this.out, this.frame.clone().multiply(local));
  }

  box(size: Vec3, position: Vec3, color: string, rotation?: Vec3, opacity?: number) {
    this.out.push({ size, matrix: this.at(position, rotation).frame, color, opacity });
  }

  /** Thanh nối hai điểm: chỉ dùng cho thanh nằm trong mặt phẳng đứng dọc u hoặc nằm ngang (không vừa xoay vừa nghiêng). */
  rail(a: Vec3, b: Vec3, color = colors.dark, size = 0.06) {
    // Đặt đầu trái làm điểm đầu để góc nghiêng luôn đo theo chiều +u.
    const [from, to] = b[0] < a[0] ? [b, a] : [a, b];
    const dx = to[0] - from[0];
    const dy = to[1] - from[1];
    const dz = to[2] - from[2];
    const flat = Math.hypot(dx, dy);
    this.box([Math.hypot(flat, dz), size, size], [(from[0] + to[0]) / 2, (from[1] + to[1]) / 2, (from[2] + to[2]) / 2], color, [0, -Math.atan2(dz, flat), Math.atan2(dy, dx)]);
  }
}

// `rise` là độ cao mô hình phải vươn tới: khoảng cách lên sàn tầng trên khi thang nối với tầng đó (xem cả toà), hoặc bỏ
// trống cho mô hình thấp đứng riêng trên một tầng.

function lift(b: Builder, length: number, width: number, rise?: number) {
  const l = Math.min(length * 0.78, 3.2);
  const w = Math.min(width * 0.78, 3.2);
  const car = 2.1;
  const h = Math.max(rise ?? 2.3, 2.3);
  b.box([l * 0.86, w * 0.86, car], [0, 0, car / 2 + 0.1], colors.car);
  // giếng thang bằng kính chạy suốt lên tầng trên, bốn trụ khung ở góc
  b.box([l, w, h], [0, 0, h / 2], colors.glass, undefined, 0.3);
  for (const sx of [-1, 1]) for (const sy of [-1, 1]) b.box([0.12, 0.12, h], [(sx * l) / 2, (sy * w) / 2, h / 2], colors.dark);
  b.box([l + 0.12, w + 0.12, 0.14], [0, 0, h + 0.07], colors.dark);
  b.box([l + 0.12, w + 0.12, 0.1], [0, 0, 0.05], colors.dark);
  // hai cánh cửa ở một mặt dài, và vạch màu nhận diện phía trên cửa
  for (const side of [-1, 1]) b.box([l * 0.3, 0.06, car * 0.85], [side * l * 0.155, -w / 2 - 0.03, car * 0.45], colors.metal);
  b.box([l * 0.64, 0.07, 0.16], [0, -w / 2 - 0.035, car + 0.05], colors.accent);
}

function escalator(b: Builder, length: number, width: number, reach?: number) {
  const rise = reach ?? 2;
  const run = Math.max(length * 0.62, 2);
  const flat = Math.min(length * 0.14, 1);
  const lanes = width >= 3.2 ? 2 : 1;
  const lane = Math.min(width / lanes - 0.3, 1.4);
  const slope = Math.atan2(rise, run);
  const span = Math.hypot(run, rise);
  const tilt: Vec3 = [0, -slope, 0];
  // điểm nằm trên mặt dốc, cách mặt dốc `up` theo phương vuông góc với nó
  const above = (up: number): [number, number] => [-Math.sin(slope) * up, rise / 2 + Math.cos(slope) * up];
  for (let index = 0; index < lanes; index++) {
    const g = b.at([0, lanes === 1 ? 0 : (index - 0.5) * (lane + 0.35), 0]);
    const [tx, tz] = above(0.2);
    const [gx, gz] = above(0.62);
    const [hx, hz] = above(1.08);
    g.box([span, lane, 0.36], [0, 0, rise / 2], colors.metal, tilt);
    g.box([span, lane * 0.66, 0.06], [tx, 0, tz], colors.tread, tilt);
    g.box([flat, lane, 0.2], [-run / 2 - flat / 2, 0, 0.1], colors.metal);
    g.box([flat, lane, 0.2], [run / 2 + flat / 2, 0, rise - 0.1], colors.metal);
    for (const side of [-1, 1]) {
      g.box([span, 0.05, 0.85], [gx, (side * lane) / 2, gz], colors.glass, tilt, 0.42);
      g.box([span + 0.3, 0.1, 0.09], [hx, (side * lane) / 2, hz], colors.dark, tilt);
    }
  }
}

/** Thang gấp khúc: các vế bậc đặc (nhìn nghiêng thành răng cưa) chạy ngược chiều trên hai làn, chiếu nghỉ ở mỗi chỗ quay đầu. */
function switchbackStair(b: Builder, layout: StairLayout, rise: number) {
  const { run, landing, lane, flights, steps } = layout;
  const flightRise = rise / flights;
  const riser = flightRise / steps;
  const depth = run / steps;
  const width = lane * 0.94;
  const rail = 0.9;
  for (let flight = 0; flight < flights; flight++) {
    const dir = flight % 2 === 0 ? 1 : -1;
    const v = (dir * -lane) / 2;
    const base = flight * flightRise;
    const start = (-dir * run) / 2;
    const outer = v + (Math.sign(v) * width) / 2;
    const inner = v - (Math.sign(v) * width) / 2;
    for (let index = 0; index < steps; index++) {
      b.box([depth * 1.01, width, riser], [start + dir * (index + 0.5) * depth, v, base + (index + 0.5) * riser], index % 2 ? colors.step : colors.car);
    }
    // bản thang bên dưới các bậc
    b.box([Math.hypot(run, flightRise - riser), width, 0.16], [0, v, base + (flightRise - riser) / 2 - 0.08], colors.metal, [0, dir * -Math.atan2(flightRise - riser, run), 0]);
    // tay vịn hai bên vế thang, cột ở hai đầu
    for (const side of [outer, inner]) {
      b.rail([start, side, base + rail], [-start, side, base + flightRise + rail]);
      b.box([0.07, 0.07, rail], [start, side, base + rail / 2], colors.dark);
      b.box([0.07, 0.07, rail], [-start, side, base + flightRise + rail / 2], colors.dark);
    }
    // chiếu nghỉ ở đầu trên của vế (vế cuối lên thẳng sàn tầng trên nên không cần)
    if (flight < flights - 1) {
      b.box([landing, lane * 2, 0.18], [(dir * (run + landing)) / 2, 0, base + flightRise - 0.09], colors.car);
      // hai cột đỡ chiếu nghỉ ở mép ngoài
      for (const side of [-1, 1]) b.box([0.14, 0.14, base + flightRise], [(dir * (run + 2 * landing - 0.14)) / 2, side * (lane - 0.07), (base + flightRise) / 2], colors.metal);
      b.rail([(dir * (run + 2 * landing)) / 2, -lane, base + flightRise + rail], [(dir * (run + 2 * landing)) / 2, lane, base + flightRise + rail]);
    }
  }
}

function blocksOf(items: Fixture[], rises?: Record<string, number>): Block[] {
  const out: Block[] = [];
  const root = new Builder(out);
  for (const item of items) {
    const b = root.at([item.x, item.y, 0], [0, 0, item.angle]);
    const rise = rises?.[item.id];
    if (item.kind === "lift") lift(b, item.length, item.width, rise);
    else if (item.kind === "escalator") escalator(b, item.length, item.width, rise);
    else switchbackStair(b, stairLayout(item.length, item.width, rise ?? 1.7), rise ?? 1.7);
  }
  return out;
}

/** Gộp các khối thành một hình; `colored` thì ghi màu từng khối vào thuộc tính màu của đỉnh. */
function mergeBlocks(blocks: Block[], colored: boolean): THREE.BufferGeometry | null {
  if (blocks.length === 0) return null;
  const color = new THREE.Color();
  const parts = blocks.map((block) => {
    const geometry = new THREE.BoxGeometry(...block.size).applyMatrix4(block.matrix);
    if (colored) {
      // Màu hex là sRGB; Color.set đổi sang không gian làm việc tuyến tính như vật liệu vẫn làm với `color`.
      color.set(block.color);
      const count = geometry.attributes.position.count;
      const data = new Float32Array(count * 3);
      for (let i = 0; i < count; i++) data.set([color.r, color.g, color.b], i * 3);
      geometry.setAttribute("color", new THREE.BufferAttribute(data, 3));
    }
    return geometry;
  });
  const merged = mergeGeometries(parts, false);
  parts.forEach((part) => part.dispose());
  return merged;
}

/** Các mô hình của một tầng, trong hệ toạ độ mặt bằng của tầng (z hướng lên). `rises`: spaceId → độ cao lên sàn tầng trên mà thang đó nối tới. */
export default function Fixtures3D({ spaces, rises, shadows = false, hasElevators = false, detailed = true, escalatorLandings = [], itemsOverride }: { spaces: Space[]; rises?: Record<string, number>; shadows?: boolean; hasElevators?: boolean; detailed?: boolean; escalatorLandings?: string[]; itemsOverride?: Fixture[] }) {
  // `rises` được tạo mới ở mỗi lần cảnh vẽ lại (kể cả khi chỉ rê chuột): so theo nội dung để chỉ gộp lại khi độ cao đổi.
  const riseKey = JSON.stringify(rises ?? {});
  const stableRises = useMemo(() => JSON.parse(riseKey) as Record<string, number>, [riseKey]);
  const items = useMemo(() => itemsOverride ?? fixturesOf(spaces), [spaces, itemsOverride]);
  const escalator = useFixtureModel("escalator", detailed && items.some((item) => item.kind === "escalator"));
  const meshes = useMemo(() => {
    const legacyItems = fallbackFixtures(items, stableRises, hasElevators, Boolean(escalator), escalatorLandings);
    const blocks = blocksOf(legacyItems, stableRises);
    const solid = mergeBlocks(blocks.filter((block) => block.opacity === undefined), true);
    // Kính: mỗi độ trong một mesh (kính giếng thang và lan can thang cuốn trong khác nhau).
    const glass = [...new Set(blocks.flatMap((block) => (block.opacity === undefined ? [] : [block.opacity])))].map((opacity) => ({
      opacity,
      geometry: mergeBlocks(blocks.filter((block) => block.opacity === opacity), false),
    }));
    return { solid, glass };
  }, [items, stableRises, hasElevators, escalator, escalatorLandings]);

  useEffect(
    () => () => {
      meshes.solid?.dispose();
      meshes.glass.forEach((item) => item.geometry?.dispose());
    },
    [meshes],
  );

  return (
    <>
      {escalator && <Escalators3D asset={escalator} items={items} rises={stableRises} shadows={shadows} />}
      {meshes.solid && (
        <mesh geometry={meshes.solid} raycast={noRaycast} castShadow={shadows} receiveShadow={shadows}>
          <meshStandardMaterial vertexColors roughness={0.7} metalness={0} />
        </mesh>
      )}
      {meshes.glass.map(({ opacity, geometry }) =>
        geometry ? (
          <mesh key={opacity} geometry={geometry} raycast={noRaycast}>
            <meshStandardMaterial color={colors.glass} roughness={0.7} metalness={0} transparent opacity={opacity} depthWrite={false} />
          </mesh>
        ) : null,
      )}
    </>
  );
}

