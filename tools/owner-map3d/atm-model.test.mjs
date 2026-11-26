import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import vm from 'node:vm';
import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { ATM_HEIGHT_M, atmRotation, atmSpots, prepareAtmModel } from './atm-model.ts';

const square = (x0, y0, x1, y1) => ({ type: 'Polygon', coordinates: [[[x0, y0], [x1, y0], [x1, y1], [x0, y1], [x0, y0]]] });
const room = (spaceId, amenityKind, anchorX = 2, anchorY = 2) => ({ spaceId, spaceType: 'room', amenityKind, anchorX, anchorY, geometry: square(0, 0, 4, 4) });
const door = (spaceAId, from, to) => ({ type: 'Feature', id: `d-${spaceAId}`, geometry: { type: 'LineString', coordinates: [from, to] }, properties: { openingType: 'door', spaceAId, spaceBId: 'corridor' } });

test('only ATM rooms get a machine', () => {
  assert.deepEqual(atmSpots([room('wc', 'RESTROOM'), room('shop', null)], []), []);
  assert.equal(atmSpots([room('atm', 'ATM')], []).length, 1);
});

test('a machine in a room with a door stands at the anchor and faces the door', () => {
  const [spot] = atmSpots([room('atm', 'ATM')], [door('atm', [1.5, 0], [2.5, 0]), door('other', [0, 1], [0, 2])]);
  assert.equal(spot.x, 2);
  assert.equal(spot.y, 2);
  assert.ok(Math.abs(spot.facing - -Math.PI / 2) < 1e-9, 'faces −Y towards the door at y = 0');
});

test('a machine in an open counter backs onto the nearest edge and faces inwards', () => {
  const [spot] = atmSpots([room('atm', 'ATM', 3, 2)], []);
  assert.ok(Math.abs(spot.facing - Math.PI) < 1e-9, 'nearest edge is x = 4, so the front looks towards −X');
  assert.ok(Math.abs(spot.x - 3.3) < 1e-9 && spot.y === 2, '0.7 m in front of the wall');
});

test('the model front (−Y) turns to the requested direction', () => {
  const front = new THREE.Vector3(0, -1, 0).applyAxisAngle(new THREE.Vector3(0, 0, 1), atmRotation(0));
  assert.ok(front.distanceTo(new THREE.Vector3(1, 0, 0)) < 1e-9);
});

test('the shipped asset stands upright on the floor at ATM height', async () => {
  globalThis.ProgressEvent ??= class extends Event { constructor(type, init) { super(type); Object.assign(this, init); } };
  const packed = readFileSync(new URL('../../assets/owner_map3d/models/atm.js', import.meta.url), 'utf8');
  const context = { window: {} };
  vm.runInNewContext(packed, context);
  const glb = Buffer.from(context.window.WayFloFixtureBytes.atm, 'base64');
  assert.equal(glb.toString('utf8', 0, 4), 'glTF');
  const jsonLength = glb.readUInt32LE(12);
  const json = JSON.parse(glb.toString('utf8', 20, 20 + jsonLength));
  const binary = glb.subarray(28 + jsonLength);
  json.buffers[0].uri = 'data:application/octet-stream;base64,' + binary.toString('base64');
  assert.equal(json.images.length, 3);
  for (const image of json.images) {
    assert.equal(image.uri, undefined, 'textures are embedded for offline loading');
    assert.ok(json.bufferViews[image.bufferView].byteLength > 0);
  }
  delete json.images; delete json.textures;
  for (const m of json.materials) { delete m.pbrMetallicRoughness?.baseColorTexture; delete m.normalTexture; delete m.emissiveTexture; }
  const { scene } = await new GLTFLoader().parseAsync(JSON.stringify(json), '');
  const { root, scale, size } = prepareAtmModel(scene);
  root.scale.setScalar(scale);
  root.updateMatrixWorld(true);
  const box = new THREE.Box3().setFromObject(root);
  assert.ok(Math.abs(box.min.z) < 1e-6, 'base on the floor');
  assert.ok(Math.abs(box.max.z - ATM_HEIGHT_M) < 1e-6, 'scaled to ATM height');
  assert.ok(size.z > size.x && size.z > size.y, 'upright: taller than wide');
});
