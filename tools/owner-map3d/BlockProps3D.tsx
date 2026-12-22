"use client";

import { useThree } from "@react-three/fiber";
import { useEffect, useLayoutEffect, useMemo, useRef } from "react";
import * as THREE from "three";
import { fenceCorners, fencePosts, reasonIcon, reasonPaint, type BlockProp, type BlockReason } from "./block-props";
import Label3D from "./Label3D";
import { useReasonSign } from "./reason-sign";

// Mô hình 3D của chỗ đang bị chặn, chỉ hai dáng (đọc được từ xa trên kiosk):
// - vùng vẽ tay: nền kẻ sọc chéo màu lý do + viền đậm, tấm rào nhựa liền nhau quanh mép, cọc giao thông ở góc;
// - phòng, khu vực, gian hàng, thang, đoạn đường, điểm: rào chữ A chắn trước lối vào.
// Cả hai có cột biển tròn mang icon lý do (luôn quay về phía người xem) và nhãn chữ ở trên. Kích thước theo mét; rào, cọc,
// biển phóng to `P` lần so với đời thật.

const reasonLabels: Record<BlockReason, string> = { MAINTENANCE: "Bảo trì", CLEANING: "Vệ sinh", CONSTRUCTION: "Thi công / Cải tạo", SAFETY: "Sự cố an toàn", EVENT: "Sự kiện", OTHER: "Tạm đóng" };

type Point = [number, number];
const noRaycast = () => null;
const P = 1.8;
const CONE_HEIGHT = 0.75 * P;
/** Tấm rào nhựa: cao, dày, cách mặt sàn (chân đế ở dưới). */
const RAIL_HEIGHT = 0.5 * P;
const RAIL_THICK = 0.09 * P;
const RAIL_LIFT = 0.14 * P;
/** Cột biển: tâm mặt biển tròn và bán kính. */
const SIGN_Z = 2.1;
const SIGN_RADIUS = 0.72;

/** Sọc chéo hai màu cho thanh của rào chữ A: lặp theo chiều dài. */
function stripeTexture(main: string, accent: string) {
  const canvas = document.createElement("canvas");
  canvas.width = 64;
  canvas.height = 16;
  const context = canvas.getContext("2d")!;
  context.fillStyle = main;
  context.fillRect(0, 0, 64, 16);
  context.fillStyle = accent;
  for (let x = -16; x < 64; x += 32) {
    context.beginPath();
    context.moveTo(x, 16); context.lineTo(x + 16, 0); context.lineTo(x + 32, 0); context.lineTo(x + 16, 16);
    context.fill();
  }
  const texture = new THREE.CanvasTexture(canvas);
  texture.wrapS = THREE.RepeatWrapping;
  texture.colorSpace = THREE.SRGBColorSpace;
  return texture;
}

/** Sọc chéo màu lý do trên nền trong suốt, lặp theo mét (nền vùng bị chặn). */
function hatchTexture(color: string) {
  const canvas = document.createElement("canvas");
  canvas.width = 64;
  canvas.height = 64;
  const context = canvas.getContext("2d")!;
  context.fillStyle = color;
  context.globalAlpha = 0.16;
  context.fillRect(0, 0, 64, 64);
  context.globalAlpha = 0.5;
  for (let offset = -64; offset < 128; offset += 32) {
    context.beginPath();
    context.moveTo(offset, 64); context.lineTo(offset + 64, 0); context.lineTo(offset + 76, 0); context.lineTo(offset + 12, 64);
    context.fill();
  }
  const texture = new THREE.CanvasTexture(canvas);
  texture.wrapS = THREE.RepeatWrapping;
  texture.wrapT = THREE.RepeatWrapping;
  texture.colorSpace = THREE.SRGBColorSpace;
  // ShapeGeometry lấy toạ độ (mét) làm UV: một ô sọc = 1,4 m.
  texture.repeat.set(1 / 1.4, 1 / 1.4);
  return texture;
}

/** Nhiều bản sao của một khối (tấm rào, chân, cọc): một lần vẽ cho cả hàng rào. */
function Instances({ matrices, geometry, material }: { matrices: THREE.Matrix4[]; geometry: THREE.BufferGeometry; material: THREE.Material }) {
  const ref = useRef<THREE.InstancedMesh>(null);
  const invalidate = useThree((state) => state.invalidate);
  useLayoutEffect(() => {
    const mesh = ref.current;
    if (!mesh) return;
    matrices.forEach((matrix, index) => mesh.setMatrixAt(index, matrix));
    mesh.instanceMatrix.needsUpdate = true;
    mesh.computeBoundingSphere();
    invalidate();
  }, [matrices, invalidate]);
  useEffect(() => () => { geometry.dispose(); material.dispose(); }, [geometry, material]);
  return <instancedMesh key={matrices.length} ref={ref} args={[geometry, material, matrices.length]} raycast={noRaycast} frustumCulled={false} />;
}

