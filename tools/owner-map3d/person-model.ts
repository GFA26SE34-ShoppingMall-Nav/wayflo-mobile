// Ported from wayflo-frontend origin/main 77eb5e8; data/placement comes from the native bridge.
import type * as THREE from "three";
import { Kit } from "./event-models.ts";

const SKIN = "#f2b78d", HAIR = "#3b2a22", SHIRT = "#2563eb", SLEEVE = "#1d4ed8", TROUSERS = "#334155", SHOE = "#f8fafc", BAG = "#f59e0b";
let built: THREE.BufferGeometry | null = null;

/** Người đang bước đi, cao 1,75 m, z hướng lên, bàn chân ở z = 0, mặt quay về -y. Dựng một lần rồi dùng lại. */
export function personModel(): THREE.BufferGeometry {
  if (built) return built;
  const k = new Kit();
  // chân: chân trái (x âm) bước tới, chân phải đẩy sau
  k.rod([-0.1, 0, 0.88], [-0.11, -0.14, 0.48], 0.085, TROUSERS).rod([-0.11, -0.14, 0.48], [-0.11, -0.2, 0.1], 0.068, TROUSERS).ball(0.082, [-0.11, -0.14, 0.48], TROUSERS);
  k.rod([0.1, 0, 0.88], [0.11, 0.06, 0.48], 0.085, TROUSERS).rod([0.11, 0.06, 0.48], [0.11, 0.26, 0.16], 0.068, TROUSERS).ball(0.082, [0.11, 0.06, 0.48], TROUSERS);
  k.box([0.13, 0.28, 0.09], [-0.11, -0.25, 0.05], SHOE).box([0.13, 0.28, 0.09], [0.11, 0.24, 0.1], SHOE, [0.5, 0, 0]);
  // thân: hông, áo, vai
  k.tube(0.19, 0.18, 0.18, [0, 0, 0.9], TROUSERS, 18).tube(0.25, 0.19, 0.46, [0, 0, 1.2], SHIRT, 18).ball(0.235, [0, 0, 1.4], SHIRT, 0.42, "solid", 16);
  // tay: vung ngược với chân
  k.ball(0.085, [-0.27, 0, 1.4], SLEEVE).rod([-0.27, 0, 1.4], [-0.33, 0.14, 1.14], 0.07, SLEEVE).rod([-0.33, 0.14, 1.14], [-0.33, 0.12, 0.92], 0.052, SKIN).ball(0.065, [-0.33, 0.11, 0.88], SKIN);
  k.ball(0.085, [0.27, 0, 1.4], SLEEVE).rod([0.27, 0, 1.4], [0.33, -0.13, 1.16], 0.07, SLEEVE).rod([0.33, -0.13, 1.16], [0.31, -0.3, 1.02], 0.052, SKIN).ball(0.065, [0.31, -0.34, 1], SKIN);
  // ba lô
  k.box([0.32, 0.15, 0.4], [0, 0.26, 1.22], BAG).box([0.24, 0.05, 0.16], [0, 0.35, 1.13], "#d97706");
  // đầu
  k.tube(0.07, 0.08, 0.1, [0, 0, 1.49], SKIN, 12).ball(0.155, [0, -0.01, 1.63], SKIN, 1.1, "solid", 18).ball(0.168, [0, 0.03, 1.67], HAIR, 1, "solid", 18).ball(0.03, [0, -0.165, 1.61], SKIN);
  for (const x of [-0.055, 0.055]) k.ball(0.02, [x, -0.148, 1.65], "#1f2937");
  built = k.finish(1, 1, 1.82).solid!;
  return built;
}
