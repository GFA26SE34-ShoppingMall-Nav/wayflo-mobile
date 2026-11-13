import * as THREE from "three";
import { prepareElevatorModel, type ElevatorShaft } from "./elevator-model";
import { batchStaticModel } from "./static-model.mjs";

/** One material batch for the whole static stack, not one per cabin/landing. */
export function prepareStaticElevatorStack(scene: THREE.Object3D, shafts: ElevatorShaft[], moving = false) {
  if (!shafts.length) return { object: new THREE.Group(), geometries: [] as THREE.BufferGeometry[], materials: [] as THREE.Material[], cars: [] as {object: THREE.Group; shaft: ElevatorShaft}[] };
  const model = prepareElevatorModel(scene);
  const root = new THREE.Group();
  const cars: {object: THREE.Group; shaft: ElevatorShaft}[] = [];
  const carGeometries: THREE.BufferGeometry[] = [];
  const box = new THREE.BoxGeometry(1, 1, 1);
  const glass = new THREE.MeshStandardMaterial({ color: "#cce1ed", transparent: true, opacity: 0.1, depthWrite: false, roughness: 0.15, side: THREE.DoubleSide, forceSinglePass: true });
  const rail = new THREE.MeshStandardMaterial({ color: "#8997a3", metalness: 0.5, roughness: 0.35 });
  for (const shaft of shafts) {
    if (!shaft.landings.length) continue;
    const lowest = shaft.landings[0].z;
    const highest = shaft.landings[shaft.landings.length - 1].z;
    const gaps = shaft.landings.slice(1).map((landing, index) => landing.z - shaft.landings[index].z).filter(gap => gap > 0);
    const carHeight = Math.min(3.4, (gaps.length ? Math.min(...gaps) : 4) * 0.85);
    const length = Math.min(shaft.length * 0.78, 3.2), width = Math.min(shaft.width * 0.78, 3.2);
    const height = highest - lowest + carHeight + 0.15;
    const group = new THREE.Group();
    group.position.set(shaft.x, shaft.y, lowest); group.rotation.z = shaft.angle;
    const shell = new THREE.Mesh(box, glass);
    shell.scale.set(length + 0.15, width + 0.15, height); shell.position.z = height / 2;
    group.add(shell);
    for (const sx of [-1, 1]) for (const sy of [-1, 1]) {
      const guide = new THREE.Mesh(box, rail);
      guide.scale.set(0.07, 0.07, height);
      guide.position.set(sx * (length + 0.15) / 2, sy * (width + 0.15) / 2, height / 2);
      group.add(guide);
    }
    const place = (object: THREE.Group, z: number) => {
      const placement = new THREE.Group();
      placement.position.z = z - lowest;
      placement.scale.set(length / model.size.x, width / model.size.y, carHeight / model.size.z);
      placement.add(object.clone(true)); group.add(placement);
    };
    for (const landing of shaft.landings) place(model.landing, landing.z);
    if (moving) {
      const cabin = batchStaticModel(model.car);
      carGeometries.push(...cabin.geometries);
      const placement = new THREE.Group();
      placement.position.set(shaft.x, shaft.y, lowest); placement.rotation.z = shaft.angle;
      placement.scale.set(length / model.size.x, width / model.size.y, carHeight / model.size.z);
      placement.add(cabin.object);
      cars.push({object: placement, shaft});
    } else place(model.car, lowest);
    root.add(group);
  }
  const baked = batchStaticModel(root);
  box.dispose();
  return { ...baked, geometries: [...baked.geometries, ...carGeometries], cars, materials: [...model.materials, glass, rail] };
}
