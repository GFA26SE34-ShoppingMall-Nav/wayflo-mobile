import assert from 'node:assert/strict';
import { test } from 'node:test';
import { PerspectiveCamera, TOUCH, Plane, Raycaster, Vector2, Vector3 } from 'three';
import { cameraLimits, maxMapPolarAngle } from './camera-limits.mjs';
import { sceneFrame } from './scene-framing.mjs';
import { createRequire } from 'node:module';
import { TouchOrbitControls, touchTwistDelta } from './touch-controls.mjs';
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
  getBoundingClientRect() { return { left:0, top:0, width:this.clientWidth, height:this.clientHeight }; }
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

test('two-finger twist passes +/-180 seam, ignores tiny or invalid spans', () => {
  const p = angle => ({x: 100 * Math.cos(angle), y: 100 * Math.sin(angle)});
  const origin = {x:0,y:0};
  assert.ok(Math.abs(touchTwistDelta(origin,p(Math.PI-.01),origin,p(-Math.PI+.01))-.02) < 1e-9);
  assert.equal(touchTwistDelta(origin,{x:1,y:0},origin,{x:0,y:1}),0);
  assert.equal(touchTwistDelta(origin,null,origin,p(0)),0);
});

test('two-finger twist completes multiple full turns in both directions without tilt or lost gesture', () => {
  for (const direction of [1,-1]) {
    const {doc,canvas,controls,camera} = fixture();
    const polar = controls.getPolarAngle();
    const radius = camera.position.distanceTo(controls.target);
    let previous = controls.getAzimuthalAngle(), total = 0;
    const point = (angle, sign) => [200 + sign * 70 * Math.cos(angle), 300 + sign * 70 * Math.sin(angle)];
    const a = point(0,-1), b = point(0,1);
    canvas.emit('pointerdown',1,...a); canvas.emit('pointerdown',2,...b);
    for (let i=1;i<=144;i++) {
      const angle = direction * i * Math.PI/36;
      doc.emit('pointermove',1,...point(angle,-1));
      doc.emit('pointermove',2,...point(angle,1));
      const current = controls.getAzimuthalAngle();
      total += Math.atan2(Math.sin(current-previous),Math.cos(current-previous)); previous = current;
    }
    assert.ok(Math.abs(total - direction * 4*Math.PI)<1e-6);
    assert.ok(Math.abs(controls.getPolarAngle()-polar)<1e-9);
    assert.ok(Math.abs(camera.position.distanceTo(controls.target)-radius)<1e-6);
    assert.equal(controls.gestureMoved,true);
    doc.emit('pointerup',2); doc.emit('pointerup',1); controls.dispose();
  }
});

test('rotation-disabled flat mode keeps existing two-finger pan/zoom without twist', () => {
  const {doc,canvas,controls} = fixture();
  controls.enableRotate = false;
  const bearing = controls.getAzimuthalAngle();
  canvas.emit('pointerdown',1,100,200); canvas.emit('pointerdown',2,300,200);
  doc.emit('pointermove',1,200,100); doc.emit('pointermove',2,200,300);
  assert.ok(Math.abs(controls.getAzimuthalAngle()-bearing)<1e-9);
  controls.dispose();
});

test('the map reaches a nearly horizontal side view without orbiting beneath the target', () => {
  const { doc, canvas, camera, controls } = fixture();
  controls.maxPolarAngle = maxMapPolarAngle;
  controls.enableDamping = true;
  canvas.emit('pointerdown', 1, 150, 690);
  doc.emit('pointermove', 1, 150, 30);
  for (let i = 0; i < 60; i++) controls.update();
  assert.ok(Math.abs(controls.getPolarAngle() - maxMapPolarAngle) < 1e-6);
  assert.ok(controls.getPolarAngle() > 85 * Math.PI / 180);
  assert.ok(camera.position.y > controls.target.y);
  const bearing = controls.getAzimuthalAngle();
  doc.emit('pointermove', 1, 270, 30);
  for (let i = 0; i < 60; i++) controls.update();
  assert.ok(Math.abs(controls.getAzimuthalAngle() - bearing) > 0.3);
  assert.ok(camera.position.y > controls.target.y);
  doc.emit('pointerup', 1);
  controls.dispose();
});

