import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { TOUCH, MOUSE } from 'three';

// A WebView can deliver document-level moves from a different canvas/gesture
// after a floor reset. Do not use them as a second finger in this controller.
export class TouchOrbitControls extends OrbitControls {
  constructor(camera) {
    super(camera);
    this.gestureMoved = false;
    this._gestureStarts = new Map();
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
      move(event);
    };
    this._onPointerUp = (event) => {
      if (!this._isTrackingPointer(event)) return;
      this._gestureStarts.delete(event.pointerId);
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
  }

  setDragMode(mode) {
    // Pan along the floor plane, not vertically off the selected floor.
    this.screenSpacePanning = false;
    this.touches.ONE = mode === 'rotate' ? TOUCH.ROTATE : TOUCH.PAN;
    this.mouseButtons.LEFT = mode === 'rotate' ? MOUSE.ROTATE : MOUSE.PAN;
    this.touches.TWO = TOUCH.DOLLY_PAN;
  }

}
