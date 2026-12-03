"use client";

import { useMemo } from "react";
import * as THREE from "three";
import { clone as cloneSkinned } from "three/examples/jsm/utils/SkeletonUtils.js";
import { atmRotation, prepareAtmModel, type AtmSpot } from "./atm-model";

import { useFixtureModel } from "./fixture-models";
import type { GLTF } from "three/examples/jsm/loaders/GLTFLoader.js";
const noRaycast = () => null;

/** Animal Crossing New Horizons Nook Stop (ABD) by StinkySkunk12, Sketchfab Standard; license beside the asset in assets/owner_map3d/models/atm.LICENSE.txt. */
function LoadedAtms({ scene, spots, shadows }: { scene: GLTF["scene"]; spots: AtmSpot[]; shadows: boolean }) {
  // Mô hình có khung xương (SkinnedMesh): mỗi máy phải nhân bản cả khung xương, không dùng chung một scene.
  const machines = useMemo(() => spots.map((spot) => {
    const copy = cloneSkinned(scene);
    copy.traverse((child) => {
      if (child instanceof THREE.Mesh) { child.castShadow = shadows; child.receiveShadow = shadows; child.raycast = noRaycast; child.frustumCulled = false; }
    });
    return { spot, ...prepareAtmModel(copy) };
  }), [scene, spots, shadows]);
  return (
    <>
      {machines.map(({ spot, root, scale }) => (
        <group key={spot.spaceId} position={[spot.x, spot.y, 0]} rotation={[0, 0, atmRotation(spot.facing)]} scale={scale}>
          <primitive object={root} dispose={null} />
        </group>
      ))}
    </>
  );
}

/** Máy ATM đặt trong các phòng là tiện ích ATM của tầng. */
export default function Atm3D({ spots, shadows }: { spots: AtmSpot[]; shadows: boolean }) {
  const model = useFixtureModel("atm", spots.length > 0);
  if (!model || !spots.length) return null;
  return <LoadedAtms scene={model.scene} spots={spots} shadows={shadows} />;
}