test('damped twist settles smoothly and lift/re-touch does not add a rotation jump', () => {
  const {doc,canvas,controls,camera} = fixture();
  controls.enableDamping = true; controls.dampingFactor = .12;
  let manual = false;
  controls.addEventListener('start', () => { manual = true; });
  canvas.emit('pointerdown',1,100,200); canvas.emit('pointerdown',2,300,200);
  doc.emit('pointermove',1,200,100); doc.emit('pointermove',2,200,300);
  doc.emit('pointerup',2); doc.emit('pointerup',1);
  for (let i=0;i<160;i++) controls.update();
  const bearing = controls.getAzimuthalAngle();
  assert.ok(manual);
  assert.ok(Math.abs(bearing)>.5);
  canvas.emit('pointerdown',3,120,100); canvas.emit('pointerdown',4,220,180);
  assert.ok(Math.abs(controls.getAzimuthalAngle()-bearing)<1e-8);
  doc.emit('pointermove',4,240,200); doc.emit('pointerup',4);
  assert.doesNotThrow(() => doc.emit('pointermove',3,140,100));
  assert.ok(camera.position.toArray().every(Number.isFinite));
  doc.emit('pointerup',3); controls.dispose();
});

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

test('portrait rotation uses viewport width and queued moves preserve a full turn', () => {
  const {doc,canvas,camera,controls}=fixture();
  controls.deferPointerUpdates=true;
  const start=camera.position.clone();
  let angle=controls.getAzimuthalAngle(),turn=0;
  canvas.emit('pointerdown',1,0,300);
  for(let x=10;x<=400;x+=10){
    doc.emit('pointermove',1,x,300);
    if(x===10)assert.ok(camera.position.distanceTo(start)<1e-9,'pointer burst waits for render');
    controls.update();
    const next=controls.getAzimuthalAngle();
    turn+=Math.atan2(Math.sin(next-angle),Math.cos(next-angle));angle=next;
  }
  assert.ok(Math.abs(Math.abs(turn)-2*Math.PI)<1e-7);
  doc.emit('pointerup',1);controls.dispose();
});

test('off-centre pinch keeps the world point under the fingers instead of the building centre', () => {
  const {doc,canvas,camera,controls}=fixture();
  controls.zoomToCursor=true;controls.deferPointerUpdates=true;controls.enablePan=false;
  camera.lookAt(controls.target);camera.updateMatrixWorld();
  const ray=new Raycaster();ray.setFromCamera(new Vector2(.5,0),camera);
  const anchor=ray.ray.intersectPlane(new Plane(new Vector3(0,1,0),0),new Vector3());
  assert.ok(anchor);
  canvas.emit('pointerdown',1,270,350);canvas.emit('pointerdown',2,330,350);
  doc.emit('pointermove',1,240,350);doc.emit('pointermove',2,360,350);controls.update();
  camera.updateMatrixWorld();
  const after=anchor.clone().project(camera);
  assert.ok(Math.abs(after.x-.5)<1e-6,`anchor drifted to ${after.x}`);
  assert.ok(Math.abs(after.y)<1e-6);
  assert.ok(controls.target.length()>0,'focus follows the pinched area');
  doc.emit('pointerup',2);doc.emit('pointerup',1);controls.dispose();
});

test('repeated extreme zooms stay finite and within building-scaled camera bounds', () => {
  const {camera,controls}=fixture();
  const frame=sceneFrame([{bounds:[100,200,200,250],elevation:0}]);
  const limits=cameraLimits(frame,400/700);
  controls.minDistance=limits.minDistance;controls.maxDistance=limits.maxDistance;
  controls.cursor.fromArray(limits.center);controls.maxTargetRadius=limits.maxTargetRadius;
  controls.target.copy(controls.cursor);camera.position.copy(controls.target).add(new Vector3(20,30,40));controls.update();
  for(let i=0;i<100;i++){controls._dollyOut(.01);controls.update();}
  assert.ok(Math.abs(camera.position.distanceTo(controls.target)-limits.maxDistance)<1e-6);
  for(let i=0;i<100;i++){controls._dollyIn(.01);controls.update();}
  assert.ok(Math.abs(camera.position.distanceTo(controls.target)-limits.minDistance)<1e-6);
  controls.target.addScalar(1e6);controls.update();
  assert.ok(controls.target.distanceTo(controls.cursor)<=limits.maxTargetRadius+1e-6);
  assert.ok(camera.position.toArray().every(Number.isFinite));controls.dispose();
});

