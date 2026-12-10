// Ported from wayflo-frontend origin/main 77eb5e8; data/placement comes from the native bridge.
"use client";

import { useEffect, useMemo } from "react";
import * as THREE from "three";
import { personModel } from "./person-model";

const noRaycast = () => null;

// The arrow faces -Y in the model's local floor plane, just like the person.
function makeDirectionArrow() {
  const shape = new THREE.Shape();
  shape.moveTo(0, -0.62);
  shape.lineTo(0.3, -0.12);
  shape.lineTo(0.13, -0.17);
  shape.lineTo(0, -0.02);
  shape.lineTo(-0.13, -0.17);
  shape.lineTo(-0.3, -0.12);
  shape.closePath();
  return new THREE.ShapeGeometry(shape);
}

/** Người ở mốc chỉ đường, mặc định khuất sau vật cản trong cảnh. */
export default function RoutePerson({ position, angle, height, occluded = true, showDirection = false }: {
  position: [number, number, number]; angle: number; height: number; occluded?: boolean; showDirection?: boolean;
}) {
  const geometry = personModel();
  const arrow = useMemo(makeDirectionArrow, []);
  const outline = useMemo(() => new THREE.ShaderMaterial({
    vertexShader: "void main() { gl_Position = projectionMatrix * modelViewMatrix * vec4(position + normal * 0.035, 1.0); }",
    fragmentShader: "void main() { gl_FragColor = vec4(1.0); }",
    side: THREE.BackSide,
    depthTest: occluded,
    depthWrite: false,
    transparent: true,
  }), [occluded]);
  const clear = useMemo(() => new THREE.ShaderMaterial({
    vertexShader: "void main() { gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0); gl_Position.z = gl_Position.w * 0.99999; }",
    fragmentShader: "void main() { gl_FragColor = vec4(0.0); }",
    colorWrite: false,
    depthWrite: true,
    depthFunc: THREE.AlwaysDepth,
    transparent: true,
  }), []);
  useEffect(() => () => clear.dispose(), [clear]);
  useEffect(() => () => outline.dispose(), [outline]);
  useEffect(() => () => arrow.dispose(), [arrow]);
  return (
    <group position={position} rotation={[-Math.PI / 2, 0, 0]}>
      <mesh position={[0, 0, 0.02]} renderOrder={903} raycast={noRaycast}>
        <circleGeometry args={[height * 0.3, 40]} />
        <meshBasicMaterial color={showDirection ? "#ffffff" : "#2563eb"} depthTest={occluded}
          depthWrite={false} transparent opacity={showDirection ? 0.92 : 0.28} />
      </mesh>
      <mesh position={[0, 0, 0.03]} renderOrder={904} raycast={noRaycast}>
        <ringGeometry args={[height * 0.27, height * 0.32, 40]} />
        <meshBasicMaterial color="#2563eb" depthTest={occluded} transparent />
      </mesh>
      <group rotation={[0, 0, angle]}>
        {showDirection && <mesh geometry={arrow} position={[0, -height * 0.31, 0.04]}
          scale={height * 0.42} renderOrder={904} raycast={noRaycast}>
          <meshBasicMaterial color="#2563eb" depthTest={occluded} depthWrite={false} transparent />
        </mesh>}
        <group scale={height / 1.82}>
          {!occluded && <mesh geometry={geometry} material={clear} renderOrder={905} raycast={noRaycast} />}
          <mesh geometry={geometry} material={outline} renderOrder={905.5} raycast={noRaycast} />
          <mesh geometry={geometry} renderOrder={906} raycast={noRaycast}>
            <meshStandardMaterial vertexColors roughness={0.7} transparent />
          </mesh>
        </group>
      </group>
    </group>
  );
}
