"use client";

import Label3D from "./Label3D";
import { useEffect, useMemo } from "react";
import * as THREE from "three";
import type { Space } from "@/lib/api/floor-maps";
import { canvasFont, useCanvasFontReady } from "./canvas-font";
import { eventStand, leadingEvent, type EventModel, type EventSign } from "./event-models";
import type { EventPlacement } from "./event-placements";
import type { StorefrontDoor } from "./storefront-doors";

// Mô hình sự kiện trên mặt bằng 3D và kiosk: quầy sự kiện trong gian hàng, sân khấu cho sự kiện đặt theo vị trí; cỡ theo
// phòng, quay mặt ra cửa. Hình dựng ở `lib/map/event-models.ts`; nhãn tên do `PoiLabels` vẽ chung với nhãn gian hàng.

const noRaycast = () => null;

/** Bảng chữ của mô hình, đọc được từ cả mặt trước và mặt sau. */
export function Sign({ text, at, width, height, background, color, back = 0.1 }: EventSign) {
  const fontReady = useCanvasFontReady();
  const texture = useMemo(() => {
    const canvas = document.createElement("canvas");
    canvas.width = 512;
    canvas.height = Math.max(32, Math.round((512 * height) / width));
    const context = canvas.getContext("2d");
    if (!context) return null;
    context.fillStyle = background;
    context.beginPath();
    context.roundRect(0, 0, canvas.width, canvas.height, canvas.height * 0.18);
    context.fill();
    let size = canvas.height * 0.72;
    context.font = canvasFont(700, size, fontReady);
    size *= Math.min(1, (canvas.width * 0.88) / context.measureText(text).width);
    context.font = canvasFont(700, size, fontReady);
    context.fillStyle = color;
    context.textAlign = "center";
    context.textBaseline = "middle";
    context.fillText(text, canvas.width / 2, canvas.height / 2 + size * 0.04);
    const made = new THREE.CanvasTexture(canvas);
    made.colorSpace = THREE.SRGBColorSpace;
    made.anisotropy = 4;
    return made;
  }, [text, width, height, background, color, fontReady]);
  useEffect(() => () => texture?.dispose(), [texture]);
  if (!texture) return null;
  return (
    <group position={at}>
      <mesh position={[0, back / 2, 0]} raycast={noRaycast}><boxGeometry args={[width * 0.99, back * 0.9, height * 0.98]} /><meshStandardMaterial color={background} roughness={0.6} /></mesh>
      {[0, 1].map((side) => (
        <mesh key={side} position={[0, side * back, 0]} rotation={[Math.PI / 2, side * Math.PI, 0]}><planeGeometry args={[width, height]} /><meshBasicMaterial map={texture} transparent toneMapped={false} /></mesh>
      ))}
    </group>
  );
}

function Model({ model }: { model: EventModel }) {
  return (
    <>
      {model.solid && <mesh geometry={model.solid} castShadow receiveShadow><meshStandardMaterial vertexColors roughness={0.62} metalness={0.04} side={THREE.DoubleSide} /></mesh>}
      {model.glow && <mesh geometry={model.glow}><meshBasicMaterial vertexColors toneMapped={false} /></mesh>}
      {model.clear && <mesh geometry={model.clear} raycast={noRaycast} renderOrder={4}><meshBasicMaterial vertexColors transparent opacity={0.2} depthWrite={false} side={THREE.DoubleSide} /></mesh>}
      {model.signs.map((sign) => <Sign key={sign.text} {...sign} />)}
    </>
  );
}

export default function EventKiosks3D({ placements, spaces, doors, showLabels, onSelect }: {
  placements: EventPlacement[];
  spaces: Space[];
  doors: StorefrontDoor[];
  showLabels: boolean;
  onSelect: (ids: string[]) => void;
}) {
  return <>{placements.map(placement => {
    const { model, angle, scale, top } = eventStand(placement, spaces, doors);
    const lead = leadingEvent(placement.events);
    return <group key={placement.key} position={[placement.x, placement.y, .02]}
      onClick={event => {
        if (event.delta > 5) return;
        event.stopPropagation();
        onSelect(placement.events.map(item => item.id));
      }}>
      <group rotation={[0, 0, angle]} scale={scale}><Model model={model} /></group>
      {showLabels && <Label3D text={placement.events.length > 1 ? `${placement.events.length} sự kiện` : lead.title}
        position={[0, 0, top + .5]} height={.5} background="#087f80" color="#ffffff" />}
    </group>;
  })}</>;
}
