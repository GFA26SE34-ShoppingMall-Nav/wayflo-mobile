"use client";

import { useFrame, useThree } from "@react-three/fiber";
import { useEffect, useLayoutEffect, useMemo, useRef } from "react";
import * as THREE from "three";
import type { GLTF } from "three/examples/jsm/loaders/GLTFLoader.js";
import { elevatorPose, elevatorShafts, prepareElevatorModel, type ElevatorLevel, type ElevatorShaft } from "./elevator-model";
import { batchStaticModel } from "./static-model.mjs";
import { prepareStaticElevatorStack } from "./static-elevator-model";

const noRaycast = () => null;

/** Simple Elevator with Animation by lhaegy.fu, CC-BY-4.0; full attribution beside the original asset. */
function Shaft({ model, shaft, shadows, animate }: { model: GLTF; shaft: ElevatorShaft; shadows: boolean; animate: boolean }) {
  const { scene, animations } = model;
  const car = useRef<THREE.Group>(null);
  const elapsed = useRef(0);
  const invalidate = useThree((state) => state.invalidate);
  const instances = useMemo(() => {
    const model = prepareElevatorModel(scene);
    const bakedGeometries: THREE.BufferGeometry[] = [];
    if (!animate) {
      const cabin = batchStaticModel(model.car), landing = batchStaticModel(model.landing);
      model.car = cabin.object; model.landing = landing.object;
      bakedGeometries.push(...cabin.geometries, ...landing.geometries);
    }
    const landings = Array.from({ length: shaft.landings.length }, () => model.landing.clone(true));
    const objects = [model.car, ...landings];
    const mixers = objects.flatMap((object) => {
      object.traverse((child) => {
        if (child instanceof THREE.Mesh) { child.castShadow = shadows; child.receiveShadow = shadows; child.raycast = noRaycast; }
      });
      if (!animate) return [];
      const mixer = new THREE.AnimationMixer(object);
      for (const clip of animations) mixer.clipAction(clip).play();
      return [mixer];
    });
    return { ...model, landings, mixers, bakedGeometries };
  }, [scene, animations, shaft.landings.length, shadows, animate]);
  useEffect(() => () => {
    instances.mixers.forEach((mixer) => { mixer.stopAllAction(); mixer.uncacheRoot(mixer.getRoot()); });
    instances.materials.forEach((material) => material.dispose());
    instances.bakedGeometries.forEach((geometry) => geometry.dispose());
  }, [instances]);
  const lowest = shaft.landings[0].z;
  const highest = shaft.landings[shaft.landings.length - 1].z;
  const gaps = shaft.landings.slice(1).map((landing, index) => landing.z - shaft.landings[index].z).filter((gap) => gap > 0);
  const carHeight = Math.min(3.4, (gaps.length ? Math.min(...gaps) : 4) * 0.85);
  const length = Math.min(shaft.length * 0.78, 3.2);
  const width = Math.min(shaft.width * 0.78, 3.2);
  const scale: [number, number, number] = [length / instances.size.x, width / instances.size.y, carHeight / instances.size.z];
  const height = highest - lowest + carHeight + 0.15;
  const clipDuration = animations[0]?.duration ?? 0;
  useLayoutEffect(() => {
    elapsed.current = 0;
    if (car.current) car.current.position.z = 0;
    instances.mixers.forEach(mixer => mixer.setTime(0));
  }, [instances, animate]);
  useFrame((_, delta) => {
    // Static native cabins must not evaluate every animation track on camera moves.
    if (!animate || shaft.landings.length < 2) return;
    const moving = animate && shaft.landings.length > 1;
    if (moving) elapsed.current += Math.min(delta, 0.1);
    const pose = elevatorPose(moving ? elapsed.current : 0, shaft.landings);
    if (car.current) car.current.position.z = pose.z - lowest;
    instances.mixers[0].setTime(pose.doorTime * clipDuration);
    instances.mixers.slice(1).forEach((mixer, index) => mixer.setTime(pose.atFloor === index ? pose.doorTime * clipDuration : 0));
    if (moving) invalidate();
  });
  return (
    <group position={[shaft.x, shaft.y, lowest]} rotation={[0, 0, shaft.angle]}>
      {/* One continuous transparent shaft and guide rails, not a stretched cabin. */}
      <mesh position={[0, 0, height / 2]} raycast={noRaycast}>
        <boxGeometry args={[length + 0.15, width + 0.15, height]} />
        <meshStandardMaterial color="#cce1ed" transparent opacity={0.1} depthWrite={false} roughness={0.15} side={THREE.DoubleSide} />
      </mesh>
      {[-1, 1].flatMap((sx) => [-1, 1].map((sy) => (
        <mesh key={`${sx}:${sy}`} position={[sx * (length + 0.15) / 2, sy * (width + 0.15) / 2, height / 2]} raycast={noRaycast} castShadow={shadows}>
          <boxGeometry args={[0.07, 0.07, height]} />
          <meshStandardMaterial color="#8997a3" metalness={0.5} roughness={0.35} />
        </mesh>
      )))}
      {shaft.landings.map((landing, index) => (
        <group key={landing.floorId} position={[0, 0, landing.z - lowest]} scale={scale}>
          <primitive object={instances.landings[index]} dispose={null} />
        </group>
      ))}
      <group ref={car} scale={scale}>
        <primitive object={instances.car} dispose={null} />
      </group>
    </group>
  );
}

function StaticStack({ model, shafts, animate }: { model: GLTF; shafts: ElevatorShaft[]; animate: boolean }) {
  const baked = useMemo(() => prepareStaticElevatorStack(model.scene, shafts, animate), [model.scene, shafts, animate]);
  const elapsed = useRef(0);
  const invalidate = useThree(state => state.invalidate);
  useLayoutEffect(() => { elapsed.current = 0; }, [baked]);
  useFrame((_, delta) => {
    if (!animate || !baked.cars.some(car => car.shaft.landings.length > 1)) return;
    elapsed.current += Math.min(delta, 0.1);
    for (const car of baked.cars) car.object.position.z = elevatorPose(elapsed.current, car.shaft.landings).z;
    invalidate();
  });
  useEffect(() => () => {
    baked.geometries.forEach((geometry: THREE.BufferGeometry) => geometry.dispose());
    baked.materials.forEach((material: THREE.Material) => material.dispose());
  }, [baked]);
  return <><primitive object={baked.object} dispose={null} />{baked.cars.map(car => <primitive key={car.shaft.id} object={car.object} dispose={null} />)}</>;
}

export default function Elevators3D({ model, levels, visibleFloorIds, spread, shadows, animate, lightweight = false }: { model: GLTF; levels: ElevatorLevel[]; visibleFloorIds: string[]; spread: number; shadows: boolean; animate: boolean; lightweight?: boolean }) {
  const shafts = useMemo(() => elevatorShafts(levels, spread, new Set(visibleFloorIds)), [levels, spread, visibleFloorIds]);
  return (!animate && !shadows) || lightweight ? <StaticStack model={model} shafts={shafts} animate={animate} /> : <>{shafts.map((shaft) => <Shaft key={shaft.id} model={model} shaft={shaft} shadows={shadows} animate={animate} />)}</>;
}
