import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { TOUCH, MOUSE, Vector3 } from 'three';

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
      if (event.pointerType === 'touch' && this._pointers.length === 1 &&
          this.enableZoom && this.focusDepthAt) {
        const first = this._pointerPositions[this._pointers[0]];
        const depth = first && this.focusDepthAt((first.x + event.pageX) / 2, (first.y + event.pageY) / 2);
        if (Number.isFinite(depth) && depth > 0) {
          const forward = this.object.getWorldDirection(new Vector3());
          // Rebase depth without moving or turning the camera at pinch start.
          this.target.copy(this.object.position).addScaledVector(forward, Math.max(depth, this.minDistance * 2));
        }
      }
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
      this._handlingPointerMove = true;
      try { move(event); } finally { this._handlingPointerMove = false; }
      // A burst of Android touch events queues one R3F frame, not one camera
      // matrix update per event. The render loop applies the accumulated deltas.
      if (this.deferPointerUpdates) this.dispatchEvent({ type: 'change' });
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

  update(delta) {
    if (this.deferPointerUpdates && this._handlingPointerMove) return false;
    return super.update(delta);
  }

  _handleTouchMoveRotate(event) {
    if (this._pointers.length !== 1) return super._handleTouchMoveRotate(event);
    this._rotateEnd.set(event.pageX, event.pageY);
    this._rotateDelta.subVectors(this._rotateEnd, this._rotateStart).multiplyScalar(this.rotateSpeed);
    this._rotateLeft(2 * Math.PI * this._rotateDelta.x / Math.max(this.domElement.clientWidth, 1));
    this._rotateUp(2 * Math.PI * this._rotateDelta.y / Math.max(this.domElement.clientHeight, 1));
    this._rotateStart.copy(this._rotateEnd);
  }

  _handleTouchMoveDolly(event) {
    const other = this._getSecondPointerPosition(event);
    const distance = other && Math.hypot(event.pageX-other.x, event.pageY-other.y);
    if (!Number.isFinite(distance) || distance < 8) { this._dollyStart.y = 0; return; }
    if (this._dollyStart.y < 8) { this._dollyStart.y = distance; return; }
    super._handleTouchMoveDolly(event);
  }

  setDragMode(mode) {
    // Pan along the floor plane, not vertically off the selected floor.
    this.screenSpacePanning = false;
    this.touches.ONE = mode === 'rotate' ? TOUCH.ROTATE : TOUCH.PAN;
    this.mouseButtons.LEFT = mode === 'rotate' ? MOUSE.ROTATE : MOUSE.PAN;
    this.touches.TWO = TOUCH.DOLLY_PAN;
  }

}
