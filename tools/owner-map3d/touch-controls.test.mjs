import assert from 'node:assert/strict';
import { test } from 'node:test';
import { PerspectiveCamera, TOUCH } from 'three';
import { createRequire } from 'node:module';
import { TouchOrbitControls } from './touch-controls.mjs';
const require = createRequire(import.meta.url);
const { OrbitControls: LegacyOrbitControls } = require('./node_modules/three-stdlib/controls/OrbitControls.cjs');

class Surface {
  listeners = new Map();
  style = {};
  clientWidth = 400;
  clientHeight = 700;
  constructor(document) { this.ownerDocument = document ?? this; }
  getRootNode() { return this.ownerDocument; }
  setPointerCapture() {}
  releasePointerCapture() {}
  addEventListener(type, callback) {
    if (!this.listeners.has(type)) this.listeners.set(type, new Set());
    this.listeners.get(type).add(callback);
  }
  removeEventListener(type, callback) { this.listeners.get(type)?.delete(callback); }
  emit(type, id, x = 120, y = 120, pointerType = 'touch') {
    const event = { type, pointerId: id, pointerType, button: 0, pageX: x, pageY: y,
      clientX: x, clientY: y, preventDefault() {} };
    for (const callback of [...this.listeners.get(type) ?? []]) callback(event);
  }
}
function fixture(Control = TouchOrbitControls) {
  const doc = new Surface();
  const canvas = new Surface(doc);
  const camera = new PerspectiveCamera(42, 400 / 700, 0.1, 3000);
  camera.position.set(20, 30, 40);
  const controls = new Control(camera);
  controls.setDragMode?.('rotate');
  controls.connect(canvas);
  return { doc, canvas, camera, controls };
}

test('reproduces legacy missing-x error; replacement handles mixed pointers safely', () => {
  const old = fixture(LegacyOrbitControls);
  old.canvas.emit('pointerdown', 1, 120, 120, 'mouse');
  old.canvas.emit('pointerdown', 2, 240, 120);
  assert.throws(() => old.doc.emit('pointermove', 2, 280, 120), /reading 'x'/);
  old.controls.dispose();
  const fixed = fixture();
  fixed.canvas.emit('pointerdown', 1, 120, 120, 'mouse');
  assert.doesNotThrow(() => fixed.canvas.emit('pointerdown', 2, 240, 120));
  assert.doesNotThrow(() => fixed.doc.emit('pointermove', 2, 280, 120));
  fixed.controls.dispose();
});

test('one finger rotates; two fingers zoom; remaining finger continues after lift', () => {
  const { doc, canvas, camera, controls } = fixture();
  const before = camera.position.clone();
  canvas.emit('pointerdown', 1);
  doc.emit('pointermove', 1, 180, 160);
  assert.ok(camera.position.distanceTo(before) > 0);
  canvas.emit('pointerdown', 2, 240, 160);
  const distance = camera.position.distanceTo(controls.target);
  doc.emit('pointermove', 2, 300, 160);
  assert.notEqual(camera.position.distanceTo(controls.target), distance);
  doc.emit('pointerup', 2, 300, 160);
  assert.doesNotThrow(() => doc.emit('pointermove', 1, 190, 170));
  doc.emit('pointerup', 1);
  controls.dispose();
});

test('ignores stale gestures and missing second-finger coordinates instead of crashing', () => {
  const { doc, canvas, camera, controls } = fixture();
  canvas.emit('pointerdown', 1);
  canvas.emit('pointerdown', 2, 240, 120);
  const before = camera.position.clone();
  doc.emit('pointermove', 99, 400, 400);
  assert.equal(camera.position.distanceTo(before), 0);
  delete controls._pointerPositions[2];
  assert.doesNotThrow(() => doc.emit('pointermove', 1, 140, 140));
  assert.equal(camera.position.distanceTo(before), 0);
  // Ending the incomplete gesture permits a fresh valid gesture.
  canvas.emit('pointercancel', 2);
  doc.emit('pointerup', 1);
  canvas.emit('pointerdown', 3);
  doc.emit('pointermove', 3, 180, 180);
  assert.ok(camera.position.distanceTo(before) > 0);
  controls.dispose();
});

test('duplicate down and unrelated cancellation do not corrupt active gesture', () => {
  const { doc, canvas, controls } = fixture();
  canvas.emit('pointerdown', 1);
  canvas.emit('pointerdown', 1);
  assert.deepEqual(controls._pointers, [1]);
  canvas.emit('pointercancel', 99);
  assert.deepEqual(controls._pointers, [1]);
  assert.doesNotThrow(() => doc.emit('pointermove', 1, 150, 150));
  controls.dispose();
});

