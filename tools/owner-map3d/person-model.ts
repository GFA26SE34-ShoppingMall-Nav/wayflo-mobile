// Ported from wayflo-frontend develop a7f2f74.
import * as THREE from "three";
import { RoundedBoxGeometry } from "three/examples/jsm/geometries/RoundedBoxGeometry.js";
import { Kit } from "./event-models.ts";

// Màu dữ liệu trong cảnh three.js. Khách đi mua sắm: áo thun xanh (hợp màu đường chỉ dẫn), quần jean, giày trắng, tóc nâu sẫm,
// tay xách giỏ mua sắm nhựa đỏ có hàng bên trong.
const SKIN = "#efc3a0", HAIR = "#4a2f22", HAIR_DEEP = "#35201a", EYE = "#1f2937", MOUTH = "#a15a52";
const SHIRT = "#3b82f6", SHIRT_TRIM = "#ffffff", JEANS = "#3d5a8c", SHOE = "#ffffff", SOLE = "#cbd5e1";
const BASKET = "#dc2626", BASKET_RIM = "#ef4444", BASKET_DEEP = "#b91c1c", HANDLE = "#b91c1c";
const GOODS = ["#22c55e", "#facc15", "#3b82f6", "#f97316"];
type Vec = [number, number, number];
let built: THREE.BufferGeometry | null = null;

const mid = (a: Vec, b: Vec): Vec => [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (a[2] + b[2]) / 2];

/** Khúc tay / chân bo tròn hai đầu nối hai điểm. */
function limb(k: Kit, a: Vec, b: Vec, radius: number, color: string) {
  const from = new THREE.Vector3(...a), to = new THREE.Vector3(...b), way = to.clone().sub(from);
  const geometry = new THREE.CapsuleGeometry(radius, Math.max(way.length() - radius, 0.001), 6, 14);
  geometry.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), way.clone().normalize()));
  const middle = from.add(to).multiplyScalar(0.5);
  return k.add(geometry, [middle.x, middle.y, middle.z], color);
}

/** Giày bo tròn, mũi giày quay về -y, đế xám nhạt. */
function shoe(k: Kit, at: Vec, tilt: number) {
  k.add(new RoundedBoxGeometry(0.14, 0.26, 0.1, 3, 0.045), at, SHOE, [tilt, 0, 0]);
  k.add(new RoundedBoxGeometry(0.145, 0.265, 0.03, 2, 0.012), [at[0], at[1], at[2] - 0.045], SOLE, [tilt, 0, 0]);
}

/**
 * Giỏ mua sắm nhựa cầm tay (như giỏ ở siêu thị): đáy, bốn thành mỏng có khe ngang, viền miệng, hai quai từ giữa hai thành dài
 * lên tới bàn tay, vài món hàng nhô lên khỏi miệng giỏ. Thành dài dọc theo hướng đi (trục y).
 */
function basket(k: Kit, at: Vec, size: Vec, hand: Vec) {
  const [w, d, h] = size, [x, y, z] = at, t = 0.012, bottom = z - h / 2;
  k.box([w, d, t], [x, y, bottom + t / 2], BASKET_DEEP);
  for (const side of [-1, 1]) {
    k.box([t, d, h], [x + side * (w / 2 - t / 2), y, z], BASKET);
    k.box([w, t, h], [x, y + side * (d / 2 - t / 2), z], BASKET);
    // khe ngang trên thành dài (màu sẫm, hơi lồi ra ngoài)
    for (const level of [-0.18, 0.12]) k.box([0.004, d * 0.78, h * 0.14], [x + side * (w / 2 + 0.001), y, z + level * h], BASKET_DEEP);
  }
  // viền miệng giỏ
  for (const side of [-1, 1]) {
    k.box([0.02, d + 0.016, 0.022], [x + side * (w / 2), y, z + h / 2], BASKET_RIM);
    k.box([w + 0.016, 0.02, 0.022], [x, y + side * (d / 2), z + h / 2], BASKET_RIM);
  }
  // quai: từ giữa mỗi thành dài lên bàn tay
  for (const side of [-1, 1]) k.rod([x + side * (w / 2), y, z + h / 2 + 0.005], [hand[0], hand[1], hand[2] - 0.025], 0.011, HANDLE);
  // hàng trong giỏ: hộp, chai, hộp nhỏ
  k.add(new RoundedBoxGeometry(w * 0.5, d * 0.3, h * 0.95, 2, 0.008), [x - w * 0.14, y - d * 0.22, z + h * 0.05], GOODS[0]);
  k.tube(0.028, 0.03, h * 1.2, [x + w * 0.16, y - d * 0.05, z + h * 0.15], GOODS[1], 12).tube(0.012, 0.016, 0.05, [x + w * 0.16, y - d * 0.05, z + h * 0.78], "#ffffff", 8);
  k.add(new RoundedBoxGeometry(w * 0.55, d * 0.28, h * 0.75, 2, 0.008), [x - w * 0.08, y + d * 0.22, z - h * 0.02], GOODS[2]);
  k.add(new RoundedBoxGeometry(w * 0.3, d * 0.18, h * 0.6, 2, 0.006), [x + w * 0.2, y + d * 0.25, z - h * 0.1], GOODS[3]);
}

