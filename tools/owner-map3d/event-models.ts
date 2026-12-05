// Ported from wayflo-frontend origin/main 77eb5e8; data/placement comes from the native bridge.
import * as THREE from "three";
import { mergeGeometries } from "three/examples/jsm/utils/BufferGeometryUtils.js";
import type { Geometry, Space } from "@/lib/api/floor-maps";
import type { EventPlacement } from "./event-placements";

// Mô hình 3D của sự kiện, theo nơi đặt: `store` (quầy sự kiện trong gian hàng) và `hall` (sân khấu, sự kiện đặt theo vị trí).
// Đơn vị mét, z hướng lên, mặt trước quay về -y. Mỗi mô hình gộp còn tối đa ba khối (đặc, phát sáng, trong suốt) với màu
// theo đỉnh, nên mỗi sự kiện chỉ tốn vài lệnh vẽ.

export type EventVenue = "store" | "hall";
type Vec = [number, number, number];
type Layer = "solid" | "glow" | "clear";
export type EventSign = { text: string; at: Vec; width: number; height: number; background: string; color: string; /** Mặt sau của bảng cách mặt trước bao xa (mét). */ back?: number };
export type EventModel = { solid: THREE.BufferGeometry | null; glow: THREE.BufferGeometry | null; clear: THREE.BufferGeometry | null; signs: EventSign[]; width: number; depth: number; top: number };

/** Màu nhận diện theo nơi đặt (màu dữ liệu trong cảnh three.js): nhãn và điểm nhấn của mô hình. */
export const eventPaint: Record<EventVenue, { main: string; deep: string; soft: string; accent: string }> = {
  store: { main: "#e11d48", deep: "#9f1239", soft: "#ffe4e6", accent: "#fbbf24" },
  hall: { main: "#6d28d9", deep: "#3b1d78", soft: "#ede9fe", accent: "#f472b6" },
};

const WOOD = "#b98552", DARK = "#1f2430", STEEL = "#9aa3b2", WHITE = "#f8fafc", GOLD = "#d9a520", LEAF = "#3f9a4f";

/** Bộ dựng khối nhỏ (dùng chung cho mô hình sự kiện và cửa ra vào toà nhà). */
export class Kit {
  private parts: Record<Layer, THREE.BufferGeometry[]> = { solid: [], glow: [], clear: [] };
  signs: EventSign[] = [];
  private tint = new THREE.Color();

