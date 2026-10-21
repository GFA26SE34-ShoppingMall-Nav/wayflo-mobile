import * as THREE from "three";

// Vân sàn của cảnh 3D, vẽ bằng canvas ngay trên trình duyệt (không tải ảnh, kiosk chạy không cần mạng), tạo một lần rồi
// dùng chung cho mọi tầng. Ảnh gần như trắng nên nhân với màu danh mục của phòng (màu theo đỉnh) vẫn ra đúng màu để đọc
// bản đồ; chỉ thêm ron gạch / hạt đá cho cảm giác sàn thật.

export type FloorFinish = "tile" | "terrazzo";

/** Một ảnh vân phủ bao nhiêu mét sàn (lặp lại). */
export const FINISH_SIZE: Record<FloorFinish, number> = { tile: 2.4, terrazzo: 2 };

const SIZE = 512;
const cache = new Map<FloorFinish, THREE.CanvasTexture>();

/** Số giả ngẫu nhiên cố định (cùng vân mỗi lần tải). */
function random(seed: number) {
  let value = seed;
  return () => {
    value = (value * 16807) % 2147483647;
    return (value - 1) / 2147483646;
  };
}

/** Gạch khổ lớn 1,2 m (2 × 2 viên mỗi ảnh): mỗi viên sáng tối khác nhau một chút, ron mảnh, vệt bóng nhẹ. */
function paintTile(context: CanvasRenderingContext2D) {
  const rand = random(7);
  const half = SIZE / 2;
  for (let row = 0; row < 2; row++) {
    for (let col = 0; col < 2; col++) {
      const shade = Math.round(246 + rand() * 9);
      context.fillStyle = `rgb(${shade}, ${shade}, ${Math.min(255, shade + 2)})`;
      context.fillRect(col * half, row * half, half, half);
      // vân đá rất nhạt chạy chéo trên mặt viên
      for (let i = 0; i < 5; i++) {
        context.strokeStyle = `rgba(160, 170, 185, ${0.05 + rand() * 0.05})`;
        context.lineWidth = 1 + rand() * 2;
        context.beginPath();
        const x = col * half + rand() * half;
        context.moveTo(x, row * half);
        context.bezierCurveTo(x + rand() * 80 - 40, row * half + half / 3, x + rand() * 80 - 40, row * half + (2 * half) / 3, x + rand() * 60 - 30, row * half + half);
        context.stroke();
      }
    }
  }
  // ron gạch
  context.fillStyle = "rgb(205, 211, 220)";
  for (const at of [0, half]) {
    context.fillRect(at, 0, 3, SIZE);
    context.fillRect(0, at, SIZE, 3);
  }
}

/** Đá mài terrazzo: nền sáng, hạt đá nhỏ nhiều màu nhạt. */
function paintTerrazzo(context: CanvasRenderingContext2D) {
  const rand = random(11);
  context.fillStyle = "rgb(250, 250, 249)";
  context.fillRect(0, 0, SIZE, SIZE);
  const chips = ["rgba(150, 158, 170, 0.35)", "rgba(196, 180, 160, 0.35)", "rgba(120, 130, 145, 0.25)", "rgba(210, 214, 222, 0.6)"];
  for (let i = 0; i < 1400; i++) {
    context.fillStyle = chips[Math.floor(rand() * chips.length)];
    const r = 1 + rand() * (rand() < 0.1 ? 5 : 2.4);
    context.beginPath();
    context.ellipse(rand() * SIZE, rand() * SIZE, r, r * (0.6 + rand() * 0.4), rand() * Math.PI, 0, Math.PI * 2);
    context.fill();
  }
}

export function floorTexture(finish: FloorFinish): THREE.CanvasTexture | null {
  if (typeof document === "undefined") return null;
  const cached = cache.get(finish);
  if (cached) return cached;
  const canvas = document.createElement("canvas");
  canvas.width = SIZE;
  canvas.height = SIZE;
  const context = canvas.getContext("2d");
  if (!context) return null;
  if (finish === "tile") paintTile(context);
  else paintTerrazzo(context);
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.wrapS = THREE.RepeatWrapping;
  texture.wrapT = THREE.RepeatWrapping;
  texture.anisotropy = 8;
  cache.set(finish, texture);
  return texture;
}

