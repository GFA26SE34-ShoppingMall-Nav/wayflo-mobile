// Mô hình mặt bằng của Trình dựng bản đồ. Luồng: tải bản vẽ 2D -> nhận diện tường, cửa từ bản vẽ -> sửa bằng công cụ
// vẽ -> nhận diện phòng từ tường và gán gian hàng (POI) cho phòng -> dựng 3D. Gốc của mặt bằng là TƯỜNG (đoạn thẳng);
// phòng là vùng khép kín suy ra từ tường. Toạ độ tính bằng mét, gốc ở góc trên trái, trục y hướng xuống.
// Ba bước của trình dựng cùng đọc và ghi một mặt bằng này (store.ts).

export type Point = { x: number; y: number };

/** Thông tin gian hàng gắn với phòng (panel "Thông tin phòng", design O-22). */
export type RoomInfo = {
  mapsLink?: string;
  category?: string;
  phone?: string;
  hours?: string;
  website?: string;
  priceLevel?: string;
  priceFrom?: string;
  priceTo?: string;
  amenities?: string[];
  capacity?: string;
  noise?: string;
  description?: string;
  showOnMap?: boolean;
  open?: boolean;
};

export type Wall = {
  id: string;
  a: Point;
  b: Point;
  /** Độ dày (m). */
  thickness: number;
  /** Chiều cao khi dựng 3D (m). */
  height: number;
  /** Vách kính (kết quả của wayflo-ai phân biệt tường đặc và kính). Không có = tường đặc. */
  kind?: "wall" | "glazing";
  /** Id của phần tử gốc trong tài liệu wayflo.floor (khi mặt bằng nhập từ kết quả AI). */
  sourceId?: string;
};

/** Cột (chỉ có khi nhập từ kết quả AI). */
export type Column = { id: string; points: Point[]; sourceId?: string };

/** Thân tường của bản đồ do AI dựng: đa giác (có thể có lỗ) đã khoét cửa, dùng để dựng tường 3D liền góc. */
export type Solid = { points: Point[]; holes: Point[][]; z0: number; z1: number; glass: boolean };

export type Room = {
  id: string;
  /** Tên gian hàng đã gán, hoặc tên tạm "Phòng 3" khi chưa gán. */
  name: string;
  /** Mã phòng tự sinh, ví dụ L2-RM-03. */
  code: string;
  color: string;
  points: Point[];
  /** Đã gán gian hàng (POI) cho phòng này chưa. Phòng kỹ thuật, hành lang có thể để không gán. */
  assigned: boolean;
  info: RoomInfo;
  /** Vai trò dẫn đường do wayflo-ai xác định: nơi muốn tới, lối đi chung, hoặc không vào được. Không có = nơi muốn tới. */
  role?: "destination" | "transit" | "blocked";
  sourceId?: string;
  /** Loại phòng theo wayflo-ai (shop, restroom, stair…). Đổi được với phòng do người dùng vẽ và phòng có nhãn trong bản vẽ. */
  category?: string;
  /** Khi mặt bằng mở từ một phiên bản ở backend: phòng (space) tương ứng và gian hàng thật đã gán cho nó. */
  spaceId?: string;
  poiId?: string | null;
};

export type MarkerType = "door" | "window" | "stairs" | "connector" | "furniture";

export type Marker = {
  id: string;
  type: MarkerType;
  x: number;
  y: number;
  label: string;
  /** Góc xoay quanh trục đứng (độ); cửa và cửa sổ nằm dọc theo tường. */
  rotation: number;
  /** Bề ngang của cửa / cửa sổ (m). */
  width: number;
  sourceId?: string;
};

/** Bản vẽ gốc đã tải lên: nét vẽ đọc từ tệp DXF, hoặc ảnh chụp / ảnh xuất của mặt bằng. */
export type DxfDrawing = {
  kind: "dxf";
  /** Các đoạn thẳng (LINE, cạnh của POLYLINE) kèm tên layer. */
  segments: { a: Point; b: Point; layer: string }[];
  /** Cung tròn (ARC): thường là nét mở cửa. Góc tính theo độ trong hệ của mặt bằng (y hướng xuống). */
  arcs: { center: Point; radius: number; from: Point; to: Point; layer: string }[];
  labels: { x: number; y: number; text: string }[];
  layers: string[];
};
export type ImageDrawing = { kind: "image"; dataUrl: string; pixelWidth: number; pixelHeight: number };
export type Drawing = DxfDrawing | ImageDrawing;