test('ending a gesture with missing retained-finger data resets it safely', () => {
  const { doc, canvas, controls } = fixture();
  canvas.emit('pointerdown', 1);
  canvas.emit('pointerdown', 2, 240, 120);
  delete controls._pointerPositions[1];
  assert.doesNotThrow(() => doc.emit('pointerup', 2));
  assert.deepEqual(controls._pointers, []);
  assert.equal(doc.listeners.get('pointermove')?.size, 0);
  canvas.emit('pointerdown', 3);
  assert.doesNotThrow(() => doc.emit('pointermove', 3, 170, 170));
  controls.dispose();
});

test('floor reset disposes document listeners and pointer state', () => {
  const { doc, canvas, controls } = fixture();
  canvas.emit('pointerdown', 1);
  canvas.emit('pointerdown', 2, 240, 120);
  controls.dispose();
  assert.equal(doc.listeners.get('pointermove')?.size, 0);
  assert.equal(doc.listeners.get('pointerup')?.size, 0);
  assert.equal(canvas.listeners.get('pointerdown')?.size, 0);
  assert.deepEqual(controls._pointers, []);
  assert.deepEqual(controls._pointerPositions, {});
});

test('drag remains marked after release; a new tap clears the click guard', () => {
  const { doc, canvas, controls } = fixture();
  canvas.emit('pointerdown', 1);
  doc.emit('pointermove', 1, 220, 160);
  doc.emit('pointerup', 1);
  assert.equal(controls.gestureMoved, true);
  canvas.emit('pointerdown', 2);
  doc.emit('pointerup', 2);
  assert.equal(controls.gestureMoved, false);
  controls.dispose();
});

test('one finger rotates beyond a full turn without azimuth limits', () => {
  const { doc, canvas, controls } = fixture();
  assert.equal(controls.minAzimuthAngle, -Infinity);
  assert.equal(controls.maxAzimuthAngle, Infinity);
  let previous = controls.getAzimuthalAngle();
  let rotation = 0;
  for (let gesture = 0; gesture < 4; gesture++) {
    canvas.emit('pointerdown', gesture, 80, 120);
    for (let x = 90; x <= 380; x += 10) {
      doc.emit('pointermove', gesture, x, 120);
      const current = controls.getAzimuthalAngle();
      let delta = current - previous;
      if (delta > Math.PI) delta -= 2 * Math.PI;
      if (delta < -Math.PI) delta += 2 * Math.PI;
      rotation += delta;
      previous = current;
    }
    doc.emit('pointerup', gesture);
  }
  assert.ok(Math.abs(rotation) > 2 * Math.PI);
  controls.dispose();
});

test('two fingers zoom and pan without interpreting it as a tap', () => {
  const { doc, canvas, camera, controls } = fixture();
  assert.equal(controls.touches.TWO, TOUCH.DOLLY_PAN);
  const target = controls.target.clone();
  const distance = camera.position.distanceTo(target);
  canvas.emit('pointerdown', 1, 120, 120);
  canvas.emit('pointerdown', 2, 240, 120);
  doc.emit('pointermove', 1, 140, 140);
  doc.emit('pointermove', 2, 280, 140);
  assert.ok(controls.target.distanceTo(target) > 0);
  assert.notEqual(camera.position.distanceTo(controls.target), distance);
  doc.emit('pointerup', 2);
  doc.emit('pointerup', 1);
  assert.equal(controls.gestureMoved, true);
  assert.ok(camera.position.toArray().every(Number.isFinite));
  controls.dispose();
});

test('pan/rotate switch preserves camera; one-finger pan does not change bearing', () => {
  const { doc, canvas, camera, controls } = fixture();
  controls.setDragMode('pan');
  const target = controls.target.clone();
  const bearing = controls.getAzimuthalAngle();
  canvas.emit('pointerdown', 1);
  doc.emit('pointermove', 1, 220, 160);
  doc.emit('pointerup', 1);
  assert.ok(controls.target.distanceTo(target) > 0);
  assert.equal(controls.target.y, target.y);
  assert.ok(Math.abs(controls.getAzimuthalAngle() - bearing) < 1e-9);
  const position = camera.position.toArray();
  const afterPan = controls.target.toArray();
  controls.setDragMode('rotate');
  assert.deepEqual(camera.position.toArray(), position);
  assert.deepEqual(controls.target.toArray(), afterPan);
  canvas.emit('pointerdown', 2);
  doc.emit('pointermove', 2, 220, 120);
  doc.emit('pointerup', 2);
  assert.ok(Math.abs(controls.getAzimuthalAngle() - bearing) > 0.1);
  controls.dispose();
});
