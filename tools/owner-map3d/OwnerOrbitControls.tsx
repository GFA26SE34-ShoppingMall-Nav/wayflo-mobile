import { useEffect, useMemo } from 'react';
import { useFrame, useThree } from '@react-three/fiber';
import { TouchOrbitControls } from './touch-controls.mjs';

// Use the controller shipped with the same Three.js version as the renderer.
// The old three-stdlib touch implementation could dereference a missing finger.
export function OwnerOrbitControls({ target, maxPolarAngle, onGestureChange, dragMode = 'rotate', flat = false }: {
  target?: [number, number, number]; maxPolarAngle: number;
  onGestureChange?: (moved: boolean) => void;
  dragMode?: 'pan' | 'rotate';
  flat?: boolean;
}) {
  const { camera, gl, get, set, invalidate } = useThree();
  const controls = useMemo(() => new TouchOrbitControls(camera), [camera]);
  const [x, y, z] = target ?? [];
  useEffect(() => {
    controls.enableDamping = true;
    controls.dampingFactor = 0.12;
    controls.enableRotate = !flat;
    controls.enableZoom = true;
    controls.enablePan = true;
    controls.minAzimuthAngle = -Infinity;
    controls.maxAzimuthAngle = Infinity;
    controls.minPolarAngle = flat ? 0.001 : 0.15;
    controls.maxPolarAngle = flat ? 0.001 : maxPolarAngle;
    if (x != null && y != null && z != null) controls.target.set(x, y, z);
    controls.update();
    invalidate();
  }, [controls, x, y, z, maxPolarAngle, invalidate, flat]);
  useEffect(() => {
    controls.setDragMode(dragMode);
  }, [controls, dragMode]);
  useEffect(() => {
    const previous = get().controls;
    const onChange = () => {
      onGestureChange?.(controls.gestureMoved);
      invalidate();
    };
    const onStart = () => {
      onGestureChange?.(controls.gestureMoved);
    };
    controls.connect(gl.domElement);
    controls.addEventListener('change', onChange);
    controls.addEventListener('start', onStart);
    set({ controls });
    return () => {
      controls.removeEventListener('change', onChange);
      controls.removeEventListener('start', onStart);
      controls.dispose();
      if (get().controls === controls) set({ controls: previous });
    };
  }, [controls, gl, get, set, invalidate, onGestureChange]);
  useFrame((_, delta) => {
    if (controls.enabled) controls.update(delta);
  }, -1);
  return null;
}
