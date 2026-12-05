// Ported from wayflo-frontend origin/main 77eb5e8; data/placement comes from the native bridge.
"use client";

import { useEffect, useMemo } from "react";
import * as THREE from "three";
import { personModel } from "./person-model";

const noRaycast = () => null;

/** Người ở mốc chỉ đường, mặc định khuất sau vật cản trong cảnh. */
export default function RoutePerson({ position, angle, height, occluded = true }: { position: [number, number, number]; angle: number; height: number; occluded?: boolean }) {
  const geometry = personModel();
  const clear = useMemo(() => new THREE.ShaderMaterial({
    vertexShader: "void main() { gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); gl_Position.z = gl_Position.w * 0.99999; }",
    fragmentShader: "void main() { gl_FragColor = vec4(0.0); }",
    colorWrite: false,
    depthWrite: true,
    depthFunc: THREE.AlwaysDepth,
    transparent: true,
  }), []);
  useEffect(() => () => clear.dispose(), [clear]);
  return (
    <group position={position} rotation={[-Math.PI / 2, 0, 0]}>
      <mesh position={[0, 0, 0.02]} renderOrder={903} raycast={noRaycast}>
        <circleGeometry args={[height * 0.3, 40]} />
        <meshBasicMaterial color="#2563eb" depthTest={occluded} transparent opacity={0.28} />
      </mesh>
      <mesh position={[0, 0, 0.03]} renderOrder={904} raycast={noRaycast}>
        <ringGeometry args={[height * 0.27, height * 0.32, 40]} />
        <meshBasicMaterial color="#2563eb" depthTest={occluded} transparent />
      </mesh>
      <group rotation={[0, 0, angle]} scale={height / 1.82}>
        {!occluded && <mesh geometry={geometry} material={clear} renderOrder={905} raycast={noRaycast} />}
        <mesh geometry={geometry} renderOrder={906} raycast={noRaycast}>
          <meshStandardMaterial vertexColors roughness={0.7} transparent />
        </mesh>
      </group>
    </group>
  );
}