const place = (x: number, y: number, z: number, angle = 0, scale: [number, number, number] = [1, 1, 1]) =>
  new THREE.Matrix4().compose(new THREE.Vector3(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(0, 0, angle)), new THREE.Vector3(...scale));

/** Khối nằm dọc đoạn a–b: đặt ở giữa, quay theo hướng đoạn, dài `length`, mặt cắt `size`. */
const along = ([ax, ay]: Point, [bx, by]: Point, z: number, length: number, size: [number, number]) =>
  place((ax + bx) / 2, (ay + by) / 2, z, Math.atan2(by - ay, bx - ax), [length, size[0], size[1]]);

/** Vùng vẽ tay: nền kẻ sọc + dải viền, tấm rào liền nhau dọc mép (dải phản quang trắng, chân đế ở mối nối), cọc ở góc. */
function Fence({ ring, color }: { ring: Point[]; color: string }) {
  const fill = useMemo(() => new THREE.ShapeGeometry(new THREE.Shape(ring.map(([x, y]) => new THREE.Vector2(x, y)))), [ring]);
  const hatch = useMemo(() => hatchTexture(color), [color]);
  useEffect(() => () => { fill.dispose(); hatch.dispose(); }, [fill, hatch]);

  const parts = useMemo(() => {
    const { posts, spans } = fencePosts(ring, 2.2);
    const corners = fenceCorners(ring);
    const edges = ring.map((point, index) => [point, ring[(index + 1) % ring.length]] as [Point, Point]);
    const length = (a: Point, b: Point) => Math.hypot(b[0] - a[0], b[1] - a[1]);
    const box = () => new THREE.BoxGeometry(1, 1, 1);
    const paint = (value: string, roughness = 0.55) => new THREE.MeshStandardMaterial({ color: value, roughness });
    return [
      { matrices: edges.map(([a, b]) => along(a, b, 0.09, length(a, b), [0.22, 0.02])), geometry: box(), material: new THREE.MeshBasicMaterial({ color }) },
      { matrices: spans.map(([a, b]) => along(a, b, RAIL_LIFT + RAIL_HEIGHT / 2, Math.max(0.1, length(a, b) - 0.08), [RAIL_THICK, RAIL_HEIGHT])), geometry: box(), material: paint(color) },
      { matrices: spans.map(([a, b]) => along(a, b, RAIL_LIFT + RAIL_HEIGHT * 0.62, Math.max(0.1, length(a, b) - 0.08), [RAIL_THICK + 0.012, RAIL_HEIGHT * 0.2])), geometry: box(), material: paint("#ffffff", 0.35) },
      { matrices: posts.map(([x, y], index) => { const [a, b] = spans[index]; return place(x, y, 0.03 * P, Math.atan2(b[1] - a[1], b[0] - a[0]) + Math.PI / 2, [0.42 * P, 0.1 * P, 0.06 * P]); }), geometry: box(), material: paint("#1f2937", 0.8) },
      { matrices: posts.map(([x, y]) => place(x, y, (RAIL_LIFT + RAIL_HEIGHT) / 2 + 0.02, 0, [0.08 * P, 0.08 * P, RAIL_LIFT + RAIL_HEIGHT + 0.04])), geometry: box(), material: paint("#374151", 0.6) },
      // Cọc giao thông ở góc: thân nón màu lý do, vòng trắng, đế vuông tối.
      { matrices: corners.map(([x, y]) => place(x, y, CONE_HEIGHT / 2)), geometry: new THREE.ConeGeometry(0.17 * P, CONE_HEIGHT, 16).rotateX(Math.PI / 2), material: paint(color, 0.5) },
      { matrices: corners.map(([x, y]) => place(x, y, CONE_HEIGHT * 0.55)), geometry: new THREE.CylinderGeometry(0.095 * P, 0.11 * P, 0.11 * P, 16).rotateX(Math.PI / 2), material: paint("#ffffff", 0.35) },
      { matrices: corners.map(([x, y]) => place(x, y, 0.025 * P, 0, [0.4 * P, 0.4 * P, 0.05 * P])), geometry: box(), material: paint("#1f2937", 0.8) },
    ];
  }, [ring, color]);

  return (
    <group>
      <mesh geometry={fill} position={[0, 0, 0.08]} raycast={noRaycast} renderOrder={2}>
        <meshBasicMaterial map={hatch} transparent depthWrite={false} side={THREE.DoubleSide} />
      </mesh>
      {parts.map((part, index) => <Instances key={index} {...part} />)}
    </group>
  );
}

