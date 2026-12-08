import * as THREE from "three";
import type { Space } from "@/lib/api/floor-maps";
import { fixturesOf, type Fixture } from "./fixtures";
import { connectorLinks } from "./stack";

type Opening = { geometry: { type: string; coordinates: number[][] }; properties: { spaceAId?: string; spaceBId?: string } };
export type ElevatorLevel = { floorId: string; elevation: number; spaces: Space[]; structure?: { openings?: { features?: Opening[] } } };
export type ElevatorShaft = Fixture & { landings: { floorId: string; z: number }[]; front?: number };

function shaftDoor(item: Fixture, levels: ElevatorLevel[], ids: ReadonlySet<string>) {
  for (const { structure } of levels) for (const { geometry, properties } of structure?.openings?.features ?? []) {
    if (geometry.type !== "LineString" || geometry.coordinates.length < 2) continue;
    if (!(properties.spaceAId && ids.has(properties.spaceAId)) && !(properties.spaceBId && ids.has(properties.spaceBId))) continue;
    const [ax, ay] = geometry.coordinates[0], [bx, by] = geometry.coordinates[geometry.coordinates.length - 1], length = Math.hypot(bx - ax, by - ay);
    if (length < 0.4) continue;
    let nx = -(by - ay) / length, ny = (bx - ax) / length;
    const gap = (ax - item.x) * nx + (ay - item.y) * ny;
    if (gap < 0) { nx = -nx; ny = -ny; }
    return { angle: Math.atan2(ny, nx), front: Math.abs(gap) };
  }
  return null;
}

export function cabinFit(shaft: ElevatorShaft) {
  const length = Math.min(shaft.length * 0.78, 3.2);
  const width = Math.min(shaft.width * (shaft.front === undefined ? 0.78 : 0.9), 3.2);
  const shift = shaft.front === undefined ? 0 : Math.max(0, shaft.front - length / 2);
  return { length, width, x: shaft.x + Math.cos(shaft.angle) * shift, y: shaft.y + Math.sin(shaft.angle) * shift };
}

/** Group only connected lift rooms; a stack is one shaft, not one cabin per floor. */
export function elevatorShafts(levels: ElevatorLevel[], spread: number, visible: ReadonlySet<string>): ElevatorShaft[] {
  const ordered = [...levels].sort((a, b) => a.elevation - b.elevation);
  const fixtures = ordered.flatMap((level) => fixturesOf(level.spaces).filter((item) => item.kind === "lift").map((item) => ({ item, floorId: level.floorId, z: level.elevation * spread })));
  const parent = new Map(fixtures.map(({ item }) => [item.id, item.id]));
  const root = (id: string): string => {
    const next = parent.get(id)!;
    if (next === id) return id;
    const found = root(next); parent.set(id, found); return found;
  };
  for (const link of connectorLinks(ordered)) {
    if (link.type === "lift_shaft" && parent.has(link.lowerId) && parent.has(link.upperId)) parent.set(root(link.upperId), root(link.lowerId));
  }
  const groups = new Map<string, typeof fixtures>();
  for (const entry of fixtures) {
    const key = root(entry.item.id);
    groups.set(key, [...(groups.get(key) ?? []), entry]);
  }
  return [...groups.values()].flatMap((group) => {
    const shown = group.filter((entry) => visible.has(entry.floorId));
    if (!shown.length) return [];
    const first = group[0].item;
    const heading = ((first.angle % Math.PI) + Math.PI) % Math.PI;
    const length = Math.min(...group.map(({ item }) => item.length)), width = Math.min(...group.map(({ item }) => item.width));
    const door = shaftDoor(first, ordered, new Set(group.map(({ item }) => item.id)));
    const across = door !== null && Math.abs(Math.sin(door.angle - first.angle)) > 0.7;
    return [{ ...first, angle: door ? door.angle : heading > Math.PI - 1e-6 ? 0 : heading, length: across ? width : length, width: across ? length : width, ...(door ? { front: door.front } : {}), landings: shown.map(({ floorId, z }) => ({ floorId, z })) }];
  });
}