  add(geometry: THREE.BufferGeometry, at: Vec, color: string, turn: Vec = [0, 0, 0], layer: Layer = "solid") {
    const part = geometry.index ? geometry.toNonIndexed() : geometry;
    part.deleteAttribute("uv");
    part.applyMatrix4(new THREE.Matrix4().compose(new THREE.Vector3(...at), new THREE.Quaternion().setFromEuler(new THREE.Euler(...turn)), new THREE.Vector3(1, 1, 1)));
    this.tint.set(color);
    const count = part.attributes.position.count;
    const colors = new Float32Array(count * 3);
    for (let i = 0; i < count; i++) colors.set([this.tint.r, this.tint.g, this.tint.b], i * 3);
    part.setAttribute("color", new THREE.BufferAttribute(colors, 3));
    this.parts[layer].push(part);
    return this;
  }
  box(size: Vec, at: Vec, color: string, turn?: Vec, layer?: Layer) { return this.add(new THREE.BoxGeometry(...size), at, color, turn, layer); }
  /** Trụ đứng (r trên, r dưới, cao). */
  tube(top: number, bottom: number, height: number, at: Vec, color: string, sides = 14, turn?: Vec, layer?: Layer) { return this.add(new THREE.CylinderGeometry(top, bottom, height, sides).rotateX(Math.PI / 2), at, color, turn, layer); }
  ball(radius: number, at: Vec, color: string, stretch = 1, layer?: Layer, round = 10) { return this.add(new THREE.SphereGeometry(radius, round, Math.ceil(round * 0.7)).scale(1, 1, stretch), at, color, undefined, layer); }
  ring(radius: number, thick: number, at: Vec, color: string, turn?: Vec, arc = Math.PI * 2) { return this.add(new THREE.TorusGeometry(radius, thick, 8, 24, arc), at, color, turn); }
  /** Thanh nối hai điểm. */
  rod(a: Vec, b: Vec, thick: number, color: string) {
    const from = new THREE.Vector3(...a), to = new THREE.Vector3(...b), way = to.clone().sub(from);
    const geometry = new THREE.CylinderGeometry(thick, thick, way.length(), 6);
    geometry.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), way.clone().normalize()));
    const middle = from.add(to).multiplyScalar(0.5);
    return this.add(geometry, [middle.x, middle.y, middle.z], color);
  }
  /** Ngôi sao năm cánh dựng đứng, mặt quay về -y và +y. */
  star(radius: number, thick: number, at: Vec, color: string, layer?: Layer) {
    const shape = new THREE.Shape();
    for (let i = 0; i < 10; i++) {
      const r = i % 2 ? radius * 0.42 : radius, a = Math.PI / 2 + (i * Math.PI) / 5;
      if (i) shape.lineTo(Math.cos(a) * r, Math.sin(a) * r); else shape.moveTo(Math.cos(a) * r, Math.sin(a) * r);
    }
    return this.add(new THREE.ExtrudeGeometry(shape, { depth: thick, bevelEnabled: false }).translate(0, 0, -thick / 2), at, color, [Math.PI / 2, 0, 0], layer);
  }
  sign(sign: EventSign) { this.signs.push(sign); return this; }

  base(width: number, depth: number, color: string, trim: string) {
    return this.box([width, depth, 0.1], [0, 0, 0.05], color).box([width + 0.14, depth + 0.14, 0.05], [0, 0, 0.025], trim);
  }
  /** Cột inox và dây nhung. */
  rope(points: [number, number][], color: string) {
    points.forEach(([x, y], index) => {
      this.tube(0.14, 0.17, 0.05, [x, y, 0.12], GOLD).tube(0.035, 0.035, 0.85, [x, y, 0.55], GOLD, 8).ball(0.07, [x, y, 1], GOLD);
      const next = points[index + 1];
      if (next) this.rod([x, y, 0.9], [(x + next[0]) / 2, (y + next[1]) / 2, 0.68], 0.035, color).rod([(x + next[0]) / 2, (y + next[1]) / 2, 0.68], [next[0], next[1], 0.9], 0.035, color);
    });
    return this;
  }
  gift(x: number, y: number, size: number, color: string, ribbon: string, z = 0.1) {
    const h = size * 0.85;
    return this.box([size, size, h], [x, y, z + h / 2], color).box([size * 1.08, size * 1.08, h * 0.22], [x, y, z + h * 0.94], color)
      .box([size * 0.18, size * 1.1, h * 1.06], [x, y, z + h * 0.54], ribbon).box([size * 1.1, size * 0.18, h * 1.06], [x, y, z + h * 0.54], ribbon)
      .ring(size * 0.17, size * 0.055, [x - size * 0.18, y, z + h * 1.2], ribbon, [Math.PI / 2, 0.5, 0]).ring(size * 0.17, size * 0.055, [x + size * 0.18, y, z + h * 1.2], ribbon, [Math.PI / 2, -0.5, 0]).ball(size * 0.09, [x, y, z + h * 1.1], ribbon);
  }
  bag(x: number, y: number, size: number, color: string, z = 0.1) {
    return this.box([size, size * 0.5, size * 1.15], [x, y, z + size * 0.575], color).box([size * 1.02, size * 0.52, size * 0.14], [x, y, z + size * 1.08], WHITE)
      .ring(size * 0.24, size * 0.035, [x, y - size * 0.26, z + size * 1.15], DARK, [Math.PI / 2, 0, 0], Math.PI);
  }
  speaker(x: number, y: number, z: number, height = 1.5) {
    this.box([0.62, 0.55, height], [x, y, z + height / 2], DARK);
    for (const t of [0.28, 0.72]) this.tube(0.22, 0.22, 0.05, [x, y - 0.29, z + height * t], STEEL, 18, [Math.PI / 2, 0, 0]).tube(0.15, 0.15, 0.06, [x, y - 0.3, z + height * t], "#3b4252", 18, [Math.PI / 2, 0, 0]);
    return this;
  }
  truss(halfWidth: number, y: number, height: number, color = STEEL) {
    for (const x of [-halfWidth, halfWidth]) {
      for (const dx of [-0.11, 0.11]) this.rod([x + dx, y, 0.1], [x + dx, y, height], 0.035, color);
      for (let z = 0.3; z < height - 0.2; z += 0.42) this.rod([x - 0.11, y, z], [x + 0.11, y, z + 0.42], 0.02, color);
      this.box([0.5, 0.5, 0.06], [x, y, 0.13], DARK);
    }
    for (const dz of [0, 0.24]) this.rod([-halfWidth, y, height - dz], [halfWidth, y, height - dz], 0.035, color);
    for (let x = -halfWidth; x < halfWidth - 0.2; x += 0.42) this.rod([x, y, height - 0.24], [x + 0.42, y, height], 0.02, color);
    return this;
  }
  spotlight(x: number, y: number, z: number, color: string, lean: number) {
    return this.tube(0.1, 0.14, 0.3, [x, y, z - 0.18], DARK, 12, [-0.35, -lean, 0]).tube(0.11, 0.11, 0.03, [x + lean * 0.1, y - 0.05, z - 0.34], color, 12, [-0.35, -lean, 0], "glow")
      .tube(0.1, 0.55, 2, [x + lean * 0.55, y - 0.4, z - 1.3], color, 16, [-0.35, -lean, 0], "clear");
  }
  /** Ghế khán giả, quay về sân khấu (+y). */
  chair(x: number, y: number, color: string) {
    for (const dx of [-0.17, 0.17]) for (const dy of [-0.16, 0.16]) this.box([0.045, 0.045, 0.38], [x + dx, y + dy, 0.29], STEEL);
    return this.box([0.44, 0.42, 0.07], [x, y, 0.51], color).box([0.44, 0.06, 0.42], [x, y - 0.2, 0.78], color, [0.12, 0, 0]);
  }
  /** Banner cuốn: tấm đứng có sao và vạch chữ, hai mặt. */
  standee(x: number, y: number, height: number, main: string, accent: string) {
    this.box([0.72, 0.28, 0.07], [x, y, 0.135], STEEL).box([0.64, 0.04, height], [x, y, 0.15 + height / 2], main).box([0.66, 0.06, 0.05], [x, y, 0.15 + height], STEEL);
    this.star(0.19, 0.08, [x, y, 0.15 + height * 0.76], accent);
    for (const [z, w] of [[0.52, 0.46], [0.43, 0.36], [0.34, 0.42], [0.2, 0.26]]) this.box([w, 0.07, height * 0.045], [x, y, 0.15 + height * z], z > 0.3 ? WHITE : accent);
    return this;
  }
  plant(x: number, y: number, size = 1) {
    this.tube(0.22 * size, 0.16 * size, 0.36 * size, [x, y, 0.1 + 0.18 * size], WHITE);
    for (const [dx, dy, dz, r] of [[0, 0, 0.62, 0.28], [0.16, 0.08, 0.5, 0.2], [-0.15, 0.05, 0.52, 0.2], [0.02, -0.16, 0.5, 0.19]]) this.ball(r * size, [x + dx * size, y + dy * size, 0.1 + dz * size], LEAF);
    return this;
  }
  balloons(x: number, y: number, z: number, colors: string[]) {
    colors.forEach((color, i) => {
      const a = (i / colors.length) * Math.PI * 2, bx = x + Math.cos(a) * 0.3, by = y + Math.sin(a) * 0.25, bz = z + (i % 2) * 0.3;
      this.rod([x, y, z - 1.2], [bx, by, bz - 0.28], 0.01, WHITE).ball(0.24, [bx, by, bz], color, 1.2, "solid", 18);
    });
    return this;
  }
  finish(width: number, depth: number, top: number): EventModel {
    const merge = (layer: Layer) => {
      if (!this.parts[layer].length) return null;
      const geometry = mergeGeometries(this.parts[layer], false);
      this.parts[layer].forEach((part) => part.dispose());
      return geometry;
    };
    return { solid: merge("solid"), glow: merge("glow"), clear: merge("clear"), signs: this.signs, width, depth, top };
  }
}

