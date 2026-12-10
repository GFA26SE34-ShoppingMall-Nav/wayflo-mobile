import { Kit, type EventModel } from "./event-models";
import type { BuildingDoor } from "./storefront-doors";

// Mô hình cửa ra vào của toà nhà. Đơn vị mét, z hướng lên, mặt ngoài quay về -y, tâm ngưỡng cửa ở gốc. `tall` co giãn độ cao
// cùng tường; `flat` (bậc thềm, thảm) nằm sát sàn và giữ nguyên độ cao.

const FRAME = "#2b3442", STEEL = "#b8c1cd", GLASS = "#8fc3e8", STONE = "#d5dbe4", STEP = "#b9c2ce", MAT = "#4a5261", BRAND = "#1556d6", EXIT = "#15803d";
export type EntranceModel = { tall: EventModel; flat: EventModel };

/** Một khung kính: bốn thanh viền và tấm kính ở giữa. */
function pane(k: Kit, x: number, y: number, bottom: number, width: number, height: number, bar = 0.07, color = FRAME) {
  const mid = bottom + height / 2;
  for (const s of [-1, 1]) k.box([bar, 0.07, height], [x + s * (width / 2 - bar / 2), y, mid], color);
  for (const z of [bottom + bar / 2, bottom + height - bar / 2]) k.box([width, 0.07, bar], [x, y, z], color);
  return k.box([width - bar, 0.025, height - bar], [x, y, mid], GLASS, undefined, "clear");
}

/** Cửa kính trượt tự động: cánh cố định hai bên, hai cánh trượt ở giữa, dầm che máy, kính phía trên. */
function sliding(door: BuildingDoor, canopy: boolean): EntranceModel {
  const k = new Kit(), flat = new Kit(), { width: w, height: h } = door, outside = door.kind === "main";
  const leaf = Math.min(2.5, h * 0.66), beam = Math.min(0.55, h * 0.16), post = 0.16, clearW = w - post * 2;
  for (const s of [-1, 1]) k.box([post, 0.34, h], [s * (w / 2 - post / 2), 0, h / 2], FRAME);
  k.box([w, 0.34, 0.14], [0, 0, h - 0.07], FRAME).box([w, 0.42, beam], [0, 0, leaf + beam / 2], FRAME).box([w, 0.44, 0.05], [0, 0, leaf + beam], STEEL);
  const upper = h - 0.14 - leaf - beam, panes = Math.max(2, Math.round(clearW / 1.1));
  if (upper > 0.25) for (let i = 0; i < panes; i++) pane(k, -clearW / 2 + (clearW / panes) * (i + 0.5), 0, leaf + beam, clearW / panes, upper, 0.06);
  // cánh: 24% hai bên cố định (lùi vào trong), hai cánh giữa trượt
  const side = clearW * 0.24, slide = (clearW - side * 2) / 2;
  for (const s of [-1, 1]) {
    const x = s * (clearW / 2 - side / 2), sx = s * (slide / 2 + 0.012);
    pane(k, x, 0.06, 0.02, side, leaf - 0.02);
    pane(k, sx, -0.06, 0.02, slide, leaf - 0.02, 0.08, STEEL);
    for (const z of [0.95, 1.15]) k.box([slide - 0.16, 0.035, 0.06], [sx, -0.06, z], "#ffffff");
    for (const y of [-0.17, 0.05]) k.rod([s * 0.2, y, 0.75], [s * 0.2, y, 1.65], 0.03, STEEL).rod([s * 0.2, y, 0.85], [s * 0.2, -0.06, 0.85], 0.02, STEEL).rod([s * 0.2, y, 1.55], [s * 0.2, -0.06, 1.55], 0.02, STEEL);
  }
  for (const y of [-0.26, 0.26]) k.box([0.34, 0.1, 0.1], [0, y, leaf + 0.02], "#111827").ball(0.03, [0, y * 1.2, leaf + 0.02], "#4ade80", 1, "glow", 6);
  flat.box([clearW, 0.4, 0.03], [0, 0, 0.015], STEEL).box([clearW * 0.82, 1.2, 0.025], [0, 0.95, 0.0125], MAT);
  if (outside) {
    const signW = Math.min(w * 0.6, 2.4);
    // Có mái che thì bảng nằm ở mép trước của mái, nếu không mái lấp mất chữ.
    k.sign({ text: "LỐI VÀO", at: canopy ? [0, -1.26, h - 0.02] : [0, -0.27, leaf + beam / 2], width: signW, height: canopy ? 0.62 : beam * 0.86, background: BRAND, color: "#ffffff", back: canopy ? 0.12 : 0.05 });
    k.sign({ text: "LỐI RA", at: [0, 0.22, leaf + beam / 2], width: signW, height: beam * 0.86, background: BRAND, color: "#ffffff", back: 0.05 });
    if (canopy) {
      // mái che kính: dầm viền, thanh đỡ chéo
      const cw = w + 0.9, depth = 1.15, z = h - 0.1;
      k.box([cw, 0.09, 0.14], [0, -depth, z], FRAME).box([cw, 0.09, 0.14], [0, -0.12, z], FRAME).box([cw, depth, 0.03], [0, -depth / 2, z + 0.05], GLASS, undefined, "clear");
      const ribs = Math.max(2, Math.round(cw / 1.2));
      for (let i = 0; i <= ribs; i++) k.box([0.07, depth, 0.12], [-cw / 2 + (cw / ribs) * i, -depth / 2, z], FRAME);
      for (const s of [-1, 1]) k.rod([s * (w / 2 - 0.08), -0.16, h * 0.66], [s * (w / 2 - 0.08), -depth * 0.8, z - 0.05], 0.045, STEEL);
      // thềm hai bậc và thảm
      flat.box([w + 1.2, 1.5, 0.5], [0, -0.82, -0.27], STONE).box([w + 1.9, 2.1, 0.32], [0, -1.02, -0.52], STEP).box([clearW * 0.82, 1, 0.025], [0, -0.75, -0.005], MAT);
      for (const s of [-1, 1]) {
        const x = s * (w / 2 + 0.3);
        flat.box([0.46, 0.46, 0.5], [x, -0.45, 0.22], "#e7ebf1").box([0.5, 0.5, 0.06], [x, -0.45, 0.49], FRAME).ball(0.3, [x, -0.45, 0.74], "#3f9a4f", 1.1).ball(0.2, [x + 0.12, -0.5, 0.95], "#4fae5f").ball(0.18, [x - 0.12, -0.4, 0.92], "#378a48");
      }
    }
  }
  return { tall: k.finish(w, 1, h), flat: flat.finish(w, 1, 0) };
}

