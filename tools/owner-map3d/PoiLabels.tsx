"use client";

import { useFrame, useThree } from "@react-three/fiber";
import { useEffect, useMemo, useRef } from "react";
import * as THREE from "three";
import { fitLabelText, labelBudget, canShowLabel } from "./label-layout.mjs";
import { brandAssetUrl } from "./brand-assets.mjs";

export type PoiLabel = {
  id: string;
  text: string;
  /** Vị trí trong nhóm cha (toạ độ mặt bằng, z hướng lên). */
  position: [number, number, number];
  /** Nhãn ưu tiên cao hơn được giữ lại khi hai nhãn đè nhau (ví dụ diện tích phòng). */
  priority: number;
  /** Màu chấm của nhãn (màu danh mục); không có thì dùng màu chung. */
  dot?: string;
};

const SCALE = 3;
const TALL = 25;
const GAP = 6;

function draw(text: string, chosen: boolean, dot: string, invalidate: () => void) {
  const canvas = document.createElement("canvas");
  const context = canvas.getContext("2d");
  if (!context) return null;
  const font = `600 ${11.5 * SCALE}px "Inter Tight", Inter, system-ui, sans-serif`;
  context.font = font;
  text = fitLabelText(text, (value: string) => context.measureText(value).width, 118 * SCALE);
  const logo = brandAssetUrl(text);
  const inset = logo ? 37 : 21;
  const width = Math.ceil(context.measureText(text).width) + (logo ? 46 : 30) * SCALE;
  const tall = TALL * SCALE;
  canvas.width = width;
  canvas.height = tall;
  context.font = font;
  context.fillStyle = chosen ? "#2563eb" : "#ffffff";
  context.strokeStyle = chosen ? "#1d4ed8" : "#d8e0eb";
  context.lineWidth = SCALE;
  context.beginPath();
  context.roundRect(SCALE / 2, SCALE / 2, width - SCALE, tall - SCALE, tall / 2);
  context.fill();
  context.stroke();
  context.fillStyle = chosen ? "#ffffff" : dot;
  context.beginPath();
  context.arc(12 * SCALE, tall / 2, 3.5 * SCALE, 0, Math.PI * 2);
  context.fill();
  context.fillStyle = chosen ? "#ffffff" : "#334155";
  context.textBaseline = "middle";
  context.fillText(text, inset * SCALE, tall / 2 + SCALE / 2);
  const texture = new THREE.CanvasTexture(canvas);
  texture.colorSpace = THREE.SRGBColorSpace;
  texture.anisotropy = 4;
  let image: HTMLImageElement | null = null;
  if (logo) {
    image = new Image();
    image.onload = () => {
      context.fillStyle = '#ffffff';
      context.fillRect(5 * SCALE, 3 * SCALE, 25 * SCALE, 19 * SCALE);
      const ratio = Math.min(23 * SCALE / image!.naturalWidth, 17 * SCALE / image!.naturalHeight);
      const w = image!.naturalWidth * ratio, h = image!.naturalHeight * ratio;
      context.drawImage(image!, 17.5 * SCALE - w / 2, tall / 2 - h / 2, w, h);
      texture.needsUpdate = true;
      invalidate();
    };
    image.src = logo;
  }
  return { texture, aspect: width / tall, dispose: () => { if (image) image.onload = null; texture.dispose(); } };
}

// Nhãn tên gian hàng trong cảnh 3D: viên thuốc trắng có chấm màu, cỡ cố định trên màn hình (không to nhỏ theo khoảng cách)
// nên luôn đọc được. Mỗi khung hình, nhãn nào đè lên nhãn ưu tiên cao hơn thì ẩn đi; nhãn của phòng đang chọn luôn hiện.
export default function PoiLabels({ labels, selectedId, dot }: { labels: PoiLabel[]; selectedId: string | null; dot: string }) {
  const { camera, size, invalidate } = useThree();
  const sprites = useRef(new Map<string, THREE.Sprite>());
  // Hover/camera state must not recreate every label's GPU texture.
  const labelKey = JSON.stringify(labels);

  const drawn = useMemo(
    () =>
      (JSON.parse(labelKey) as PoiLabel[])
        .sort((a, b) => Number(b.id === selectedId) - Number(a.id === selectedId) || b.priority - a.priority)
        .flatMap((label) => {
          const made = draw(label.text, label.id === selectedId, label.dot ?? dot, invalidate);
          return made ? [{ ...label, ...made }] : [];
        }),
    [labelKey, selectedId, dot, invalidate],
  );
  useEffect(() => () => drawn.forEach((item) => item.dispose()), [drawn]);

  // Sprite không co theo khoảng cách: scale 1 ứng với chiều cao khung nhìn ở cách camera 1 đơn vị.
  const fov = (camera as THREE.PerspectiveCamera).fov ?? 42;
  const unit = (2 * Math.tan(THREE.MathUtils.degToRad(fov) / 2)) / Math.max(size.height, 1);

  useFrame(() => {
    const kept: [number, number, number, number][] = [];
    const point = new THREE.Vector3();
    // At distant zoom, a few large sprites can cover the whole floor.
    // Use their projected anchor spread to reduce labels before collision tests.
    const anchors = drawn.flatMap(item => {
      const sprite = sprites.current.get(item.id);
      if (!sprite) return [];
      sprite.getWorldPosition(point).project(camera);
      return [[(point.x*.5+.5)*size.width, (1-(point.y*.5+.5))*size.height]];
    });
    const span = anchors.length ? Math.max(
      Math.max(...anchors.map(p=>p[0]))-Math.min(...anchors.map(p=>p[0])),
      Math.max(...anchors.map(p=>p[1]))-Math.min(...anchors.map(p=>p[1]))) : 0;
    const limit = span < 150 ? 1 : span < 250 ? 3 : labelBudget(size.width,size.height);
    for (const item of drawn) {
      const sprite = sprites.current.get(item.id);
      if (!sprite) continue;
      sprite.getWorldPosition(point).project(camera);
      if (point.z > 1 || point.z < -1) {
        sprite.visible = false;
        continue;
      }
      const x = (point.x * 0.5 + 0.5) * size.width;
      const y = (1 - (point.y * 0.5 + 0.5)) * size.height;
      const half = (TALL * item.aspect) / 2 + GAP;
      const box: [number, number, number, number] = [x - half, y - TALL - GAP, x + half, y + GAP];
      sprite.visible = canShowLabel(box, kept, size.width, size.height,
        limit, item.id === selectedId);
      if (sprite.visible) kept.push(box);
    }
  });

  return (
    <>
      {drawn.map((item) => (
        <sprite
          key={item.id}
          ref={(node) => {
            if (node) sprites.current.set(item.id, node);
            else sprites.current.delete(item.id);
          }}
          position={item.position}
          center={[0.5, 0]}
          scale={[TALL * item.aspect * unit, TALL * unit, 1]}
          renderOrder={item.id === selectedId ? 12 : 11}
        >
          <spriteMaterial map={item.texture} transparent depthTest={false} toneMapped={false} sizeAttenuation={false} />
        </sprite>
      ))}
    </>
  );
}
