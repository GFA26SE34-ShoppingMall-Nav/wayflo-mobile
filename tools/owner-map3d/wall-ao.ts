import * as THREE from "three";
import type { Geometry } from "@/lib/api/floor-maps";
import type { FloorModel } from "./useBuildingModels";

// Bóng tối ở chân tường, tính sẵn MỘT lần cho mỗi tầng: vẽ tường và cột (màu tối) lên ảnh nhìn từ trên xuống theo khung
// tầng, làm nhoè, rồi dùng làm aoMap của sàn (kênh toạ độ uv1). Sàn sát tường, góc phòng, quanh cột tối nhẹ như thật mà
// không cần hậu kỳ mỗi khung hình (hậu kỳ làm cảnh chớp sáng / tối khi thao tác).

/** Ảnh tối đa bao nhiêu điểm ảnh mỗi chiều, và mỗi điểm ảnh tối thiểu bao nhiêu mét. */
const MAX_PX = 1024;
const MIN_METRE_PER_PX = 0.08;
/** Bán kính nhoè (m): bóng lan ra khỏi chân tường chừng này. */
const SPREAD = 0.9;

export type AoInfo = { texture: THREE.CanvasTexture; origin: [number, number]; size: [number, number] };

function trace(context: CanvasRenderingContext2D, geometry: Geometry, toPx: (x: number, y: number) => [number, number]) {
  const polygons = geometry.type === "Polygon" ? [geometry.coordinates] : geometry.type === "MultiPolygon" ? geometry.coordinates : [];
  for (const polygon of polygons) {
    for (const ring of polygon) {
      ring.forEach(([x, y], index) => {
        const [px, py] = toPx(x, y);
        if (index === 0) context.moveTo(px, py);
        else context.lineTo(px, py);
      });
      context.closePath();
    }
  }
}

export function wallAoOf(model: FloorModel): AoInfo | null {
  if (typeof document === "undefined") return null;
  const [minX, minY, maxX, maxY] = model.bounds;
  const pad = SPREAD * 2;
  const [x0, y0] = [minX - pad, minY - pad];
  const [w, h] = [maxX - minX + pad * 2, maxY - minY + pad * 2];
  if (!(w > 0 && h > 0)) return null;
  const metrePerPx = Math.max(MIN_METRE_PER_PX, Math.max(w, h) / MAX_PX);
  const [cw, ch] = [Math.ceil(w / metrePerPx), Math.ceil(h / metrePerPx)];
  // toạ độ ảnh: trục y của ảnh hướng xuống, v của texture hướng lên → lật y
  const toPx = (x: number, y: number): [number, number] => [(x - x0) / metrePerPx, ch - (y - y0) / metrePerPx];

  const shape = document.createElement("canvas");
  shape.width = cw;
  shape.height = ch;
  const draw = shape.getContext("2d");
  if (!draw) return null;
  draw.fillStyle = "#fff";
  draw.fillRect(0, 0, cw, ch);
  draw.fillStyle = "#000";
  draw.beginPath();
  for (const feature of [...model.structure.solids.features, ...model.structure.columns.features]) trace(draw, feature.geometry, toPx);
  draw.fill("evenodd");

  // nhoè để bóng lan ra khỏi chân tường; trình duyệt không hỗ trợ bộ lọc nhoè thì bỏ bóng (không vẽ viền cứng)
  const canvas = document.createElement("canvas");
  canvas.width = cw;
  canvas.height = ch;
  const blur = canvas.getContext("2d");
  if (!blur) return null;
  blur.filter = `blur(${Math.max(1, SPREAD / metrePerPx / 2)}px)`;
  if (blur.filter === "none") return null;
  blur.drawImage(shape, 0, 0);

  const texture = new THREE.CanvasTexture(canvas);
  texture.channel = 1; // đọc theo uv1 (uv thường dành cho vân sàn)
  texture.colorSpace = THREE.NoColorSpace;
  texture.needsUpdate = true;
  return { texture, origin: [x0, y0], size: [w, h] };
}