/** Cửa thoát hiểm hai cánh: cánh thép có ô kính nhìn, thanh đẩy ngang, đèn chỉ dẫn xanh. */
function exit(door: BuildingDoor, canopy: boolean): EntranceModel {
  const k = new Kit(), flat = new Kit(), { width: w, height: h } = door, leaf = Math.min(2.3, h * 0.66), post = 0.12, half = (w - post * 2) / 2;
  for (const s of [-1, 1]) {
    const x = s * (half / 2);
    k.box([post, 0.28, leaf + 0.12], [s * (w / 2 - post / 2), 0, (leaf + 0.12) / 2], FRAME).box([half - 0.02, 0.08, leaf], [x, 0, leaf / 2], "#9aa5b4").box([half * 0.36, 0.1, leaf * 0.32], [x + s * half * 0.12, 0, leaf * 0.72], "#334155").box([half * 0.28, 0.11, leaf * 0.28], [x + s * half * 0.12, 0, leaf * 0.72], "#a9d3ef");
    k.box([half * 0.82, 0.06, 0.08], [x, 0.09, leaf * 0.44], "#c81e1e").box([half * 0.3, 0.03, 0.26], [x, -0.05, 0.22], STEEL).rod([s * 0.1, -0.1, leaf * 0.4], [s * 0.1, -0.1, leaf * 0.54], 0.025, STEEL);
  }
  // phần tường trên cửa
  k.box([w, 0.24, 0.12], [0, 0, leaf + 0.06], FRAME).box([w, 0.2, h - leaf - 0.12], [0, 0, leaf + 0.12 + (h - leaf - 0.12) / 2], "#e2e5e9");
  k.sign({ text: "THOÁT HIỂM", at: [0, -0.2, leaf + 0.45], width: Math.min(w * 0.8, 1.6), height: 0.42, background: EXIT, color: "#ffffff", back: 0.4 });
  flat.box([w, 0.34, 0.03], [0, 0, 0.015], STEEL);
  if (canopy) flat.box([w + 0.6, 1.1, 0.5], [0, -0.62, -0.27], STONE);
  return { tall: k.finish(w, 1, h), flat: flat.finish(w, 1, 0) };
}

/** `canopy`: dựng mái che kính và thềm (bỏ khi nhìn từ ngoài, lúc đó đã có mái và quảng trường riêng). */
export const entranceModel = (door: BuildingDoor, canopy: boolean) => (door.kind === "exit" ? exit(door, canopy) : sliding(door, canopy));
