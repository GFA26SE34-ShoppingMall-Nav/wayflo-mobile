"use client";

import { useMemo } from "react";
import type { Space } from "@/lib/api/floor-maps";

// Mô hình thang máy, thang cuốn, cầu thang trong cảnh 3D. Dựng bằng các khối cơ bản của three.js (không tải mô hình ngoài),
// đặt theo hộp bao xoay nhỏ nhất của phòng tương ứng nên tự khớp hướng và kích thước của bản vẽ.

export type FixtureKind = "lift" | "escalator" | "stair";
export type Fixture = { id: string; kind: FixtureKind; x: number; y: number; angle: number; length: number; width: number };

const kindOfType: Record<string, FixtureKind> = { lift_shaft: "lift", escalator: "escalator", stair: "stair" };
/** Phòng hẹp hơn mức này (m) là mảnh vụn của bản vẽ, không dựng mô hình. */
const MIN_SIDE = 1.2;

/** Loại phòng có mô hình riêng (nên không dựng thành khối màu như gian hàng). */
export const fixtureKind = (space: Pick<Space, "spaceType">): FixtureKind | null => kindOfType[space.spaceType ?? ""] ?? null;

/** Hộp bao xoay nhỏ nhất của một vòng đa giác: thử hướng của từng cạnh, lấy hộp có diện tích bé nhất. */
function orientedBox(ring: number[][]) {
  let best: { area: number; x: number; y: number; angle: number; length: number; width: number } | null = null;
  for (let i = 0; i < ring.length - 1; i++) {
    const angle = Math.atan2(ring[i + 1][1] - ring[i][1], ring[i + 1][0] - ring[i][0]);
    const cos = Math.cos(angle);
    const sin = Math.sin(angle);
    let minU = Infinity;
    let maxU = -Infinity;
    let minV = Infinity;
    let maxV = -Infinity;
    for (const [px, py] of ring) {
      const u = px * cos + py * sin;
      const v = -px * sin + py * cos;
      minU = Math.min(minU, u);
      maxU = Math.max(maxU, u);
      minV = Math.min(minV, v);
      maxV = Math.max(maxV, v);
    }
    const area = (maxU - minU) * (maxV - minV);
    if (best && area >= best.area) continue;
    const u = (minU + maxU) / 2;
    const v = (minV + maxV) / 2;
    const long = maxU - minU >= maxV - minV;
    best = { area, x: u * cos - v * sin, y: u * sin + v * cos, angle: long ? angle : angle + Math.PI / 2, length: long ? maxU - minU : maxV - minV, width: long ? maxV - minV : maxU - minU };
  }
  return best;
}

export function fixturesOf(spaces: Space[]): Fixture[] {
  return spaces.flatMap((space): Fixture[] => {
    const kind = fixtureKind(space);
    if (!kind) return [];
    const ring = space.geometry.type === "Polygon" ? space.geometry.coordinates[0] : space.geometry.type === "MultiPolygon" ? space.geometry.coordinates[0]?.[0] : undefined;
    const box = ring && ring.length >= 4 ? orientedBox(ring) : null;
    if (!box || box.width < MIN_SIDE) return [];
    return [{ id: space.spaceId, kind, x: box.x, y: box.y, angle: box.angle, length: box.length, width: box.width }];
  });
}

/** Chân và đỉnh của mặt dốc thang bộ / thang cuốn trên mặt bằng (khớp với mô hình vẽ bên dưới); thang máy đi thẳng đứng nên không có. */
export function rampOf(fixture: Fixture): { bottom: [number, number]; top: [number, number] } | null {
  if (fixture.kind === "lift") return null;
  const half = (fixture.kind === "stair" ? fixture.length * 0.82 : Math.max(fixture.length * 0.62, 2)) / 2;
  const dx = Math.cos(fixture.angle) * half;
  const dy = Math.sin(fixture.angle) * half;
  return { bottom: [fixture.x - dx, fixture.y - dy], top: [fixture.x + dx, fixture.y + dy] };
}

const colors = { metal: "#c5ccd8", dark: "#39414f", tread: "#5b6474", glass: "#9fd0f5", car: "#f3f5f9", accent: "#1f5fd0", step: "#e4e8ef" };
// Mô hình chỉ để nhìn: bấm xuyên qua nó vẫn chọn được phòng bên dưới.
const noRaycast = () => null;

function Box({ size, position, color, rotation, opacity }: { size: [number, number, number]; position: [number, number, number]; color: string; rotation?: [number, number, number]; opacity?: number }) {
  return (
    <mesh position={position} rotation={rotation} raycast={noRaycast}>
      <boxGeometry args={size} />
      <meshStandardMaterial color={color} roughness={0.85} metalness={0} transparent={opacity !== undefined} opacity={opacity ?? 1} depthWrite={opacity === undefined} />
    </mesh>
  );
}

// `rise` là độ cao mô hình phải vươn tới: khoảng cách lên sàn tầng trên khi thang nối với tầng đó (xem cả toà), hoặc bỏ
// trống cho mô hình thấp đứng riêng trên một tầng.