/** Sự kiện đặt theo vị trí: sân khấu có màn hình, giàn đèn, loa, bục nói và hai khối ghế khán giả. */
function hallModel(): EventModel {
  const { main, deep, soft, accent } = eventPaint.hall, k = new Kit(), w = 8, d = 6.6, h = 4.1, back = 2.85, floor = 0.52;
  k.base(w, d, soft, main);
  // sân khấu: mặt gỗ, phần trước lượn tròn, dải đèn viền và bậc lên
  k.box([6.6, 2.2, 0.36], [0, 1.95, 0.28], deep).box([6.6, 2.2, 0.06], [0, 1.95, 0.49], WOOD);
  k.add(new THREE.CylinderGeometry(1.9, 1.9, 0.36, 40).rotateX(Math.PI / 2).scale(1, 0.55, 1), [0, 0.9, 0.28], deep).add(new THREE.CylinderGeometry(1.9, 1.9, 0.06, 40).rotateX(Math.PI / 2).scale(1, 0.55, 1), [0, 0.9, 0.49], WOOD);
  for (let i = 0; i <= 14; i++) { const a = Math.PI + (i / 14) * Math.PI; k.ball(0.05, [Math.cos(a) * 1.92, 0.9 + Math.sin(a) * 1.07, 0.36], "#ffe08a", 1, "glow", 6); }
  for (const s of [-1, 1]) for (let i = 0; i < 4; i++) k.ball(0.05, [s * (2.15 + i * 0.36), 0.84, 0.36], "#ffe08a", 1, "glow", 6);
  k.box([1.3, 0.34, 0.26], [0, -0.28, 0.23], main).box([1.3, 0.3, 0.14], [0, -0.58, 0.17], main);
  k.box([1.25, 2.55, 0.02], [0, -2, 0.11], "#b91c4b").box([0.05, 2.55, 0.025], [-0.63, -2, 0.112], GOLD).box([0.05, 2.55, 0.025], [0.63, -2, 0.112], GOLD);
  // giàn và màn hình
  k.truss(3.35, back, h).box([5.3, 0.14, 2.25], [0, back - 0.12, 2.35], DARK).box([5.06, 0.04, 2.02], [0, back - 0.2, 2.35], "#4c1d95", undefined, "glow");
  for (let i = 0; i < 12; i++) { const x = -2.35 + i * 0.427, bar = 0.2 + 0.42 * Math.abs(Math.sin(i * 1.7)); k.box([0.26, 0.03, bar], [x, back - 0.23, 1.36 + bar / 2], i % 3 === 0 ? accent : i % 3 === 1 ? "#a78bfa" : "#60a5fa", undefined, "glow"); }
  for (const s of [-1, 1]) k.star(0.3, 0.05, [s * 2, back - 0.24, 2.75], "#fde68a", "glow");
  k.star(0.46, 0.14, [0, back, h + 0.5], "#fbbf24", "glow").rod([0, back, h], [0, back, h + 0.2], 0.04, STEEL);
  for (let i = 0; i < 5; i++) { const t = i / 4 - 0.5; k.spotlight(t * 5.6, back - 0.25, h - 0.2, ["#f0abfc", "#93c5fd", "#fde68a"][i % 3], -t * 0.5); }
  // đồ trên sân khấu
  for (const s of [-1, 1]) k.speaker(s * 2.85, 1.35, floor, 1.75).box([0.5, 0.4, 0.28], [s * 1.95, 0.95, floor + 0.14], DARK, [-0.35, 0, 0]);
  k.box([0.62, 0.42, 1], [1.15, 1.3, floor + 0.5], main).box([0.74, 0.52, 0.06], [1.15, 1.28, floor + 1.02], WHITE, [0.2, 0, 0]).star(0.17, 0.04, [1.15, 1.07, floor + 0.58], "#fbbf24").rod([1.15, 1.3, floor + 1], [1.15, 1.12, floor + 1.36], 0.018, STEEL).ball(0.055, [1.15, 1.1, floor + 1.4], DARK);
  k.tube(0.17, 0.2, 0.04, [-0.3, 0.75, floor + 0.02], DARK).rod([-0.3, 0.75, floor], [-0.3, 0.75, floor + 1.25], 0.022, STEEL).rod([-0.3, 0.75, floor + 1.2], [-0.3, 0.54, floor + 1.34], 0.02, STEEL).ball(0.075, [-0.3, 0.5, floor + 1.36], DARK);
  // khán giả
  for (const s of [-1, 1]) for (const [row, y] of [-1.35, -2.15].entries()) for (let i = 0; i < 3; i++) k.chair(s * (1.2 + i * 0.64), y, (row + i) % 2 ? main : accent);
  for (const s of [-1, 1]) k.rope([[s * 0.95, -2.95], [s * 1.9, -2.95], [s * 2.85, -2.95]], "#8a1c2b").standee(s * 3.4, -0.55, 1.75, main, "#fbbf24").plant(s * 3.5, -2.8, 1.15).balloons(s * 3.6, 2.2, 2.9, [accent, "#fbbf24", main, WHITE]);
  return k.sign({ text: "SỰ KIỆN", at: [0, back - 0.26, 2.72], width: 2.9, height: 0.82, background: "#4c1d95", color: "#ffffff", back: 0.32 }).finish(w, d, h + 1);
}

