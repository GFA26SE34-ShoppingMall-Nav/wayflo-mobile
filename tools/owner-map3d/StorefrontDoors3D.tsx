"use client";

import { useEffect, useLayoutEffect, useMemo, useRef, useState } from "react";
import { useFrame, useThree } from "@react-three/fiber";
import * as THREE from "three";
import { glassDoorMatrices, prepareGlassDoorModel, storefrontHeader, type StorefrontDoor } from "./storefront-doors";
import { registerIn, type RealismRegistry } from "./RealismRig";
import { useFixtureModel } from "./fixture-models";
import type { GLTF } from "three/examples/jsm/loaders/GLTFLoader.js";
import { detailedDoors } from "./door-detail.mjs";

const noRaycast = () => null;
const lintelGeometry = new THREE.BoxGeometry(1, 1, 1);
const lintelMaterial = new THREE.MeshStandardMaterial({ color: "#e2e5e9", roughness: 0.8 });
const frameMaterial = new THREE.MeshStandardMaterial({ color: "#8997a3", roughness: 0.65 });
const paneMaterial = new THREE.MeshStandardMaterial({
  color: "#bfe3f6", transparent: true, opacity: 0.42, depthWrite: false, roughness: 0.25,
});

function DoorPart({ geometry, material, matrices, shadows }: { geometry: THREE.BufferGeometry; material: THREE.Material | THREE.Material[]; matrices: THREE.Matrix4[]; shadows: boolean }) {
  const mesh = useRef<THREE.InstancedMesh>(null);
  useLayoutEffect(() => {
    if (!mesh.current) return;
    matrices.forEach((matrix, index) => mesh.current!.setMatrixAt(index, matrix));
    mesh.current.instanceMatrix.needsUpdate = true;
    mesh.current.computeBoundingSphere();
  }, [matrices]);
  return <instancedMesh ref={mesh} args={[geometry, material, matrices.length]} raycast={noRaycast} castShadow={shadows} receiveShadow={shadows} dispose={null} />;
}

function DoorSign({ door, logo }: { door: StorefrontDoor; logo?: string }) {
  const invalidate = useThree((state) => state.invalidate);
  const [texture] = useState(() => {
    const canvas = document.createElement("canvas");
    canvas.width = 1024; canvas.height = 256;
    const value = new THREE.CanvasTexture(canvas);
    value.colorSpace = THREE.SRGBColorSpace;
    return value;
  });
  useEffect(() => {
    let active = true;
    const canvas = texture.image as HTMLCanvasElement;
    const context = canvas.getContext("2d");
    if (!context) return;
    const paint = (image?: HTMLImageElement) => {
      if (!active) return;
      context.fillStyle = "#ffffff"; context.fillRect(0, 0, 1024, 256);
      if (image) {
        const scale = Math.min(920 / image.width, 210 / image.height);
        context.drawImage(image, (1024 - image.width * scale) / 2, (256 - image.height * scale) / 2, image.width * scale, image.height * scale);
      } else {
        context.fillStyle = "#243044"; context.font = "bold 72px Arial";
        context.textAlign = "center"; context.textBaseline = "middle";
        context.fillText(door.name ?? "", 512, 128, 920);
      }
      texture.needsUpdate = true; invalidate();
    };
    paint();
    if (logo) {
      const image = new Image();
      image.onload = () => paint(image); image.src = logo;
    }
    return () => { active = false; };
  }, [door.name, logo, texture, invalidate]);
  useEffect(() => () => texture.dispose(), [texture]);
  const { centerZ, signWidth, signHeight } = storefrontHeader(door);
  return (
    <group position={[door.x, door.y, centerZ]} rotation={[0, 0, door.angle]}>
      <mesh position={[0, 0.106, 0]} rotation={[Math.PI / 2, Math.PI, 0]} raycast={noRaycast}>
        <planeGeometry args={[signWidth, signHeight]} />
        <meshBasicMaterial map={texture} side={THREE.DoubleSide} toneMapped={false} />
      </mesh>
    </group>
  );
}