/**
 * Khách đi mua sắm, tỉ lệ người thật (đầu khoảng 1/7 chiều cao), dáng đang bước, tay phải xách giỏ mua sắm. Cao 1,82
 * đơn vị (RoutePerson co về chiều cao thật), z hướng lên, bàn chân ở z = 0, mặt quay về -y. Dựng một lần.
 */
export function personModel(): THREE.BufferGeometry {
  if (built) return built;
  const k = new Kit();
  // chân: chân trái (x âm) bước tới, chân phải đẩy sau; quần jean
  limb(k, [-0.1, 0, 0.9], [-0.1, -0.14, 0.5], 0.085, JEANS);
  limb(k, [-0.1, -0.14, 0.5], [-0.1, -0.18, 0.12], 0.07, JEANS);
  limb(k, [0.1, 0, 0.9], [0.1, 0.09, 0.5], 0.085, JEANS);
  limb(k, [0.1, 0.09, 0.5], [0.1, 0.25, 0.18], 0.07, JEANS);
  shoe(k, [-0.1, -0.25, 0.06], 0);
  shoe(k, [0.1, 0.21, 0.12], 0.55);
  // hông, áo thun, viền cổ áo trắng
  k.ball(0.19, [0, 0, 0.93], JEANS, 0.6, "solid", 20);
  k.add(new RoundedBoxGeometry(0.42, 0.25, 0.52, 4, 0.11), [0, 0, 1.2], SHIRT);
  k.ring(0.07, 0.018, [0, 0, 1.455], SHIRT_TRIM);
  // tay trái vung về trước theo nhịp bước; tay phải buông xuống xách giỏ
  const leftShoulder: Vec = [-0.225, 0, 1.4], leftElbow: Vec = [-0.27, -0.12, 1.15], leftHand: Vec = [-0.26, -0.22, 0.95];
  k.ball(0.075, leftShoulder, SHIRT, 1, "solid", 14);
  limb(k, leftShoulder, mid(leftShoulder, leftElbow), 0.07, SHIRT);
  limb(k, mid(leftShoulder, leftElbow), leftElbow, 0.05, SKIN);
  limb(k, leftElbow, leftHand, 0.046, SKIN);
  k.ball(0.052, leftHand, SKIN, 1.2, "solid", 12);
  const rightShoulder: Vec = [0.225, 0, 1.4], rightElbow: Vec = [0.28, 0.03, 1.13], rightHand: Vec = [0.3, 0.02, 0.92];
  k.ball(0.075, rightShoulder, SHIRT, 1, "solid", 14);
  limb(k, rightShoulder, mid(rightShoulder, rightElbow), 0.07, SHIRT);
  limb(k, mid(rightShoulder, rightElbow), rightElbow, 0.05, SKIN);
  limb(k, rightElbow, rightHand, 0.046, SKIN);
  k.ball(0.052, rightHand, SKIN, 1.2, "solid", 12);
  // giỏ mua sắm treo dưới tay phải
  basket(k, [0.34, 0.02, 0.62], [0.22, 0.36, 0.2], rightHand);
  // cổ, đầu hơi thuôn, tai
  k.tube(0.052, 0.058, 0.09, [0, 0, 1.5], SKIN, 14);
  k.ball(0.12, [0, -0.005, 1.64], SKIN, 1.15, "solid", 28);
  for (const x of [-0.12, 0.12]) k.ball(0.024, [x, 0.005, 1.635], SKIN, 1.3, "solid", 10);
  // tóc ngắn: phủ đỉnh và sau đầu, mái ngắn phía trước
  k.ball(0.127, [0, 0.022, 1.675], HAIR, 1.03, "solid", 28);
  k.ball(0.075, [0.01, -0.075, 1.745], HAIR_DEEP, 0.45, "solid", 14);
  // mặt: mắt nhỏ, lông mày, mũi, miệng
  for (const x of [-0.042, 0.042]) {
    k.ball(0.012, [x, -0.117, 1.655], EYE, 1.2, "solid", 10);
    k.box([0.034, 0.008, 0.008], [x, -0.115, 1.685], HAIR_DEEP);
  }
  k.ball(0.017, [0, -0.128, 1.618], SKIN, 1.2, "solid", 10);
  k.box([0.036, 0.008, 0.007], [0, -0.118, 1.578], MOUTH);
  built = k.finish(1, 1, 1.82).solid!;
  return built;
}
