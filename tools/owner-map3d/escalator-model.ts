import * as THREE from "three";
import type { Fixture } from "./fixtures";
import { canRenderEscalator } from "./escalator-visibility.mjs";

type ModelPart = { geometry: THREE.BufferGeometry; material: THREE.Material | THREE.Material[]; transparent: boolean };
export type EscalatorModel = { parts: ModelPart[]; length: number; width: number; rise: number };

/** Bake the supplied Sketchfab scene into the map's Z-up coordinates. Landings, not handrails, define the rise. */
export function prepareEscalatorModel(scene: THREE.Object3D): EscalatorModel {
  scene.updateWorldMatrix(true, true);
  const parts: ModelPart[] = [];
  const bounds = new THREE.Box3();
  const treads = new THREE.Box3();
  const rotation = new THREE.Matrix4().makeRotationZ(-Math.PI / 2).multiply(new THREE.Matrix4().makeRotationX(Math.PI / 2));
  scene.traverse((object) => {
    if (!(object instanceof THREE.Mesh)) return;
    const geometry = object.geometry.clone().applyMatrix4(rotation.clone().multiply(object.matrixWorld));
    geometry.computeBoundingBox();
    bounds.union(geometry.boundingBox!);
    const materials: THREE.Material[] = Array.isArray(object.material) ? object.material : [object.material];
    if (materials.some((material) => material.name === "stairs")) treads.union(geometry.boundingBox!);
    const cloned = materials.map((material) => {
      const copy = material.clone();
      if (copy.transparent) copy.depthWrite = false;
      return copy;
    });
    parts.push({ geometry, material: Array.isArray(object.material) ? cloned : cloned[0], transparent: cloned.every((material) => material.transparent) });
  });
  if (bounds.isEmpty()) throw new Error("Escalator asset contains no meshes");
  if (treads.isEmpty()) throw new Error("Escalator asset is missing its stairs material");
  const center = bounds.getCenter(new THREE.Vector3());
  for (const part of parts) part.geometry.translate(-center.x, -center.y, -treads.min.z);
  const size = bounds.getSize(new THREE.Vector3());
  return { parts, length: size.x, width: size.y, rise: treads.max.z - treads.min.z };
}

/** Match the CAD footprint and the connected upper floor, including the building's floor-spread setting. */
export function escalatorMatrices(items: Fixture[], rises: Record<string, number>, model: Pick<EscalatorModel, "length" | "width" | "rise">): THREE.Matrix4[] {
  return items.filter((item) => canRenderEscalator(item, rises)).flatMap((item) => {
    const lanes = item.width >= 3.2 ? 2 : 1;
    const width = Math.min(item.width / lanes - 0.3, 1.4);
    const rotation = new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 0, 1), item.angle);
    const scale = new THREE.Vector3(item.length * 0.96 / model.length, width / model.width, rises[item.id] / model.rise);
    return Array.from({ length: lanes }, (_, index) => {
      const offset = lanes === 1 ? 0 : (index - 0.5) * (width + 0.35);
      const position = new THREE.Vector3(item.x - Math.sin(item.angle) * offset, item.y + Math.cos(item.angle) * offset, 0);
      return new THREE.Matrix4().compose(position, rotation, scale);
    });
  });
}