/** Sự kiện của gian hàng: quầy sự kiện mái sọc, có banner, quà, túi mua sắm và bóng bay. */
function storeModel(): EventModel {
  const { main, deep, soft, accent } = eventPaint.store, k = new Kit(), w = 4.2, d = 3.3, back = 1.2, front = -0.35, low = 1.95, high = 2.5;
  k.base(w, d, soft, main).box([1.3, 1, 0.02], [0, -1.12, 0.11], deep).box([0.04, 1, 0.025], [-0.65, -1.12, 0.112], GOLD).box([0.04, 1, 0.025], [0.65, -1.12, 0.112], GOLD);
  // vách sau, cột và mái sọc
  k.box([2.7, 0.1, 2.2], [0, back, 1.2], WHITE).box([2.7, 0.13, 0.5], [0, back, 0.35], main).star(0.34, 0.2, [0, back, 1.5], accent);
  for (const s of [-1, 1]) k.star(0.17, 0.18, [s * 0.75, back, 1.35], main).tube(0.05, 0.05, high - 0.1, [s * 1.35, back, high / 2 + 0.05], WHITE, 10).tube(0.05, 0.05, low - 0.1, [s * 1.35, front, low / 2 + 0.05], WHITE, 10);
  const stripes = 9, sw = 3 / stripes, run = back + 0.15 - (front - 0.25), lean = Math.atan2(high - low, run), slope = Math.hypot(run, high - low), mid = (back + 0.15 + front - 0.25) / 2;
  for (let i = 0; i < stripes; i++) {
    const x = -1.5 + sw * (i + 0.5), color = i % 2 ? "#fff7f7" : main;
    k.box([sw, slope, 0.06], [x, mid, (high + low) / 2 + 0.1], color, [lean, 0, 0]).box([sw, 0.04, 0.16], [x, front - 0.25, low + 0.04], color).tube(sw / 2, sw / 2, 0.04, [x, front - 0.25, low - 0.04], color, 16, [Math.PI / 2, 0, 0]);
  }
  k.box([3.1, 0.12, 0.1], [0, back + 0.15, high + 0.12], deep);
  for (let i = 0; i < 6; i++) k.ball(0.055, [-1.2 + i * 0.48, front - 0.12, low - 0.12], "#fff3b0", 1, "glow", 8);
  // quầy và đồ trên quầy
  k.box([2.3, 0.55, 0.82], [0, front, 0.51], WHITE).box([2.32, 0.57, 0.12], [0, front, 0.2], main).box([2.44, 0.68, 0.06], [0, front, 0.95], deep).star(0.22, 0.05, [0, front - 0.29, 0.62], accent);
  for (const s of [-1, 1]) k.box([0.5, 0.02, 0.06], [s * 0.65, front - 0.285, 0.68], main).box([0.36, 0.02, 0.05], [s * 0.65, front - 0.285, 0.55], accent);
  k.gift(-0.75, front, 0.34, "#2563eb", WHITE, 0.98).gift(-0.32, front + 0.06, 0.26, accent, main, 0.98).bag(0.8, front, 0.32, "#10b981", 0.98);
  k.tube(0.16, 0.1, 0.2, [0.25, front, 1.08], WHITE, 14);
  for (let i = 0; i < 6; i++) { const a = (i / 6) * Math.PI * 2; k.ball(0.075, [0.25 + Math.cos(a) * 0.1, front + Math.sin(a) * 0.1, 1.24], i % 2 ? "#f9a8d4" : "#ffffff", 1, "solid", 8); }
  // hai bên
  k.standee(-1.72, -0.5, 1.6, main, accent).standee(1.72, -0.5, 1.6, main, accent);
  k.gift(-1.35, -1.2, 0.58, main, accent).gift(-0.98, -1.35, 0.36, "#7c3aed", WHITE).bag(1.2, -1.2, 0.5, "#ec4899").bag(1.62, -1.35, 0.4, "#f59e0b").plant(1.78, 1.2, 0.85).plant(-1.78, 1.2, 0.85);
  for (const s of [-1, 1]) k.balloons(s * 1.75, 0.45, 2.45, [main, accent, WHITE, "#f9a8d4"]);
  k.box([0.06, 0.06, 0.5], [-0.8, 0.5, high + 0.2], STEEL).box([0.06, 0.06, 0.5], [0.8, 0.5, high + 0.2], STEEL);
  return k.sign({ text: "SỰ KIỆN", at: [0, 0.45, high + 0.5], width: 2.4, height: 0.62, background: deep, color: "#fff3b0" }).finish(w, d, high + 0.85);
}

