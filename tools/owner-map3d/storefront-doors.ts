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

/** Cửa của toà nhà: cửa chính ra ngoài (`main`), cửa trong của sảnh đệm (`inner`), cửa thoát hiểm / lối phụ ra ngoài (`exit`). */
export type BuildingDoor = { id: string; kind: "main" | "inner" | "exit"; x: number; y: number; /** Góc xoay để mặt ngoài của cửa (-y) quay ra ngoài. */ angle: number; width: number; height: number };

/** Cửa ra ngoài rộng từ mức này là cửa chính, hẹp hơn là lối thoát hiểm / lối phụ (mét). */
const MAIN_WIDTH = 2.2;
/** Sảnh có cửa chính và nhỏ hơn mức này là sảnh đệm: cửa của nó sang sảnh trong cũng dựng cửa kính (m²). */
const VESTIBULE_AREA = 150;

function contains(space: Space, x: number, y: number) {
  const polygons = space.geometry.type === "Polygon" ? [space.geometry.coordinates] : space.geometry.type === "MultiPolygon" ? space.geometry.coordinates : [];
  return polygons.some(([ring]) => {
    let inside = false;
    for (let i = 0, j = (ring?.length ?? 0) - 1; i < (ring?.length ?? 0); j = i++) {
      const [ax, ay] = ring[i], [bx, by] = ring[j];
      if (ay > y !== by > y && x < ((bx - ax) * (y - ay)) / (by - ay) + ax) inside = !inside;
    }
    return inside;
  });
}

/**
 * Cửa ra vào của toà nhà: cửa chỉ một phía thuộc toà nhà, ở sảnh, hành lang hoặc cầu thang. Bản vẽ hay tách một cửa thành vài
 * đoạn nối nhau trên cùng bức tường và thêm nét cánh mở vuông góc: các đoạn được gộp, nét vuông góc bị bỏ.
 */
export function buildingDoors(openings: Feature<OpeningProps>[], spaces: Space[], solids: Feature<SolidProps>[] = []): BuildingDoor[] {
  const byId = new Map(spaces.map((space) => [space.spaceId, space]));
  type Part = { id: string; a: [number, number]; b: [number, number]; length: number; sides: Space[] };
  const parts: Part[] = openings.flatMap((opening) => {
    if (opening.geometry.type !== "LineString" || opening.properties.openingType !== "door") return [];
    const line = opening.geometry.coordinates;
    if (line.length < 2) return [];
    const a = line[0], b = line[line.length - 1], length = Math.hypot(b[0] - a[0], b[1] - a[1]);
    if (!Number.isFinite(length) || length < 0.6) return [];
    const ids = [opening.properties.spaceAId, opening.properties.spaceBId].filter(Boolean) as string[];
    const sides = ids.flatMap((id) => byId.get(id) ?? []);
    // Phòng của cửa không còn trong bản vẽ thì không biết cửa dẫn đi đâu: bỏ qua.
    return sides.length && sides.length === ids.length ? [{ id: opening.id ?? [...a, ...b].join(":"), a, b, length, sides }] : [];
  });

  // Gộp các đoạn cùng phương, cùng đường thẳng, cách nhau không quá 0,8 m.
  const outer = parts.filter(({ sides }) => sides.length === 1 && (walkways.has(sides[0].spaceType ?? "") || sides[0].spaceType === "stair"));
  const groups: { space: Space; id: string; a: [number, number]; b: [number, number] }[] = [];
  for (const part of [...outer].sort((p, q) => q.length - p.length)) {
    const space = part.sides[0];
    let used = false;
    for (const group of groups) {
      if (group.space !== space) continue;
      const length = Math.hypot(group.b[0] - group.a[0], group.b[1] - group.a[1]);
      const ux = (group.b[0] - group.a[0]) / length, uy = (group.b[1] - group.a[1]) / length;
      const along = [part.a, part.b].map(([x, y]) => (x - group.a[0]) * ux + (y - group.a[1]) * uy);
      const off = [part.a, part.b].map(([x, y]) => Math.abs((y - group.a[1]) * ux - (x - group.a[0]) * uy));
      const low = Math.min(...along), high = Math.max(...along);
      if (low > length + 0.8 || high < -0.8) continue;
      if (Math.max(...off) < 0.3) {
        const from = Math.min(0, low), to = Math.max(length, high), [gx, gy] = group.a;
        group.a = [gx + ux * from, gy + uy * from];
        group.b = [gx + ux * to, gy + uy * to];
        used = true;
        break;
      }
      // Nét cánh mở: cắt ngang cửa, gần vuông góc.
      if (Math.abs(along[1] - along[0]) < part.length * 0.3 && Math.min(...off) < part.length * 0.6) { used = true; break; }
    }
    if (!used) groups.push({ space, id: part.id, a: part.a, b: part.b });
  }

  const place = (id: string, kind: BuildingDoor["kind"], a: [number, number], b: [number, number], inside: Space): BuildingDoor => {
    const x = (a[0] + b[0]) / 2, y = (a[1] + b[1]) / 2, width = Math.hypot(b[0] - a[0], b[1] - a[1]);
    let nx = -(b[1] - a[1]) / width, ny = (b[0] - a[0]) / width;
    if (contains(inside, x + nx * 0.6, y + ny * 0.6)) { nx = -nx; ny = -ny; }
    return { id, kind, x, y, angle: Math.atan2(nx, -ny), width, height: Math.min(adjacentFacadeHeight([a, b], solids, 0.4) ?? 3, 4.5) };
  };
  const width = ({ a, b }: { a: [number, number]; b: [number, number] }) => Math.hypot(b[0] - a[0], b[1] - a[1]);
  const isMain = (group: (typeof groups)[number]) => group.space.spaceType !== "stair" && width(group) >= MAIN_WIDTH;
  const doors = groups.map((group) => place(group.id, isMain(group) ? "main" : "exit", group.a, group.b, group.space));

  const vestibules = new Set(groups.filter((group) => isMain(group) && (group.space.areaM2 ?? Infinity) < VESTIBULE_AREA).map((group) => group.space));
  for (const part of parts) {
    if (part.sides.length !== 2 || part.length < 1.2 || !part.sides.every((space) => walkways.has(space.spaceType ?? ""))) continue;
    const vestibule = part.sides.find((space) => vestibules.has(space)), hall = part.sides.find((space) => space !== vestibule);
    if (vestibule && hall) doors.push(place(part.id, "inner", part.a, part.b, hall));
  }
  return doors;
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
