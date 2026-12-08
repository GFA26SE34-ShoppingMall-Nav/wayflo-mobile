"use client";

import { useEffect, useMemo } from "react";
import * as THREE from "three";

type Label3DProps = {
  text: string;
  /** Vị trí trong cảnh (cùng hệ toạ độ với nhóm cha). */
  position: [number, number, number];
  /** Chiều cao nhãn tính bằng đơn vị cảnh; chiều rộng theo độ dài chữ. */
  height: number;
  background: string;
  color: string;
  occluded?: boolean;
};

const SCALE = 3;

export default function Label3D({ text, position, height, background, color, occluded = false }: Label3DProps) {
  const { texture, aspect } = useMemo(() => {
    const canvas = document.createElement("canvas");
    const context = canvas.getContext("2d");
    const font = `600 ${12 * SCALE}px "Inter Tight", system-ui, sans-serif`;
    if (!context) return { texture: null, aspect: 1 };
    context.font = font;
    const width = Math.ceil(context.measureText(text).width) + 12 * SCALE;
    const tall = 20 * SCALE;
    canvas.width = width;
    canvas.height = tall;
    context.font = font;
    context.fillStyle = background;
    context.beginPath();
    context.roundRect(0, 0, width, tall, 4 * SCALE);
    context.fill();
    context.fillStyle = color;
    context.textBaseline = "middle";
    context.fillText(text, 6 * SCALE, tall / 2 + SCALE / 2);
    const made = new THREE.CanvasTexture(canvas);
    made.colorSpace = THREE.SRGBColorSpace;
    return { texture: made, aspect: width / tall };
  }, [text, background, color]);

  useEffect(() => () => texture?.dispose(), [texture]);

  if (!texture) return null;
  return (
    <sprite position={position} scale={[height * aspect, height, 1]} renderOrder={10}>
      {/* toneMapped={false}: giữ đúng màu chữ và nền của nhãn, nếu không bộ ánh xạ tông của cảnh làm trắng thành xám, khó đọc. */}
      <spriteMaterial map={texture} transparent depthTest={occluded} depthWrite={!occluded} toneMapped={false} />
    </sprite>
  );
}
