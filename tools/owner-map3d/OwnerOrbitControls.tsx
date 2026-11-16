import { useEffect, useMemo } from 'react';
import { useFrame, useThree } from '@react-three/fiber';
import { TouchOrbitControls } from './touch-controls.mjs';
import { cameraLimits } from './camera-limits.mjs';
import { Raycaster, Vector2, Vector3 } from 'three';

// Use the controller shipped with the same Three.js version as the renderer.
// The old three-stdlib touch implementation could dereference a missing finger.
export function OwnerOrbitControls({ target, frame, maxPolarAngle, onGestureChange, dragMode = 'rotate', flat = false }: {
  frame?: Parameters<typeof cameraLimits>[0];
  target?: [number, number, number]; maxPolarAngle: number;
  onGestureChange?: (moved: boolean) => void;
  dragMode?: 'pan' | 'rotate';
  flat?: boolean;
}) {
  const { camera, scene, gl, get, set, size, invalidate } = useThree();
  const controls = useMemo(() => new TouchOrbitControls(camera), [camera]);
  const [x, y, z] = target ?? [];
  useEffect(() => {
    controls.enableDamping = true;
    controls.dampingFactor = 0.12;
    controls.enableRotate = !flat;
    controls.enableZoom = true;
    controls.enablePan = true;
    controls.zoomToCursor = true;
    controls.deferPointerUpdates = true;
    controls.minAzimuthAngle = -Infinity;
    controls.maxAzimuthAngle = Infinity;
    controls.minPolarAngle = flat ? 0.001 : 0.15;
    controls.maxPolarAngle = flat ? 0.001 : maxPolarAngle;
    if (x != null && y != null && z != null) controls.target.set(x, y, z);
    controls.update();
    invalidate();
  }, [controls, x, y, z, maxPolarAngle, invalidate, flat]);
  const limits = frame ? cameraLimits(frame, size.width / Math.max(size.height, 1), (camera as any).fov ?? 42, flat) : null;
  const [cx, cy, cz] = limits?.center ?? [];
  useEffect(() => {
    if (!limits) return;
    controls.minDistance = limits.minDistance;
    controls.maxDistance = limits.maxDistance;
    controls.maxTargetRadius = limits.maxTargetRadius;
    controls.cursor.set(cx!, cy!, cz!);
    controls.update(); invalidate();
  }, [controls, limits?.minDistance, limits?.maxDistance, limits?.maxTargetRadius, cx, cy, cz, invalidate]);
  useEffect(() => {
    controls.setDragMode(dragMode);
    // Free 3D exploration uses the view plane: cursor zoom remains anchored
    // even near the horizon, where OrbitControls' floor-plane mode gives up.
    controls.screenSpacePanning = !flat;
  }, [controls, dragMode, flat]);
  useEffect(() => {
    const ray = new Raycaster() as Raycaster & { firstHitOnly: boolean };
    ray.firstHitOnly = true;
    const point = new Vector2(), forward = new Vector3();
    controls.focusDepthAt = flat ? undefined : (pageX: number, pageY: number) => {
      const rect = gl.domElement.getBoundingClientRect();
      point.set((pageX - window.scrollX - rect.left) / rect.width * 2 - 1,
        1 - (pageY - window.scrollY - rect.top) / rect.height * 2);
      camera.updateMatrixWorld();
      ray.near = (camera as any).near ?? 0.1;
      ray.far = controls.maxDistance;
      ray.setFromCamera(point, camera);
      const hit = ray.intersectObjects(scene.children, true).find(hit => hit.object.visible);
      return hit ? hit.point.clone().sub(camera.position).dot(camera.getWorldDirection(forward)) : undefined;
    };
    return () => { controls.focusDepthAt = undefined; };
  }, [controls, camera, scene, gl, flat]);
  useEffect(() => {
    const previous = get().controls;
    const onChange = () => {
      onGestureChange?.(controls.gestureMoved);
      invalidate();
    };
    const onStart = () => {
      onGestureChange?.(controls.gestureMoved);
      invalidate();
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