export type PlanFile = { id: string; name: string; kind: string; size: number; addedAt: string; current: boolean; /** Số nét đọc được (tệp DXF) hoặc kích thước ảnh. */ detail: string };

export type Plan = {
  /** Kích thước vùng vẽ (mét). */
  width: number;
  height: number;
  drawing: Drawing | null;
  files: PlanFile[];
  walls: Wall[];
  markers: Marker[];
  rooms: Room[];
  columns: Column[];
  /** Thân tường 3D của phiên bản đang mở (chỉ có khi mở từ backend). Không đổi theo các chỉnh sửa tường chưa gửi. */
  solids?: Solid[];
  /** Nguồn của tường và phòng khi nhập từ kết quả của dịch vụ wayflo-ai (tài liệu wayflo.floor). */
  source: { kind: "wayflo.floor"; id: string; level: string; pipeline: string | null; generatedAt: string | null; warnings: string[] } | null;
  /**
   * Mặt bằng mở từ một phiên bản bản đồ lưu ở backend (src/lib/owner/editor/remote.ts): phiên bản gốc, phép đổi toạ độ về
   * hệ của backend, và dấu vết tường / cửa lúc mở để biết đã sửa những gì.
   */
  remote: { versionId: string; version: number; status: string; minX: number; maxY: number; walls: Record<string, string>; openings: Record<string, string>; /** Loại (tường / kính) gốc của từng tường, id các cột gốc, loại gốc của các phòng sửa được. Không có ở mặt bằng mở trước khi có các chỉnh sửa này. */ wallKinds?: Record<string, string>; columns?: string[]; rooms?: Record<string, string>; /** Hình gốc (dấu vết các đỉnh) của các phòng sửa được. */ roomShapes?: Record<string, string>; /** Hình gốc của các cột. */ columnShapes?: Record<string, string>; /** Độ dời của tầng trong khung chung của toà nhà. */ dx?: number; dy?: number } | null;
  /** Thời điểm chạy "Nhận diện tường, cửa" gần nhất. */
  wallsDetectedAt: string | null;
  /** Tường / cửa đã đổi sau lần nhận diện phòng gần nhất: cần nhận diện lại phòng. */
  roomsStale: boolean;
  wallColor: string;
  floorColor: string;
  savedAt: string | null;
  publishedAt: string | null;
};

export const DEFAULT_WALL_HEIGHT = 3.2;
export const DEFAULT_WALL_THICKNESS = 0.2;
export const GRID = 0.25;

export const roomColors = ["#7C5CBF", "#B0448F", "#2E6FD0", "#A6532A", "#2F7D6B", "#8A6A3D", "#F59E0B", "#6E6E76", "#DC2626", "#0E7490"];

export const markerLabels: Record<MarkerType, string> = { door: "Cửa", window: "Cửa sổ", stairs: "Cầu thang", connector: "Điểm nối tầng", furniture: "Nội thất" };

/** Mặt bằng trống của một tầng chưa tải bản vẽ. */
export function emptyPlan(): Plan {
  return { width: 40, height: 28, drawing: null, files: [], walls: [], markers: [], rooms: [], columns: [], source: null, remote: null, wallsDetectedAt: null, roomsStale: false, wallColor: "#CBD5E1", floorColor: "#E5E7EB", savedAt: null, publishedAt: null };
}

export const snap = (value: number) => Math.round(value / GRID) * GRID;
export const round2 = (value: number) => Math.round(value * 100) / 100;
export const distance = (a: Point, b: Point) => Math.hypot(a.x - b.x, a.y - b.y);
export const wallLength = (wall: Wall) => distance(wall.a, wall.b);
/** Góc của đoạn a -> b (độ). */
export const angleOf = (a: Point, b: Point) => round2((Math.atan2(b.y - a.y, b.x - a.x) * 180) / Math.PI);

/** Diện tích đa giác (m²), công thức dây giày. */
export function area(points: Point[]) {
  return Math.abs(signedArea(points));
}

export function signedArea(points: Point[]) {
  let sum = 0;
  for (let i = 0; i < points.length; i++) {
    const a = points[i];
    const b = points[(i + 1) % points.length];
    sum += a.x * b.y - b.x * a.y;
  }
  return sum / 2;
}