test('collapsed pinch does not send the camera to infinity or snap on re-separation', () => {
  const {doc,canvas,camera,controls}=fixture();
  controls.enablePan=false;controls.enableRotate=false;
  const start=camera.position.distanceTo(controls.target);
  canvas.emit('pointerdown',1,200,300);canvas.emit('pointerdown',2,201,300);
  doc.emit('pointermove',2,200,300);doc.emit('pointermove',2,300,300);
  assert.ok(Math.abs(camera.position.distanceTo(controls.target)-start)<1e-6);
  assert.ok(camera.position.toArray().every(Number.isFinite));
  doc.emit('pointerup',2);doc.emit('pointerup',1);controls.dispose();
});

test('low-angle view-plane pinch keeps an off-centre point anchored near the horizon', () => {
  const {doc,canvas,camera,controls}=fixture();
  controls.zoomToCursor=true;controls.screenSpacePanning=true;
  controls.deferPointerUpdates=true;controls.enablePan=false;
  camera.position.set(20,1,50);camera.lookAt(controls.target);camera.updateMatrixWorld();controls.update();
  const ray=new Raycaster();ray.setFromCamera(new Vector2(.5,.25),camera);
  const plane=new Plane().setFromNormalAndCoplanarPoint(camera.getWorldDirection(new Vector3()),controls.target);
  const anchor=ray.ray.intersectPlane(plane,new Vector3());
  canvas.emit('pointerdown',1,270,262.5);canvas.emit('pointerdown',2,330,262.5);
  doc.emit('pointermove',1,240,262.5);doc.emit('pointermove',2,360,262.5);controls.update();camera.updateMatrixWorld();
  const after=anchor.clone().project(camera);
  assert.ok(Math.abs(after.x-.5)<1e-6);assert.ok(Math.abs(after.y-.25)<1e-6);
  assert.ok(controls.target.length()>0,'zoom focus leaves the old building centre');
  doc.emit('pointerup',2);doc.emit('pointerup',1);controls.dispose();
});

test('new pinches choose geometry depth without moving the camera and can zoom past the old 4m stop', () => {
  const {doc,canvas,camera,controls}=fixture();
  controls.minDistance=.3;controls.enablePan=false;controls.enableRotate=false;
  let calls=0,depth=8,midpoint;
  controls.focusDepthAt=(x,y)=>{calls++;midpoint=[x,y];return depth;};
  const start=camera.position.clone(),quaternion=camera.quaternion.clone();
  canvas.emit('pointerdown',1,270,350);canvas.emit('pointerdown',2,330,350);
  assert.deepEqual(midpoint,[300,350]);
  assert.ok(camera.position.distanceTo(start)<1e-9);
  assert.ok(camera.quaternion.angleTo(quaternion)<1e-7);
  assert.ok(Math.abs(camera.position.distanceTo(controls.target)-8)<1e-8);
  doc.emit('pointermove',1,240,350);doc.emit('pointermove',2,360,350);
  assert.equal(calls,1,'geometry picking runs once per pinch, never per move');
  doc.emit('pointerup',2);doc.emit('pointerup',1);
  depth=1;
  canvas.emit('pointerdown',3,270,350);canvas.emit('pointerdown',4,330,350);
  doc.emit('pointermove',3,240,350);doc.emit('pointermove',4,360,350);
  assert.equal(calls,2);
  assert.ok(camera.position.distanceTo(controls.target)<1);
  assert.ok(camera.position.distanceTo(controls.target)>=.3-1e-6);
  doc.emit('pointerup',4);doc.emit('pointerup',3);controls.dispose();
});