/** Stop and open doors at each actual floor, travelling back down continuously at the top. */
export function elevatorPose(time: number, landings: ElevatorShaft["landings"]) {
  if (!landings.length) return { z: 0, atFloor: null, doorTime: 0 };
  if (landings.length === 1) return { z: landings[0].z, atFloor: 0, doorTime: 0 };
  const dwell = 6;
  const speed = 1.4;
  const stops = [...landings.map((_, index) => index), ...landings.slice(1, -1).map((_, index) => landings.length - 2 - index)];
  const durations = stops.map((index, step) => dwell + Math.abs(landings[stops[(step + 1) % stops.length]].z - landings[index].z) / speed);
  const period = durations.reduce((a, b) => a + b, 0);
  let phase = ((time % period) + period) % period;
  for (let step = 0; step < stops.length; step++) {
    if (phase > durations[step]) { phase -= durations[step]; continue; }
    const index = stops[step];
    const from = landings[index].z;
    if (phase < dwell) return { z: from, atFloor: index, doorTime: phase / dwell };
    const to = landings[stops[(step + 1) % stops.length]].z;
    return { z: THREE.MathUtils.lerp(from, to, (phase - dwell) / (durations[step] - dwell)), atFloor: null, doorTime: 0 };
  }
  return { z: landings[0].z, atFloor: 0, doorTime: 0 };
}

/** Preserve named nodes for animation; remove only the asset's demonstration room and ground plane. */
export function prepareElevatorModel(scene: THREE.Object3D) {
  const measure = new THREE.Group();
  measure.rotation.x = Math.PI / 2;
  const source = scene.clone(true);
  measure.add(source); measure.updateMatrixWorld(true);
  const cage = source.getObjectByName("ElevatorCage_11");
  const frame = source.getObjectByName("ElevatorOutsideArmature_3");
  if (!cage || !frame) throw new Error("Elevator asset is missing its cabin or landing frame");
  const bounds = new THREE.Box3().setFromObject(cage).union(new THREE.Box3().setFromObject(frame));
  const center = bounds.getCenter(new THREE.Vector3());
  const materials = new Map<THREE.Material, THREE.Material>();
  const finish = (original: THREE.Material) => {
    const existing = materials.get(original);
    if (existing) return existing;
    const material = original.clone();
    if (material instanceof THREE.MeshStandardMaterial) {
      if (material.name === "Metal") {
        // The source defaults to fully metallic and becomes black without a strong reflection environment.
        // Brushed stainless steel keeps enough diffuse response to read in both map quality modes.
        material.color.set("#c2c9ce");
        material.metalness = 0.28;
        material.roughness = 0.42;
        material.metalnessMap = null;
        material.roughnessMap = null;
        material.envMapIntensity = 0.7;
        material.emissive.set("#8795a2");
        material.emissiveIntensity = 0.06;
      } else if (material.name === "DarkerMetal") {
        material.color.set("#6d7983"); material.metalness = 0.18; material.roughness = 0.5;
      } else if (material.name === "Wall") {
        material.color.set("#d1d6da"); material.metalness = 0; material.roughness = 0.65;
      } else if (material.name === "Buttons") {
        material.metalness = 0; material.roughness = 0.5; // Preserve the original labelled button texture.
      } else if (material.name === "Mirror") {
        material.color.set("#bdcbd4"); material.metalness = 0.6; material.roughness = 0.18;
        material.emissive.set("#9aabb8"); material.emissiveIntensity = 0.03;
      }
    }
    materials.set(original, material);
    return material;
  };
  const make = (car: boolean) => {
    const clone = scene.clone(true);
    const root = clone.getObjectByName("GLTF_SceneRootNode");
    if (!root) throw new Error("Elevator asset is missing its scene root");
    for (const child of root.children) child.visible = car ? child.name === "ElevatorCage_11" : !["ElevatorCage_11", "Wall_2", "Plane_16"].includes(child.name);
    clone.traverse((object) => {
      if (!(object instanceof THREE.Mesh)) return;
      object.raycast = () => {};
      object.material = Array.isArray(object.material) ? object.material.map(finish) : finish(object.material);
    });
    const upright = new THREE.Group(); upright.rotation.x = Math.PI / 2; upright.add(clone);
    const normalized = new THREE.Group(); normalized.position.set(-center.x, -center.y, -bounds.min.z); normalized.add(upright);
    return normalized;
  };
  const car = make(true), landing = make(false);
  return { car, landing, size: bounds.getSize(new THREE.Vector3()), materials: [...materials.values()] };
}
