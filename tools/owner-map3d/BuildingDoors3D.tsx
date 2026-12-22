"use client";

import { useEffect, useMemo } from "react";
import * as THREE from "three";
import { entranceModel } from "./entrance-models";
import type { EventModel } from "./event-models";
import type { BuildingDoor } from "./storefront-doors";
import { Sign } from "./EventKiosks3D";
import { registerIn, type RealismRegistry } from "./RealismRig";

// Cửa ra vào của toà nhà trên bản đồ 3D: cửa chính, cửa sảnh đệm, cửa thoát hiểm (hình ở `lib/map/entrance-models.ts`).

const noRaycast = () => null;

function Parts({ model, shadows }: { model: EventModel; shadows: boolean }) {
  return (
    <>
      {model.solid && <mesh geometry={model.solid} castShadow={shadows} receiveShadow={shadows} raycast={noRaycast}><meshStandardMaterial vertexColors roughness={0.45} metalness={0.15} /></mesh>}
      {model.glow && <mesh geometry={model.glow} raycast={noRaycast}><meshBasicMaterial vertexColors toneMapped={false} /></mesh>}
      {model.clear && <mesh geometry={model.clear} raycast={noRaycast} renderOrder={3}><meshStandardMaterial vertexColors roughness={0.06} metalness={0.1} transparent opacity={0.4} depthWrite={false} side={THREE.DoubleSide} /></mesh>}
      {model.signs.map((sign) => <Sign key={sign.text} {...sign} />)}
    </>
  );
}

export default function BuildingDoors3D({ doors, shadows, realism, wallScale, exterior }: { doors: BuildingDoor[]; shadows: boolean; realism: RealismRegistry; wallScale: number; exterior: boolean }) {
  const models = useMemo(() => doors.map((door) => ({ door, ...entranceModel(door, !exterior) })), [doors, exterior]);
  useEffect(() => () => {
    for (const { tall, flat } of models) for (const model of [tall, flat]) for (const geometry of [model.solid, model.glow, model.clear]) geometry?.dispose();
  }, [models]);
  if (!models.length) return null;
  return (
    <>
      <group ref={registerIn(realism, { role: "wall" })} scale={[1, 1, wallScale]}>
        {models.map(({ door, tall }) => <group key={door.id} position={[door.x, door.y, 0]} rotation={[0, 0, door.angle]}><Parts model={tall} shadows={shadows} /></group>)}
      </group>
      {models.map(({ door, flat }) => <group key={door.id} position={[door.x, door.y, 0.01]} rotation={[0, 0, door.angle]}><Parts model={flat} shadows={shadows} /></group>)}
    </>
  );
}
