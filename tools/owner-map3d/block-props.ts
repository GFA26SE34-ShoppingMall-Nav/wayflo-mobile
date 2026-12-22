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

/**
 * - `shutters`: gian hàng / phòng có cửa ra hành lang: cửa cuốn kéo xuống ở từng cửa.
 * - `fence`: vùng vẽ tay, hoặc phòng không có cửa trong bản vẽ: hàng cọc + dây (thi công: vách tôn) dọc mép.
 * - `barrier`: một điểm (nút, đoạn đường, điểm dừng thang): rào chắn chữ A đặt ngang.
 */
export type BlockProp = {
  blockId: string;
  sourceId: string;
  reason: BlockReason;
  kind: "shutters" | "fence" | "barrier";
  /** Vòng ngoài của vùng bị chặn (mét, y hướng lên): tô nền và dựng hàng rào. */
  ring: Point[] | null;
  doors: StorefrontDoor[];
  /** Điểm đặt rào chắn, biển và nhãn. */
  center: Point;
  /** Hướng của rào chắn (radian, theo trục x), chỉ dùng cho `barrier`. */
  angle: number;
};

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
    const base = { blockId: block.blockId, sourceId: block.blockId, reason, angle: 0 };
    if (block.targetType === "CONNECTOR" || block.targetType === "CONNECTOR_STOP") {
      // Chặn cả thang: rào ở mọi điểm dừng của tầng này; chỉ một tầng: rào ở điểm dừng đó.
      const stops = (block.stops ?? []).filter((stop) => stop.floorId === floorId && stop.x !== null && stop.y !== null);
      const points: Point[] = stops.length > 0 ? stops.map((stop) => [stop.x!, stop.y!]) : block.floorId === floorId && block.x !== null && block.y !== null ? [[block.x, block.y]] : [];
      if (block.targetType === "CONNECTOR_STOP" && block.floorId && block.floorId !== floorId) return [];
      return points.map((center, index) => ({ ...base, blockId: `${block.blockId}:${index}`, kind: "barrier", ring: null, doors: [], center }));
    }
    // Gian hàng: bản đồ công khai không kèm tầng, tìm phòng của gian hàng trong các phòng của tầng này.
    if (block.floorId ? block.floorId !== floorId : block.targetType !== "POI") return [];
    if (block.targetType === "POI" || block.targetType === "SPACE") {
      const space = spaces.find((item) => (block.targetType === "POI" ? item.poiId === block.targetId : item.spaceId === block.targetId));
      const ring = outerRing(space?.geometry);
      if (!space || !ring) return [];
      const own = doors.filter((door) => door.spaceId === space.spaceId);
      return [{ ...base, kind: own.length > 0 ? "shutters" : "fence", ring, doors: own, center: [space.anchorX, space.anchorY] }];
    }
    if (block.targetType === "ZONE") {
      const ring = outerRing(block.zone);
      return ring ? [{ ...base, kind: "fence", ring, doors: [], center: centroid(ring) }] : [];
    }
    if (block.targetType === "EDGE" && block.line && block.line.length >= 2) {
      // Đoạn đường: rào đặt giữa đoạn, chắn ngang hướng đi.
      const [ax, ay] = block.line[0];
      const [bx, by] = block.line[block.line.length - 1];
      return [{ ...base, kind: "barrier", ring: null, doors: [], center: [(ax + bx) / 2, (ay + by) / 2], angle: Math.atan2(by - ay, bx - ax) + Math.PI / 2 }];
    }
    if (block.x !== null && block.y !== null) return [{ ...base, kind: "barrier", ring: null, doors: [], center: [block.x, block.y] }];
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
