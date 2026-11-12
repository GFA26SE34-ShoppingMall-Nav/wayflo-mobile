import { Group, Mesh } from 'three';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';

// Bake only visible meshes in a static asset, preserving transforms and materials.
// Attribute layouts are separate batches so UVs/normals are never discarded.
export function batchStaticModel(source) {
  source.updateMatrixWorld(true);
  const object = new Group();
  const geometries = [];
  const batches = new Map();
  source.traverseVisible(node => {
    if (!node.isMesh) return;
    const cloned = node.geometry.clone().applyMatrix4(node.matrixWorld);
    const geometry = cloned.index ? cloned.toNonIndexed() : cloned;
    if (geometry !== cloned) cloned.dispose();
    if (Array.isArray(node.material)) {
      const mesh = new Mesh(geometry, node.material);
      mesh.raycast = () => null;
      object.add(mesh); geometries.push(geometry);
      return;
    }
    const layout = Object.entries(geometry.attributes).sort(([a], [b]) => a.localeCompare(b))
      .map(([name, attr]) => `${name}:${attr.itemSize}:${attr.normalized}:${attr.array.constructor.name}`).join('|');
    const key = `${node.material.uuid}|${layout}`;
    if (!batches.has(key)) batches.set(key, { material: node.material, parts: [] });
    batches.get(key).parts.push(geometry);
  });
  for (const { material, parts } of batches.values()) {
    const merged = mergeGeometries(parts, false);
    if (!merged) {
      for (const geometry of parts) { object.add(new Mesh(geometry, material)); geometries.push(geometry); }
      continue;
    }
    parts.forEach(geometry => geometry.dispose());
    merged.computeBoundingBox(); merged.computeBoundingSphere();
    const mesh = new Mesh(merged, material);
    mesh.raycast = () => null;
    object.add(mesh); geometries.push(merged);
  }
  return { object, geometries };
}