/** Glass Doors by carlcapu9, CC-BY-4.0. Original attribution retained in public/models/glass-doors/license.txt. */
function LoadedDoors({ asset, doors, shadows, realism, wallScale }: Props & { asset: GLTF }) {
  const { scene } = asset;
  const model = useMemo(() => prepareGlassDoorModel(scene), [scene]);
  const matrices = useMemo(() => glassDoorMatrices(doors.map((door) => ({ ...door, height: storefrontHeader(door).doorHeight })), model), [doors, model]);
  const lintels = useMemo(() => doors.map((door) => {
    const { height, centerZ } = storefrontHeader(door);
    return new THREE.Matrix4().makeRotationZ(door.angle)
      .scale(new THREE.Vector3(door.width, 0.2, height))
      .setPosition(door.x, door.y, centerZ);
  }), [doors]);
  useEffect(() => () => {
    for (const part of model.parts) {
      part.geometry.dispose();
      (Array.isArray(part.material) ? part.material : [part.material]).forEach((material) => material.dispose());
    }
  }, [model]);
  return (
    <group ref={registerIn(realism, { role: "wall" })} scale={[1, 1, wallScale]}>
      <DoorPart geometry={lintelGeometry} material={lintelMaterial} matrices={lintels} shadows={shadows} />
      {model.parts.map((part, index) => <DoorPart key={index} {...part} matrices={matrices} shadows={shadows && !part.transparent} />)}
    </group>
  );
}

function SimpleDoors({ doors, realism, wallScale, shadows }: Props) {
  const { frames, panes } = useMemo(() => {
    const frames: THREE.Matrix4[] = [];
    const panes: THREE.Matrix4[] = [];
    for (const door of doors) {
      const { doorHeight, height, centerZ } = storefrontHeader(door);
      const place = (width: number, depth: number, tall: number, x: number, z: number) =>
        new THREE.Matrix4().makeRotationZ(door.angle)
          .scale(new THREE.Vector3(width, depth, tall))
          .setPosition(door.x + Math.cos(door.angle) * x, door.y + Math.sin(door.angle) * x, z);
      const post = Math.min(0.09, door.width / 8);
      for (const x of [-(door.width - post) / 2, 0, (door.width - post) / 2]) {
        frames.push(place(post, 0.13, doorHeight, x, doorHeight / 2));
      }
      frames.push(place(door.width, 0.2, height, 0, centerZ));
      panes.push(place(door.width - post * 2, 0.04, doorHeight, 0, doorHeight / 2));
    }
    return { frames, panes };
  }, [doors]);
  return (
    <group ref={registerIn(realism, { role: "wall" })} scale={[1, 1, wallScale]}>
      <DoorPart geometry={lintelGeometry} material={frameMaterial} matrices={frames} shadows={shadows} />
      <DoorPart geometry={lintelGeometry} material={paneMaterial} matrices={panes} shadows={false} />
    </group>
  );
}

type Props = { doors: StorefrontDoor[]; shadows: boolean; realism: RealismRegistry; wallScale: number; logos?: Record<string, string>; detailDistance?: number };
export default function StorefrontDoors3D(props: Props) {
  const [detailed, setDetailed] = useState(props.detailDistance == null);
  useFrame(({ camera, controls }) => {
    const target = (controls as any)?.target;
    if (!target || props.detailDistance == null) return;
    const next = detailedDoors(camera.position.distanceTo(target), props.detailDistance, detailed);
    if (next !== detailed) setDetailed(next);
  });
  const asset = useFixtureModel("glass-doors", detailed && props.doors.length > 0);
  if (!props.doors.length) return null;
  return <>
    <group ref={registerIn(props.realism, { role: "wall" })} scale={[1, 1, props.wallScale]}>
      {props.doors.filter((door) => door.name || (door.spaceId && props.logos?.[door.spaceId])).map((door) => (
        <DoorSign key={door.id} door={door} logo={door.spaceId ? props.logos?.[door.spaceId] : undefined} />
      ))}
    </group>
    {asset ? <LoadedDoors {...props} asset={asset} /> : <SimpleDoors {...props} />}
  </>;
}