/** Rào chữ A chắn ngang lối vào: hai cặp chân ở hai đầu, hai thanh sọc màu lý do; dài `length` mét. */
function Barrier({ x, y, angle, length, reason }: { x: number; y: number; angle: number; length: number; reason: BlockReason }) {
  const { main, accent } = reasonPaint[reason];
  const width = length / P;
  const stripes = useMemo(() => {
    const value = stripeTexture(main, accent);
    value.repeat.set(Math.max(2, Math.round(width * 2)), 1);
    return value;
  }, [main, accent, width]);
  useEffect(() => () => stripes.dispose(), [stripes]);
  return (
    <group position={[x, y, 0]} rotation={[0, 0, angle]} scale={P}>
      {[-1, 1].map((end) => (
        <group key={end} position={[end * (width / 2 - 0.1), 0, 0]}>
          {[1, -1].map((side) => (
            <mesh key={side} position={[0, side * 0.12, 0.42]} rotation={[side * 0.28, 0, 0]} raycast={noRaycast}>
              <boxGeometry args={[0.06, 0.04, 0.88]} />
              <meshStandardMaterial color="#374151" roughness={0.6} />
            </mesh>
          ))}
        </group>
      ))}
      {[0.72, 0.42].map((z) => (
        <mesh key={z} position={[0, 0, z]} raycast={noRaycast}>
          <boxGeometry args={[width, 0.04, 0.16]} />
          <meshStandardMaterial map={stripes} roughness={0.5} />
        </mesh>
      ))}
    </group>
  );
}

/** Cột biển: chân đế, cột, mặt biển tròn có icon lý do luôn quay về phía người xem (sprite). */
function SignPost({ x, y, reason }: { x: number; y: number; reason: BlockReason }) {
  const invalidate = useThree((state) => state.invalidate);
  const face = useReasonSign(reasonIcon[reason], reasonPaint[reason].main, invalidate);
  return (
    <group position={[x, y, 0]}>
      <mesh position={[0, 0, 0.04]} rotation={[Math.PI / 2, 0, 0]} raycast={noRaycast}>
        <cylinderGeometry args={[0.34, 0.4, 0.08, 20]} />
        <meshStandardMaterial color="#374151" roughness={0.7} />
      </mesh>
      <mesh position={[0, 0, SIGN_Z / 2]} rotation={[Math.PI / 2, 0, 0]} raycast={noRaycast}>
        <cylinderGeometry args={[0.05, 0.05, SIGN_Z, 10]} />
        <meshStandardMaterial color="#9ca3af" roughness={0.35} metalness={0.6} />
      </mesh>
      <sprite position={[0, 0, SIGN_Z]} scale={[SIGN_RADIUS * 2, SIGN_RADIUS * 2, 1]} raycast={noRaycast} renderOrder={6}>
        <spriteMaterial map={face} transparent toneMapped={false} />
      </sprite>
    </group>
  );
}

export default function BlockProps3D({ props, labelHeight, occluded }: { props: BlockProp[]; labelHeight: number; occluded: boolean }) {
  if (props.length === 0) return null;
  // Tầng đang bị tầng trên che (labelHeight 0): không dựng cột biển và nhãn để khỏi xuyên sàn tầng trên.
  const visible = labelHeight > 0;
  return (
    <group>
      {props.map((prop) => {
        const { main } = reasonPaint[prop.reason];
        const [sx, sy] = prop.sign;
        const text = reasonLabels[prop.reason];
        return (
          <group key={prop.blockId}>
            {prop.kind === "fence" && prop.ring && <Fence ring={prop.ring} color={main} />}
            {prop.barriers.map((item, index) => <Barrier key={index} {...item} reason={prop.reason} />)}
            {visible && <SignPost x={sx} y={sy} reason={prop.reason} />}
            {visible && <Label3D text={text} occluded={occluded} position={[sx, sy, SIGN_Z + SIGN_RADIUS + labelHeight * 0.75]} height={labelHeight} background={main} color="#ffffff" />}
          </group>
        );
      })}
    </group>
  );
}