export function centroid(points: Point[]): Point {
  const total = points.reduce((sum, point) => ({ x: sum.x + point.x, y: sum.y + point.y }), { x: 0, y: 0 });
  return { x: total.x / points.length, y: total.y / points.length };
}

export function bounds(points: Point[]) {
  const xs = points.map((point) => point.x);
  const ys = points.map((point) => point.y);
  return { minX: Math.min(...xs), minY: Math.min(...ys), maxX: Math.max(...xs), maxY: Math.max(...ys) };
}

export function pointInPolygon(point: Point, polygon: Point[]) {
  let inside = false;
  for (let i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
    const a = polygon[i];
    const b = polygon[j];
    if (a.y > point.y !== b.y > point.y && point.x < ((b.x - a.x) * (point.y - a.y)) / (b.y - a.y) + a.x) inside = !inside;
  }
  return inside;
}

/** Hình chiếu của một điểm lên đoạn a-b: điểm chiếu, tham số t (0..1) và khoảng cách. */
export function project(point: Point, a: Point, b: Point) {
  const dx = b.x - a.x;
  const dy = b.y - a.y;
  const length = dx * dx + dy * dy;
  const t = length === 0 ? 0 : Math.max(0, Math.min(1, ((point.x - a.x) * dx + (point.y - a.y) * dy) / length));
  const hit = { x: a.x + t * dx, y: a.y + t * dy };
  return { point: hit, t, distance: distance(point, hit) };
}

/** Tường gần một điểm nhất, kèm điểm chiếu trên tường và góc của tường. Dùng để đặt cửa / cửa sổ lên tường. */
export function nearestWall(walls: Wall[], point: Point): { wall: Wall; point: Point; rotation: number; distance: number } | null {
  let best: { wall: Wall; point: Point; rotation: number; distance: number } | null = null;
  for (const wall of walls) {
    const hit = project(point, wall.a, wall.b);
    if (!best || hit.distance < best.distance) best = { wall, point: hit.point, rotation: angleOf(wall.a, wall.b), distance: hit.distance };
  }
  return best;
}

/** Đầu mút tường gần một điểm nhất trong bán kính `radius` (bỏ qua tường `exceptId`). Dùng để bắt dính khi vẽ tường. */
export function nearestEndpoint(walls: Wall[], point: Point, radius: number, exceptId?: string): Point | null {
  let best: Point | null = null;
  let bestDistance = radius;
  for (const wall of walls) {
    if (wall.id === exceptId) continue;
    for (const end of [wall.a, wall.b]) {
      const d = distance(point, end);
      if (d <= bestDistance) [best, bestDistance] = [end, d];
    }
  }
  return best;
}

export const newId = (prefix: string) => `${prefix}-${Date.now().toString(36)}${Math.random().toString(36).slice(2, 6)}`;

/** Mã phòng kế tiếp theo mã tầng: L2-RM-01, L2-RM-02… (không trùng mã đang có). */
export function nextRoomCode(rooms: { code: string }[], floorCode: string) {
  for (let n = 1; ; n++) {
    const code = `${floorCode}-RM-${String(n).padStart(2, "0")}`;
    if (!rooms.some((room) => room.code === code)) return code;
  }
}

export function formatSize(bytes: number) {
  return bytes >= 1_048_576 ? `${(bytes / 1_048_576).toFixed(1)} MB` : `${Math.max(1, Math.round(bytes / 1024))} KB`;
}

/** Co giãn toàn bộ mặt bằng theo một hệ số (đổi kích thước thực của ảnh bản vẽ). */
export function scalePlan(plan: Plan, factor: number): Plan {
  const p = (point: Point): Point => ({ x: round2(point.x * factor), y: round2(point.y * factor) });
  return {
    ...plan,
    width: round2(plan.width * factor),
    height: round2(plan.height * factor),
    walls: plan.walls.map((wall) => ({ ...wall, a: p(wall.a), b: p(wall.b) })),
    markers: plan.markers.map((marker) => ({ ...marker, ...p(marker), width: round2(marker.width * factor) })),
    rooms: plan.rooms.map((room) => ({ ...room, points: room.points.map(p) })),
    columns: plan.columns.map((column) => ({ ...column, points: column.points.map(p) })),
  };
}

/** Phòng cần gán gian hàng: nơi khách muốn tới (không tính lối đi chung và vùng không vào được). */
export const needsPoi = (room: Room) => room.role !== "transit" && room.role !== "blocked";
