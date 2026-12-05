import type { Space } from "@/lib/api/floor-maps";
import { mergeEscalatorFixtures } from "./escalator-layout";

export type FixtureKind = "lift" | "escalator" | "stair";
export type Fixture = { id: string; kind: FixtureKind; x: number; y: number; angle: number; length: number; width: number };

const kindOfType: Record<string, FixtureKind> = { lift_shaft: "lift", escalator: "escalator", stair: "stair" };
/** Phòng hẹp hơn mức này (m) là mảnh vụn của bản vẽ, không dựng mô hình. */
const MIN_SIDE = 1.2;

/** Loại phòng có mô hình riêng (nên không dựng thành khối màu như gian hàng). */
export const fixtureKind = (space: Pick<Space, "spaceType">): FixtureKind | null => kindOfType[space.spaceType ?? ""] ?? null;

/** Hộp bao xoay nhỏ nhất của một vòng đa giác: thử hướng của từng cạnh, lấy hộp có diện tích bé nhất. */
export function orientedBox(ring: number[][]) {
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
  return mergeEscalatorFixtures(spaces.flatMap((space): EndedFixture[] => {
    const kind = fixtureKind(space);
    if (!kind) return [];
    const ring = space.geometry.type === "Polygon" ? space.geometry.coordinates[0] : space.geometry.type === "MultiPolygon" ? space.geometry.coordinates[0]?.[0] : undefined;
    const box = ring && ring.length >= 4 ? orientedBox(ring) : null;
    if (!box || box.width < MIN_SIDE) return [];
    // Thang cuốn đi lên theo chiều +angle. Đầu mở trên tầng này (`landing.at`) là chân thang, hoặc là đỉnh với thang là điểm
    // dừng trên của connector (`landingAtTop`); không có `landing` thì dùng một chiều chung, không phụ thuộc điểm bắt đầu /
    // chiều của vòng đa giác CAD.
    const heading = ((box.angle % Math.PI) + Math.PI) % Math.PI;
    const angle = kind === "escalator" ? (heading > Math.PI - 1e-6 ? 0 : heading) : box.angle;
    const item: EndedFixture = { id: space.spaceId, kind, x: box.x, y: box.y, angle, length: box.length, width: box.width };
    const at = kind === "escalator" ? space.landing?.at : undefined;
    return [at ? { ...item, end: at, atTop: (space as Space & { landingAtTop?: boolean }).landingAtTop === true } : item];
  })).map(({ end, atTop, ...item }) => end ? { ...item, angle: escalatorAngle(item, end, atTop === true) } : item);
}

export type EndedFixture = Fixture & { end?: number[]; atTop?: boolean };

function escalatorAngle(item: Fixture, end: number[], atTop: boolean) {
  const along = (end[0] - item.x) * Math.cos(item.angle) + (end[1] - item.y) * Math.sin(item.angle);
  return along > 0 !== atTop ? item.angle + Math.PI : item.angle;
}

/**
 * Bố trí thang bộ trong phòng thang (toạ độ của phòng: u dọc cạnh dài, v dọc cạnh ngắn, gốc ở tâm), dùng chung cho mô hình 3D
 * và đường đi lên / xuống thang: thang gấp khúc, các vế chạy ngược chiều nhau trên hai làn, nối bằng chiếu nghỉ ở hai đầu.
 * `rise` là độ cao phải lên (đơn vị của cảnh); tầng cao (hoặc giãn tầng lớn) thì thêm vế để thang không dốc như thang leo.
 */
export type StairLayout = { run: number; landing: number; lane: number; flights: number; steps: number };

/** Độ dốc lớn nhất của một vế thang (cao / dài), khoảng 37°. */
const MAX_SLOPE = 0.75;

export function stairLayout(length: number, width: number, rise: number): StairLayout {
  const landing = Math.min(Math.max(length * 0.16, 0.8), 1.6);
  const run = Math.max(length * 0.92 - 2 * landing, 1);
  const flights = Math.max(2, Math.ceil(rise / (run * MAX_SLOPE)));
  const steps = Math.min(Math.max(Math.round(rise / flights / 0.28), 5), 16);
  return { run, landing, lane: Math.min(width * 0.9, 4.4) / 2, flights, steps };
}

/** Đường đi giữa thang (toạ độ của phòng) kèm tỉ lệ độ cao đã lên t (0 = sàn dưới, 1 = sàn trên). */
export function stairLocalPath(layout: StairLayout): [number, number, number][] {
  const { run, landing, lane, flights } = layout;
  const points: [number, number, number][] = [[-run / 2 - landing / 2, -lane / 2, 0]];
  for (let flight = 0; flight < flights; flight++) {
    const dir = flight % 2 === 0 ? 1 : -1;
    const v = (dir * -lane) / 2;
    const t = (flight + 1) / flights;
    points.push([(-dir * run) / 2, v, flight / flights], [(dir * run) / 2, v, t], [(dir * (run + landing)) / 2, v, t]);
    if (flight < flights - 1) points.push([(dir * (run + landing)) / 2, -v, t]);
  }
  return points;
}

/** Đường đi giữa thang bộ trên mặt bằng của tầng: [x, y, t] với t là tỉ lệ độ cao đã lên. */
export function stairPath(fixture: Fixture, rise: number): [number, number, number][] {
  const cos = Math.cos(fixture.angle);
  const sin = Math.sin(fixture.angle);
  return stairLocalPath(stairLayout(fixture.length, fixture.width, rise)).map(([u, v, t]) => [fixture.x + u * cos - v * sin, fixture.y + u * sin + v * cos, t]);
}

/** Chân và đỉnh của mặt dốc thang cuốn trên mặt bằng (khớp với mô hình); thang máy đi thẳng đứng, thang bộ dùng `stairPath`. */
export function rampOf(fixture: Fixture): { bottom: [number, number]; top: [number, number] } | null {
  if (fixture.kind === "lift") return null;
  const half = (fixture.kind === "stair" ? fixture.length * 0.82 : Math.max(fixture.length * 0.62, 2)) / 2;
  const dx = Math.cos(fixture.angle) * half;
  const dy = Math.sin(fixture.angle) * half;
  return { bottom: [fixture.x - dx, fixture.y - dy], top: [fixture.x + dx, fixture.y + dy] };
}