function Lift({ length, width, rise }: { length: number; width: number; rise?: number }) {
  const l = Math.min(length * 0.78, 3.2);
  const w = Math.min(width * 0.78, 3.2);
  const car = 2.1;
  const h = Math.max(rise ?? 2.3, 2.3);
  return (
    <>
      <Box size={[l * 0.86, w * 0.86, car]} position={[0, 0, car / 2 + 0.1]} color={colors.car} />
      {/* giếng thang bằng kính chạy suốt lên tầng trên, bốn trụ khung ở góc */}
      <Box size={[l, w, h]} position={[0, 0, h / 2]} color={colors.glass} opacity={0.3} />
      {[-1, 1].flatMap((sx) => [-1, 1].map((sy) => <Box key={`${sx}${sy}`} size={[0.12, 0.12, h]} position={[(sx * l) / 2, (sy * w) / 2, h / 2]} color={colors.dark} />))}
      <Box size={[l + 0.12, w + 0.12, 0.14]} position={[0, 0, h + 0.07]} color={colors.dark} />
      <Box size={[l + 0.12, w + 0.12, 0.1]} position={[0, 0, 0.05]} color={colors.dark} />
      {/* hai cánh cửa ở một mặt dài, và vạch màu nhận diện phía trên cửa */}
      {[-1, 1].map((side) => (
        <Box key={side} size={[l * 0.3, 0.06, car * 0.85]} position={[side * l * 0.155, -w / 2 - 0.03, car * 0.45]} color={colors.metal} />
      ))}
      <Box size={[l * 0.64, 0.07, 0.16]} position={[0, -w / 2 - 0.035, car + 0.05]} color={colors.accent} />
    </>
  );
}

function Escalator({ length, width, rise: reach }: { length: number; width: number; rise?: number }) {
  const rise = reach ?? 2;
  const run = Math.max(length * 0.62, 2);
  const flat = Math.min(length * 0.14, 1);
  const lanes = width >= 3.2 ? 2 : 1;
  const lane = Math.min(width / lanes - 0.3, 1.4);
  const slope = Math.atan2(rise, run);
  const span = Math.hypot(run, rise);
  const tilt: [number, number, number] = [0, -slope, 0];
  // điểm nằm trên mặt dốc, cách mặt dốc `up` theo phương vuông góc với nó
  const above = (up: number): [number, number] => [-Math.sin(slope) * up, rise / 2 + Math.cos(slope) * up];
  return (
    <>
      {Array.from({ length: lanes }, (_, index) => {
        const y = lanes === 1 ? 0 : (index - 0.5) * (lane + 0.35);
        const [tx, tz] = above(0.2);
        const [gx, gz] = above(0.62);
        const [hx, hz] = above(1.08);
        return (
          <group key={index} position={[0, y, 0]}>
            <Box size={[span, lane, 0.36]} position={[0, 0, rise / 2]} rotation={tilt} color={colors.metal} />
            <Box size={[span, lane * 0.66, 0.06]} position={[tx, 0, tz]} rotation={tilt} color={colors.tread} />
            <Box size={[flat, lane, 0.2]} position={[-run / 2 - flat / 2, 0, 0.1]} color={colors.metal} />
            <Box size={[flat, lane, 0.2]} position={[run / 2 + flat / 2, 0, rise - 0.1]} color={colors.metal} />
            {[-1, 1].map((side) => (
              <group key={side}>
                <Box size={[span, 0.05, 0.85]} position={[gx, (side * lane) / 2, gz]} rotation={tilt} color={colors.glass} opacity={0.42} />
                <Box size={[span + 0.3, 0.1, 0.09]} position={[hx, (side * lane) / 2, hz]} rotation={tilt} color={colors.dark} />
              </group>
            ))}
          </group>
        );
      })}
    </>
  );
}

function Stair({ length, width, rise: reach }: { length: number; width: number; rise?: number }) {
  const rise = reach ?? 1.7;
  // Mỗi bậc cao chừng 0,45 m; vế thang dài thì nhiều bậc hơn. Bậc là tấm mỏng nên nhìn xuyên được qua thang.
  const steps = Math.min(Math.max(Math.round(rise / 0.45), 8), 30);
  const run = length * 0.82;
  const w = Math.min(width * 0.8, 3);
  const depth = run / steps;
  const tilt: [number, number, number] = [0, -Math.atan2(rise, run), 0];
  const span = Math.hypot(run, rise);
  return (
    <>
      {Array.from({ length: steps }, (_, index) => (
        <Box key={index} size={[depth, w, 0.2]} position={[-run / 2 + (index + 0.5) * depth, 0, ((index + 1) * rise) / steps - 0.1]} color={index % 2 ? colors.step : colors.car} />
      ))}
      {[-1, 1].map((side) => (
        <group key={side}>
          <Box size={[span, 0.1, 0.3]} position={[0, (side * w) / 2, rise / 2 - 0.1]} rotation={tilt} color={colors.metal} />
          <Box size={[span, 0.07, 0.08]} position={[-0.1, (side * w) / 2, rise / 2 + 0.95]} rotation={tilt} color={colors.dark} />
        </group>
      ))}
    </>
  );
}

/** Các mô hình của một tầng, trong hệ toạ độ mặt bằng của tầng (z hướng lên). `rises`: spaceId → độ cao lên sàn tầng trên mà thang đó nối tới. */
export default function Fixtures3D({ spaces, rises }: { spaces: Space[]; rises?: Record<string, number> }) {
  const items = useMemo(() => fixturesOf(spaces), [spaces]);
  return (
    <>
      {items.map((item) => (
        <group key={item.id} position={[item.x, item.y, 0]} rotation={[0, 0, item.angle]}>
          {item.kind === "lift" ? <Lift length={item.length} width={item.width} rise={rises?.[item.id]} /> : item.kind === "escalator" ? <Escalator length={item.length} width={item.width} rise={rises?.[item.id]} /> : <Stair length={item.length} width={item.width} rise={rises?.[item.id]} />}
        </group>
      ))}
    </>
  );
}
