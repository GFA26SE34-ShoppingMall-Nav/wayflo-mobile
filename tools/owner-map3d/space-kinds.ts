import type { Space } from "@/lib/api/floor-maps";

// Phân loại phòng để tô màu và ghi chú.

export type SpaceKind = "room" | "restroom" | "core" | "circulation" | "fixture" | "other";

export const kindOrder: SpaceKind[] = ["room", "circulation", "restroom", "core", "fixture", "other"];

export const kindLabels: Record<SpaceKind, string> = {
  room: "Phòng",
  circulation: "Lối đi",
  restroom: "Vệ sinh",
  core: "Thang",
  fixture: "Quầy, cột",
  other: "Khác",
};

const kinds: Record<string, SpaceKind> = {
  room: "room",
  corridor: "circulation",
  lobby: "circulation",
  restroom: "restroom",
  stair: "core",
  lift_shaft: "core",
  escalator: "core",
  // Vật cản cố định trên sàn: vẽ đặc như cột, không phải phòng.
  counter: "fixture",
  column: "fixture",
};

/** Tên loại hiển thị cho từng `spaceType` của AI. */
const typeLabels: Record<string, string> = {
  room: "Phòng",
  corridor: "Hành lang",
  lobby: "Sảnh",
  restroom: "Nhà vệ sinh",
  stair: "Cầu thang",
  lift_shaft: "Thang máy",
  escalator: "Thang cuốn",
  duct: "Hộp kỹ thuật",
  void: "Khoảng trống",
  column: "Cột",
  counter: "Quầy",
  unknown: "Chưa rõ",
};

export const spaceKind = (space: Pick<Space, "spaceType">): SpaceKind => kinds[space.spaceType ?? ""] ?? "other";

export const spaceTypeLabel = (space: Pick<Space, "spaceType">) => (space.spaceType ? (typeLabels[space.spaceType] ?? space.spaceType) : "Chưa rõ");

/** Tên hiển thị của phòng: AI không đặt tên phòng nên dùng mã của nó. */
export const spaceTitle = (space: Pick<Space, "name" | "engineKey">) => space.name ?? `Phòng ${space.engineKey.split(":").pop()}`;

const categoryKinds: Record<string, SpaceKind> = {
  room: "room", shop: "room", storage: "room", office: "room", kitchen: "room", nonpublic: "room",
  restroom: "restroom",
  corridor: "circulation", lobby: "circulation",
  elevator: "core", stair: "core", escalator: "core",
  counter: "fixture", column: "fixture",
};

export const kindOfCategory = (category: string): SpaceKind => categoryKinds[category] ?? "other";

/** Tên loại phòng hiển thị khi sửa. */
export const categoryLabels: Record<string, string> = {
  room: "Phòng", shop: "Cửa hàng", restroom: "Nhà vệ sinh", storage: "Kho", office: "Văn phòng", kitchen: "Bếp",
  nonpublic: "Phòng nhân viên",
  corridor: "Hành lang", lobby: "Sảnh", elevator: "Thang máy", stair: "Cầu thang", escalator: "Thang cuốn",
  void: "Khoảng trống", atrium: "Giếng trời", unknown: "Chưa rõ",
};

/** CSS tô và viền của một nhóm phòng (biến màu của khu Owner). */
const cssName = (kind: SpaceKind) => (kind === "room" ? "retail" : kind === "circulation" ? "service" : kind === "restroom" ? "wc" : kind);
export const kindFill = (kind: SpaceKind) => `var(--room-${cssName(kind)})`;
export const kindStroke = (kind: SpaceKind) => `var(--stroke-${cssName(kind)})`;