const built: Partial<Record<EventVenue, EventModel>> = {};

/** Mô hình theo nơi đặt; dựng một lần rồi dùng lại cho mọi nơi. */
export const eventModel = (venue: EventVenue): EventModel => (built[venue] ??= venue === "hall" ? hallModel() : storeModel());

const FRONT = -Math.PI / 2;

/**
 * Hướng và tỉ lệ để mô hình nằm gọn trong phòng: cạnh mô hình song song với cạnh dài nhất của phòng, mặt trước quay ra cửa
 * (không có cửa thì quay về phía thoáng nhất). Phòng thiếu hình học thì giữ nguyên cỡ.
 */
export function eventFit(geometry: Geometry | null | undefined, x: number, y: number, size: { width: number; depth: number }, venue: EventVenue, door?: { x: number; y: number }) {
  const ring = geometry?.type === "Polygon" ? geometry.coordinates[0] : geometry?.type === "MultiPolygon" ? geometry.coordinates[0]?.[0] : undefined;
  if (!ring || ring.length < 3) return { angle: 0, scale: 1 };
  let axis = 0, longest = 0;
  ring.forEach(([ax, ay], i) => {
    const [bx, by] = ring[(i + 1) % ring.length], length = Math.hypot(bx - ax, by - ay);
    if (length > longest) { longest = length; axis = Math.atan2(by - ay, bx - ax); }
  });
  /** Khoảng trống từ điểm đặt tới tường theo một hướng. */
  const clear = (angle: number) => {
    const dx = Math.cos(angle), dy = Math.sin(angle);
    let best = Infinity;
    ring.forEach(([ax, ay], i) => {
      const [bx, by] = ring[(i + 1) % ring.length], ex = bx - ax, ey = by - ay, cross = dx * ey - dy * ex;
      if (Math.abs(cross) < 1e-9) return;
      const t = ((ax - x) * ey - (ay - y) * ex) / cross, u = ((ax - x) * dy - (ay - y) * dx) / cross;
      if (t > 1e-6 && u >= -1e-6 && u <= 1 + 1e-6 && t < best) best = t;
    });
    return best;
  };
  const sides = [0, 1, 2, 3].map((i) => axis + (i * Math.PI) / 2);
  const room = sides.map(clear);
  if (room.some((value) => !Number.isFinite(value))) return { angle: 0, scale: 1 };
  const toward = (i: number) => (door ? (door.x - x) * Math.cos(sides[i]) + (door.y - y) * Math.sin(sides[i]) : room[i]);
  const front = [0, 1, 2, 3].reduce((best, i) => (toward(i) > toward(best) + 1e-6 ? i : best), 0);
  const halfDepth = Math.min(room[front], room[(front + 2) % 4]), halfWidth = Math.min(room[(front + 1) % 4], room[(front + 3) % 4]);
  const [least, most] = venue === "hall" ? [0.5, 1.5] : [0.45, 1.25];
  const scale = Math.max(least, Math.min(most, (halfWidth * 0.88) / (size.width / 2), (halfDepth * 0.88) / (size.depth / 2)));
  return { angle: sides[front] - FRONT, scale };
}

/** Sự kiện đại diện của một điểm: đang diễn ra trước, rồi tới sự kiện bắt đầu sớm nhất. */
export const leadingEvent = (events: EventPlacement["events"]) =>
  [...events].sort((a, b) => Number(b.phase === "ONGOING") - Number(a.phase === "ONGOING") || Date.parse(a.startTime) - Date.parse(b.startTime))[0];

/** Mô hình của một điểm sự kiện và cách đặt nó vào phòng (`top`: đỉnh mô hình so với sàn, mét). */
export function eventStand({ events, spaceId, x, y }: EventPlacement, spaces: Space[], doors: { spaceId?: string; x: number; y: number }[]) {
  const venue: EventVenue = leadingEvent(events).place ? "hall" : "store", model = eventModel(venue);
  const fit = eventFit(spaces.find((space) => space.spaceId === spaceId)?.geometry, x, y, model, venue, doors.find((door) => door.spaceId === spaceId));
  return { venue, model, ...fit, top: model.top * fit.scale };
}
