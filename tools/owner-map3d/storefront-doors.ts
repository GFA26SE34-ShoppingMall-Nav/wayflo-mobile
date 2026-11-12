import * as THREE from "three";
import type { Feature, OpeningProps, SolidProps, Space } from "@/lib/api/floor-maps";

export type StorefrontDoor = { id: string; x: number; y: number; angle: number; width: number; height: number; spaceId?: string; name?: string };
const walkways = new Set(["lobby", "corridor"]);
const isShop = (space: Space) => space.spaceType === "room" || space.spaceType === "shop";

function adjacentFacadeHeight(ends: number[][], solids: Feature<SolidProps>[], tolerance: number) {
  const tops = ends.flatMap(([px, py]) => {
    let nearest = Infinity;
    let top: number | undefined;
    for (const solid of solids) {
      const height = solid.properties.z1M ?? 3;
      if (!Number.isFinite(height) || height <= 0) continue;
      const polygons = solid.geometry.type === "Polygon" ? [solid.geometry.coordinates] : solid.geometry.type === "MultiPolygon" ? solid.geometry.coordinates : [];
      for (const polygon of polygons) for (const ring of polygon) {
        for (let index = 0; index < ring.length; index++) {
          const [ax, ay] = ring[index], [bx, by] = ring[(index + 1) % ring.length];
          const dx = bx - ax, dy = by - ay;
          const t = Math.max(0, Math.min(1, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy || 1)));
          const distance = Math.hypot(px - ax - t * dx, py - ay - t * dy);
          if (distance < nearest) { nearest = distance; top = height; }
        }
      }
    }
    return nearest <= tolerance && top !== undefined ? [top] : [];
  });
  return tops.length ? Math.min(...tops) : undefined;
}

/** Place only doors actually linking a shop to circulation/outside, not interior partitions or bare passages. */
export function storefrontDoors(openings: Feature<OpeningProps>[], spaces: Space[], solids: Feature<SolidProps>[] = []): StorefrontDoor[] {
  const byId = new Map(spaces.map((space) => [space.spaceId, space]));
  const seen = new Set<string>();
  return openings.flatMap((opening) => {
    if (opening.geometry.type !== "LineString" || opening.properties.openingType !== "door") return [];
    const line = opening.geometry.coordinates;
    if (line.length < 2) return [];
    const [ax, ay] = line[0], [bx, by] = line[line.length - 1];
    const length = Math.hypot(bx - ax, by - ay);
    if (!Number.isFinite(length) || length < 0.25) return [];
    const sides = [opening.properties.spaceAId, opening.properties.spaceBId].flatMap((id) => id && byId.has(id) ? [byId.get(id)!] : []);
    const shops = sides.filter(isShop);
    if (shops.length !== 1 || sides.some((space) => space !== shops[0] && !walkways.has(space.spaceType ?? ""))) return [];
    const width = opening.properties.widthM && Number.isFinite(opening.properties.widthM) && opening.properties.widthM > 0 ? opening.properties.widthM : length;
    const openingHead = opening.properties.headM && Number.isFinite(opening.properties.headM) && opening.properties.headM > 0 ? Math.min(opening.properties.headM, 3.2) : 2.2;
    // The visual facade is full-height beside the gap. Match that top; all three share RealismRig's wall scale.
    const height = adjacentFacadeHeight([line[0], line[line.length - 1]], solids, Math.max(0.3, (opening.properties.thicknessM ?? 0) / 2 + 0.05)) ?? openingHead;
    const x = (ax + bx) / 2, y = (ay + by) / 2;
    let angle = Math.atan2(by - ay, bx - ax);
    const shop = shops[0];
    if ((shop.anchorX - x) * -Math.sin(angle) + (shop.anchorY - y) * Math.cos(angle) > 0) angle += Math.PI;
    const key = [x, y, width].map((value) => Math.round(value * 100)).join(":");
    if (seen.has(key)) return [];
    seen.add(key);
    // A small outward offset keeps the frame clear of coplanar shop-front geometry.
    return [{ id: opening.id ?? key, x: x - Math.sin(angle) * 0.025, y: y + Math.cos(angle) * 0.025, angle, width, height, spaceId: shop.spaceId, name: shop.poiName ?? shop.name ?? "" }];
  });
}

/** The download is a catalog of 24 variants. Extract the closed double door only, baking its parent transforms. */
export function prepareGlassDoorModel(scene: THREE.Object3D) {
  scene.updateWorldMatrix(true, true);
  const variant = scene.getObjectByName("Glass_Door") ?? scene.getObjectByName("Glass Door");
  if (!variant) throw new Error("Glass door asset is missing the closed double-door model");
  const rotation = new THREE.Matrix4().makeRotationX(Math.PI / 2);
  const bounds = new THREE.Box3();
  const parts: { geometry: THREE.BufferGeometry; material: THREE.Material | THREE.Material[]; transparent: boolean }[] = [];
  variant.traverse((object) => {
    if (!(object instanceof THREE.Mesh)) return;
    const geometry = object.geometry.clone().applyMatrix4(rotation.clone().multiply(object.matrixWorld));
    geometry.computeBoundingBox(); bounds.union(geometry.boundingBox!);
    const original: THREE.Material[] = Array.isArray(object.material) ? object.material : [object.material];
    const materials = original.map((material) => {
      const copy = material.clone();
      if (copy.transparent) { copy.depthWrite = false; copy.side = THREE.DoubleSide; copy.forceSinglePass = true; }
      // Physical refraction renders the opaque building again into a separate
      // buffer. Map glass only needs tinted transparency, not that scene pass.
      if (copy instanceof THREE.MeshPhysicalMaterial && copy.transmission > 0) {
        copy.transmission = 0;
        copy.transparent = true;
        copy.opacity = Math.min(copy.opacity, 0.38);
        copy.depthWrite = false;
        copy.forceSinglePass = true;
      }
      return copy;
    });
    parts.push({ geometry, material: Array.isArray(object.material) ? materials : materials[0], transparent: materials.every((material) => material.transparent) });
  });
  if (bounds.isEmpty()) throw new Error("Glass door model contains no geometry");
  const center = bounds.getCenter(new THREE.Vector3()), size = bounds.getSize(new THREE.Vector3());
  for (const part of parts) part.geometry.translate(-center.x, -center.y, -bounds.min.z);
  return { parts, width: size.x, height: size.z };
}

export function glassDoorMatrices(doors: StorefrontDoor[], model: { width: number; height: number }) {
  return doors.map((door) => new THREE.Matrix4().compose(
    new THREE.Vector3(door.x, door.y, 0),
    new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 0, 1), door.angle),
    new THREE.Vector3(door.width / model.width, 1, door.height / model.height),
  ));
}

/** Reserve the upper facade for a lintel without increasing the building height. */
export function storefrontHeader(door: StorefrontDoor) {
  const height = Math.min(0.85, door.height * 0.28);
  const signWidth = Math.min(door.width * 0.85, height * 2.88);
  return { height, doorHeight: door.height - height, centerZ: door.height - height / 2, signWidth, signHeight: signWidth / 4 };
}
