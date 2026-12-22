import type { Geometry, Space } from "@/lib/api/floor-maps";
import type { StorefrontDoor } from "./storefront-doors";

// Mô hình 3D cho lệnh bảo trì: chọn dáng theo loại chặn (đặt ở đâu), đạo cụ và màu theo lý do.

type Point = [number, number];

export type BlockReason = "CLEANING" | "MAINTENANCE" | "EVENT" | "SAFETY" | "CONSTRUCTION" | "OTHER";
export type Block = {
  blockId: string;
  targetType: "EDGE" | "NODE" | "SPACE" | "POI" | "ZONE" | "CONNECTOR" | "CONNECTOR_STOP";
  targetId: string | null;
  floorId: string | null;
  reasonCode: BlockReason;
  x: number | null;
  y: number | null;
  line: Point[] | null;
  zone: { type: "Polygon"; coordinates: Point[][] } | null;
  stops: { floorId: string; x: number; y: number }[];
};

export type RouteBlockedArea = { blockId: string; floorId: string; rings: Point[][] };

/** Floor geometry is already shifted by the scene loader; closure positions arrive in the published floor's frame. */
export function floorBlocks(blocks: Block[], floorId: string, [dx, dy]: Point): Block[] {
  const point = ([x, y]: Point): Point => [x + dx, y + dy];
  return blocks.flatMap(block => {
    const stops = block.stops.filter(stop => stop.floorId === floorId);
    if (block.floorId !== floorId && stops.length === 0 && !(block.targetType === "POI" && !block.floorId)) return [];
    return [{
      ...block,
      x: block.x === null ? null : block.x + dx,
      y: block.y === null ? null : block.y + dy,
      line: block.line?.map(point) ?? null,
      zone: block.zone ? { ...block.zone, coordinates: block.zone.coordinates.map(ring => ring.map(point)) } : null,
      stops: stops.map(stop => ({ ...stop, x: stop.x + dx, y: stop.y + dy })),
    }];
  });
}

export function routeOnlyZones(areas: RouteBlockedArea[], floorId: string, [dx, dy]: Point, props: BlockProp[]) {
  const rendered = new Set(props.map(prop => prop.sourceId));
  return areas.filter(area => area.floorId === floorId && !rendered.has(area.blockId))
    .map(area => area.rings.map(ring => ring.map(([x, y]): Point => [x + dx, y + dy])));
}

/** Màu theo lý do (màu dữ liệu trong cảnh three.js). `accent`: màu sọc xen kẽ của dây / vách. */
export const reasonPaint: Record<BlockReason, { main: string; accent: string }> = {
  MAINTENANCE: { main: "#f59e0b", accent: "#1f2937" },
  CLEANING: { main: "#facc15", accent: "#1f2937" },
  CONSTRUCTION: { main: "#f97316", accent: "#ffffff" },
  SAFETY: { main: "#dc2626", accent: "#ffffff" },
  EVENT: { main: "#7c3aed", accent: "#ede9fe" },
  OTHER: { main: "#64748b", accent: "#ffffff" },
};

/** Icon trên biển báo tròn của chỗ bị chặn, theo lý do. */
export const reasonIcon: Record<BlockReason, string> = {
  MAINTENANCE: "wrench",
  CLEANING: "sparkles",
  CONSTRUCTION: "building",
  SAFETY: "alert",
  EVENT: "calendar",
  OTHER: "info",
};

/**
 * Chỉ hai dáng:
 * - `fence`: vùng vẽ tay: nền kẻ sọc, tấm rào quanh mép, cọc ở góc.
 * - `barrier`: phòng, khu vực, gian hàng, thang, đoạn đường, điểm: rào chữ A chắn trước lối vào (gian hàng / phòng: trước
 *   từng cửa; không có cửa trong bản vẽ thì ở giữa phòng).
 */
export type BlockProp = {
  blockId: string;
  sourceId: string;
  reason: BlockReason;
  kind: "fence" | "barrier";
  /** Vòng ngoài của vùng vẽ tay (mét, y hướng lên), chỉ có ở `fence`. */
  ring: Point[] | null;
  /** Các rào chữ A: tâm, hướng (radian, theo trục x) và chiều dài (mét). */
  barriers: { x: number; y: number; angle: number; length: number }[];
  /** Chỗ cắm cột biển tròn và nhãn lý do. */
  sign: Point;
};

/** Rào chữ A dài mặc định (mét, đã phóng to để đọc được trên kiosk). */
export const BARRIER_LENGTH = 2.9;
/** Rào trước cửa lùi ra hành lang bao xa; cột biển cắm giữa rào và cửa. */
const DOOR_GAP = 1.4;
const SIGN_BEHIND = 1;

/** Rào ở điểm `center` quay theo `angle`; cột biển ngay sau rào. */
function barrierAt([x, y]: Point, angle = 0, length = BARRIER_LENGTH) {
  return {
    barriers: [{ x, y, angle, length }],
    sign: [x - Math.sin(angle) * SIGN_BEHIND, y + Math.cos(angle) * SIGN_BEHIND] as Point,
  };
}

function outerRing(geometry: Geometry | null | undefined): Point[] | null {
  if (!geometry) return null;
  const ring = geometry.type === "Polygon" ? geometry.coordinates[0] : geometry.type === "MultiPolygon" ? geometry.coordinates[0]?.[0] : null;
  if (!ring || ring.length < 3) return null;
  const points = ring.map(([x, y]) => [x, y] as Point);
  const [fx, fy] = points[0];
  const [lx, ly] = points[points.length - 1];
  return fx === lx && fy === ly ? points.slice(0, -1) : points;
}

