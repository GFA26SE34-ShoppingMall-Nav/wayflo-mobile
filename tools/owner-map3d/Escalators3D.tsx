"use client";

import { useEffect, useLayoutEffect, useMemo, useRef } from "react";
import * as THREE from "three";
import type { GLTF } from "three/examples/jsm/loaders/GLTFLoader.js";
import type { Fixture } from "./fixtures";
import { escalatorMatrices, prepareEscalatorModel } from "./escalator-model";

const noRaycast = () => null;

function Part({ geometry, material, matrices, shadows }: { geometry: THREE.BufferGeometry; material: THREE.Material | THREE.Material[]; matrices: THREE.Matrix4[]; shadows: boolean }) {
  const mesh = useRef<THREE.InstancedMesh>(null);
  useLayoutEffect(() => {
    if (!mesh.current) return;
    matrices.forEach((matrix, index) => mesh.current!.setMatrixAt(index, matrix));
    mesh.current.instanceMatrix.needsUpdate = true;
    mesh.current.computeBoundingSphere();
  }, [matrices]);
  return <instancedMesh ref={mesh} args={[geometry, material, matrices.length]} castShadow={shadows} receiveShadow={shadows} raycast={noRaycast} dispose={null} />;
}

/** Escalator by 1-3D.com, CC-BY-SA-4.0. Attribution is retained beside the asset in public/models/escalator/license.txt. */
export default function Escalators3D({ asset, items, rises, shadows }: { asset: GLTF; items: Fixture[]; rises: Record<string, number>; shadows: boolean }) {
  const { scene } = asset;
  const model = useMemo(() => prepareEscalatorModel(scene), [scene]);
  const matrices = useMemo(() => escalatorMatrices(items, rises, model), [items, rises, model]);
  useEffect(() => () => {
    for (const part of model.parts) {
      part.geometry.dispose();
      const materials = Array.isArray(part.material) ? part.material : [part.material];
      materials.forEach((material) => material.dispose());
    }
  }, [model]);
  if (matrices.length === 0) return null;
  return <>{model.parts.map((part, index) => <Part key={index} {...part} matrices={matrices} shadows={shadows && !part.transparent} />)}</>;
}
