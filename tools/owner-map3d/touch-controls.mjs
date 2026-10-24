import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { TOUCH, MOUSE } from 'three';

// Signed screen-space twist, continuous through the atan2 +/- PI seam.
export function touchTwistDelta(a, b, nextA, nextB) {
  const points = [a, b, nextA, nextB];
  if (points.some(p => !p || !Number.isFinite(p.x) || !Number.isFinite(p.y))) return 0;
  if (Math.hypot(b.x - a.x, b.y - a.y) < 16 ||
      Math.hypot(nextB.x - nextA.x, nextB.y - nextA.y) < 16) return 0;
  const delta = Math.atan2(nextB.y - nextA.y, nextB.x - nextA.x) - Math.atan2(b.y - a.y, b.x - a.x);
  return Math.atan2(Math.sin(delta), Math.cos(delta));
}

// A WebView can deliver document-level moves from a different canvas/gesture
// after a floor reset. Do not use them as a second finger in this controller.
export class TouchOrbitControls extends OrbitControls {
  constructor(camera) {
    super(camera);
    this.gestureMoved = false;
    this._gestureStarts = new Map();
    this._pointerKinds = new Map();
    const down = this._onPointerDown;
    const move = this._onPointerMove;
    const up = this._onPointerUp;
    this._onPointerDown = (event) => {
      if (!this.enabled || this._isTrackingPointer(event)) return;
      if (!this._pointers.length) {
        this.gestureMoved = false;
        this._gestureStarts.clear();
      }
      this._gestureStarts.set(event.pointerId, [event.pageX, event.pageY]);
      this._pointerKinds.set(event.pointerId, event.pointerType);
      if (event.pointerType === 'touch' && this._pointers.length > 0) this.gestureMoved = true;
      // Keep coordinates for every active pointer, including mouse/stylus.
      this._trackPointer(event);
      down(event);
    };
    this._onPointerMove = (event) => {
      if (!this._isTrackingPointer(event)) return;
      const start = this._gestureStarts.get(event.pointerId);
      if (start && Math.hypot(event.pageX - start[0], event.pageY - start[1]) > 5) {
        this.gestureMoved = true;
      }
      if (event.pointerType === 'touch' && this._pointers.some(
        (id) => !this._pointerPositions[id],
      )) return;
      let twist = 0;
      if (this.enabled && this.enableRotate && event.pointerType === 'touch' &&
          this._pointers.length === 2 && this._pointers.every(id => this._pointerKinds.get(id) === 'touch')) {
        const [first, second] = this._pointers;
        const a = this._pointerPositions[first], b = this._pointerPositions[second];
        const next = { x: event.pageX, y: event.pageY };
        twist = touchTwistDelta(a, b, first === event.pointerId ? next : a, second === event.pointerId ? next : b);
        // Queue alongside dolly/pan so OrbitControls applies all transforms in
        // its single update, including damping, without changing camera tilt.
        if (twist) {
          this._rotateLeft(-twist);
          this.gestureMoved = true;
        }
      }
      move(event);
      if (twist && !this.enableZoom && !this.enablePan) this.update();
    };
    this._onPointerUp = (event) => {
      if (!this._isTrackingPointer(event)) return;
      this._gestureStarts.delete(event.pointerId);
      this._pointerKinds.delete(event.pointerId);
      if (this._pointers.some((id) => id !== event.pointerId && !this._pointerPositions[id])) {
        const element = this.domElement;
        this.disconnect();
        this.connect(element);
        return;
      }
      up(event);
    };
  }

  disconnect() {
    super.disconnect();
    this._gestureStarts?.clear();
    this._pointerKinds?.clear();
  }

  setDragMode(mode) {
    // Pan along the floor plane, not vertically off the selected floor.
    this.screenSpacePanning = false;
    this.touches.ONE = mode === 'rotate' ? TOUCH.ROTATE : TOUCH.PAN;
    this.mouseButtons.LEFT = mode === 'rotate' ? MOUSE.ROTATE : MOUSE.PAN;
    this.touches.TWO = TOUCH.DOLLY_PAN;
  }

}