function centroid(ring: Point[]): Point {
  // Trọng tâm đa giác (diện tích); đa giác suy biến thì lấy trung bình các đỉnh.
  let area = 0, cx = 0, cy = 0;
  ring.forEach(([x, y], index) => {
    const [nx, ny] = ring[(index + 1) % ring.length];
    const cross = x * ny - nx * y;
    area += cross; cx += (x + nx) * cross; cy += (y + ny) * cross;
  });
  if (Math.abs(area) < 1e-6) return [ring.reduce((sum, [x]) => sum + x, 0) / ring.length, ring.reduce((sum, [, y]) => sum + y, 0) / ring.length];
  return [cx / (3 * area), cy / (3 * area)];
}

/** Các lệnh đang chặn trên tầng `floorId`, đổi thành mô hình cần dựng. */
export function blockProps(blocks: Block[], floorId: string, spaces: Space[], doors: StorefrontDoor[]): BlockProp[] {
  return blocks.flatMap((block): BlockProp[] => {
    const reason = block.reasonCode;
    const base = { blockId: block.blockId, sourceId: block.blockId, reason, kind: "barrier" as const, ring: null };
    if (block.targetType === "CONNECTOR" || block.targetType === "CONNECTOR_STOP") {
      // Chặn cả thang: rào ở mọi điểm dừng của tầng này; chỉ một tầng: rào ở điểm dừng đó.
      const stops = (block.stops ?? []).filter((stop) => stop.floorId === floorId && stop.x !== null && stop.y !== null);
      const points: Point[] = stops.length > 0 ? stops.map((stop) => [stop.x!, stop.y!]) : block.floorId === floorId && block.x !== null && block.y !== null ? [[block.x, block.y]] : [];
      if (block.targetType === "CONNECTOR_STOP" && block.floorId && block.floorId !== floorId) return [];
      return points.map((center, index) => ({ ...base, blockId: `${block.blockId}:${index}`, ...barrierAt(center) }));
    }
    // Gian hàng: bản đồ công khai không kèm tầng, tìm phòng của gian hàng trong các phòng của tầng này.
    if (block.floorId ? block.floorId !== floorId : block.targetType !== "POI") return [];
    if (block.targetType === "POI" || block.targetType === "SPACE") {
      const space = spaces.find((item) => (block.targetType === "POI" ? item.poiId === block.targetId : item.spaceId === block.targetId));
      if (!space) return [];
      const own = doors.filter((door) => door.spaceId === space.spaceId);
      if (own.length === 0) return [{ ...base, ...barrierAt([space.anchorX, space.anchorY]) }];
      // Rào chắn trước từng cửa, lùi ra hành lang; cột biển ở cửa đầu tiên, giữa rào và cửa.
      const out = (door: StorefrontDoor, distance: number): Point => [door.x - Math.sin(door.angle) * distance, door.y + Math.cos(door.angle) * distance];
      return [{
        ...base,
        barriers: own.map((door) => {
          const [x, y] = out(door, DOOR_GAP);
          return { x, y, angle: door.angle, length: Math.max(BARRIER_LENGTH, door.width + 0.6) };
        }),
        sign: out(own[0], DOOR_GAP - SIGN_BEHIND),
      }];
    }
    if (block.targetType === "ZONE") {
      const ring = outerRing(block.zone);
      return ring ? [{ ...base, kind: "fence", ring, barriers: [], sign: centroid(ring) }] : [];
    }
    if (block.targetType === "EDGE" && block.line && block.line.length >= 2) {
      // Đoạn đường: rào đặt giữa đoạn, chắn ngang hướng đi.
      const [ax, ay] = block.line[0];
      const [bx, by] = block.line[block.line.length - 1];
      return [{ ...base, ...barrierAt([(ax + bx) / 2, (ay + by) / 2], Math.atan2(by - ay, bx - ax) + Math.PI / 2) }];
    }
    if (block.x !== null && block.y !== null) return [{ ...base, ...barrierAt([block.x, block.y]) }];
    return [];
  });
}

/** Cọc dọc mép vòng `ring`, cách nhau khoảng `spacing` mét (luôn có cọc ở mỗi góc); trả cả các đoạn dây nối hai cọc liền nhau. */
export function fencePosts(ring: Point[], spacing = 1.5): { posts: Point[]; spans: [Point, Point][] } {
  const posts: Point[] = [];
  ring.forEach(([x, y], index) => {
    const [nx, ny] = ring[(index + 1) % ring.length];
    const steps = Math.max(1, Math.round(Math.hypot(nx - x, ny - y) / spacing));
    for (let step = 0; step < steps; step++) posts.push([x + ((nx - x) * step) / steps, y + ((ny - y) * step) / steps]);
  });
  const spans = posts.map((post, index) => [post, posts[(index + 1) % posts.length]] as [Point, Point]);
  return { posts, spans };
}

/** Các góc thật của vòng `ring` (đổi hướng hơn `minTurn` radian): chỗ đặt cọc giao thông, cạnh cong nhiều đỉnh không bị rải cọc. */
export function fenceCorners(ring: Point[], minTurn = 0.45): Point[] {
  return ring.filter((point, index) => {
    const [px, py] = ring[(index - 1 + ring.length) % ring.length];
    const [nx, ny] = ring[(index + 1) % ring.length];
    const a = Math.atan2(point[1] - py, point[0] - px);
    const b = Math.atan2(ny - point[1], nx - point[0]);
    const turn = Math.abs(Math.atan2(Math.sin(b - a), Math.cos(b - a)));
    return turn >= minTurn;
  });
}
