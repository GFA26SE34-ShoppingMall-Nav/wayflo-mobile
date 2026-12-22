"use client";

import { useThree } from "@react-three/fiber";
import { useEffect, useLayoutEffect, useMemo, useRef } from "react";
import * as THREE from "three";


import { fencePosts, reasonPaint, type BlockProp, type BlockReason } from "./block-props";
import { storefrontHeader, type StorefrontDoor } from "./storefront-doors";
import Label3D from "./Label3D";

// Mô hình 3D của chỗ đang bảo trì: cửa cuốn ở gian hàng, hàng cọc + dây (thi công: vách tôn) quanh vùng, rào chữ A ở
// điểm / thang; màu và đạo cụ theo lý do. Kích thước theo mét; cọc, biển, rào phóng to `PROP_SCALE` lần so với đời thật
// để vẫn đọc được khi nhìn cả tầng trên kiosk (cửa cuốn thì khớp đúng ô cửa).

const reasonLabels: Record<BlockReason, string> = { MAINTENANCE: "Bảo trì", CLEANING: "Vệ sinh", CONSTRUCTION: "Thi công / Cải tạo", SAFETY: "Sự cố an toàn", EVENT: "Sự kiện", OTHER: "Tạm đóng" };

type Point = [number, number];
const noRaycast = () => null;
const PROP_SCALE = 1.8;
const POST_HEIGHT = 0.75 * PROP_SCALE;
const TAPE_Z = 0.62 * PROP_SCALE;
const PANEL_HEIGHT = 1.25 * PROP_SCALE;
const P = PROP_SCALE;

/** Sọc chéo hai màu (dây cảnh báo, vách, rào): lặp theo chiều dài. */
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

function useStripes(reason: BlockReason, repeat: number) {
  const { main, accent } = reasonPaint[reason];
  const texture = useMemo(() => {
    const value = stripeTexture(main, accent);
    value.repeat.set(repeat, 1);
    return value;
  }, [main, accent, repeat]);
  useEffect(() => () => texture.dispose(), [texture]);
  return texture;
}

/** Nền vùng bị chặn: phủ màu lý do mờ và viền. */
function BlockFloor({ ring, color }: { ring: Point[]; color: string }) {
  const { fill, outline } = useMemo(() => {
    const shape = new THREE.Shape(ring.map(([x, y]) => new THREE.Vector2(x, y)));
    const edges = ring.flatMap(([x, y], index) => {
      const [nx, ny] = ring[(index + 1) % ring.length];
      return [x, y, 0, nx, ny, 0];
    });
    const lines = new THREE.BufferGeometry();
    lines.setAttribute("position", new THREE.Float32BufferAttribute(edges, 3));
    return { fill: new THREE.ShapeGeometry(shape), outline: lines };
  }, [ring]);
  useEffect(() => () => { fill.dispose(); outline.dispose(); }, [fill, outline]);
  return (
    <group position={[0, 0, 0.08]}>
      <mesh geometry={fill} raycast={noRaycast} renderOrder={2}>
        <meshBasicMaterial color={color} opacity={0.22} transparent depthWrite={false} side={THREE.DoubleSide} />
      </mesh>
      <lineSegments geometry={outline} raycast={noRaycast} renderOrder={3}>
        <lineBasicMaterial color={color} />
      </lineSegments>
    </group>
  );
}

/** Nhiều bản sao của một khối (cọc, dây): một lần vẽ cho cả hàng rào. */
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

/** Đoạn nối hai điểm: đặt ở giữa, quay theo hướng đoạn, kéo dài theo trục x. */
const span = ([ax, ay]: Point, [bx, by]: Point, z: number, scale: [number, number]) =>
  place((ax + bx) / 2, (ay + by) / 2, z, Math.atan2(by - ay, bx - ax), [Math.hypot(bx - ax, by - ay), scale[0], scale[1]]);

/** Hàng rào dọc mép vùng: cọc giao thông + dây sọc; sự kiện: cột inox + dây nhung; thi công: vách tôn sọc. */
function Fence({ ring, reason }: { ring: Point[]; reason: BlockReason }) {
  const { posts, spans } = useMemo(() => fencePosts(ring, reason === "CONSTRUCTION" ? 2.4 : 1.8), [ring, reason]);
  const { main } = reasonPaint[reason];
  const stripes = useStripes(reason, reason === "CONSTRUCTION" ? 4 : 6);
  const parts = useMemo(() => {
    if (reason === "CONSTRUCTION") {
      return [
        { matrices: spans.map(([a, b]) => span(a, b, PANEL_HEIGHT / 2, [0.08, PANEL_HEIGHT])), geometry: new THREE.BoxGeometry(1, 1, 1), material: new THREE.MeshStandardMaterial({ map: stripes, roughness: 0.7 }) },
        { matrices: posts.map(([x, y]) => place(x, y, PANEL_HEIGHT / 2 + 0.03)), geometry: new THREE.BoxGeometry(0.14, 0.14, PANEL_HEIGHT + 0.08), material: new THREE.MeshStandardMaterial({ color: "#9ca3af", roughness: 0.5, metalness: 0.4 }) },
      ];
    }
    if (reason === "EVENT") {
      return [
        { matrices: posts.map(([x, y]) => place(x, y, POST_HEIGHT / 2)), geometry: new THREE.CylinderGeometry(0.03 * P, 0.03 * P, POST_HEIGHT, 10).rotateX(Math.PI / 2), material: new THREE.MeshStandardMaterial({ color: "#d1d5db", roughness: 0.2, metalness: 0.9 }) },
        { matrices: posts.map(([x, y]) => place(x, y, 0.015)), geometry: new THREE.CylinderGeometry(0.14 * P, 0.16 * P, 0.03 * P, 16).rotateX(Math.PI / 2), material: new THREE.MeshStandardMaterial({ color: "#9ca3af", roughness: 0.3, metalness: 0.8 }) },
        { matrices: spans.map(([a, b]) => span(a, b, POST_HEIGHT - 0.1 * P, [0.04 * P, 0.04 * P])), geometry: new THREE.BoxGeometry(1, 1, 1), material: new THREE.MeshStandardMaterial({ color: main, roughness: 0.9 }) },
      ];
    }
    return [
      // Cọc giao thông: thân nón màu lý do, đế vuông tối.
      { matrices: posts.map(([x, y]) => place(x, y, POST_HEIGHT / 2)), geometry: new THREE.ConeGeometry(0.15 * P, POST_HEIGHT, 14).rotateX(Math.PI / 2), material: new THREE.MeshStandardMaterial({ color: main, roughness: 0.6 }) },
      { matrices: posts.map(([x, y]) => place(x, y, 0.02 * P)), geometry: new THREE.BoxGeometry(0.34 * P, 0.34 * P, 0.04 * P), material: new THREE.MeshStandardMaterial({ color: "#1f2937", roughness: 0.8 }) },
      { matrices: posts.map(([x, y]) => place(x, y, POST_HEIGHT * 0.55)), geometry: new THREE.CylinderGeometry(0.086 * P, 0.1 * P, 0.1 * P, 14).rotateX(Math.PI / 2), material: new THREE.MeshStandardMaterial({ color: "#ffffff", roughness: 0.4 }) },
      { matrices: spans.map(([a, b]) => span(a, b, TAPE_Z, [0.02, 0.07 * P])), geometry: new THREE.BoxGeometry(1, 1, 1), material: new THREE.MeshStandardMaterial({ map: stripes, roughness: 0.6 }) },
    ];
  }, [posts, spans, reason, main, stripes]);
  return <>{parts.map((part, index) => <Instances key={`${reason}-${index}`} {...part} />)}</>;
}

/** Biển chữ A đứng: hai tấm nghiêng màu lý do, sọc ở mép trên. */
function SignStand({ x, y, angle, reason }: { x: number; y: number; angle: number; reason: BlockReason }) {
  const { main } = reasonPaint[reason];
  const stripes = useStripes(reason, 2);
  return (
    <group position={[x, y, 0]} rotation={[0, 0, angle]} scale={P}>
      {[1, -1].map((side) => (
        <group key={side} position={[0, side * 0.16, 0.5]} rotation={[side * 0.32, 0, 0]}>
          <mesh raycast={noRaycast}>
            <boxGeometry args={[0.62, 0.03, 0.95]} />
            <meshStandardMaterial color={main} roughness={0.5} />
          </mesh>
          <mesh position={[0, side * 0.017, 0.3]} raycast={noRaycast}>
            <boxGeometry args={[0.6, 0.005, 0.16]} />
            <meshStandardMaterial map={stripes} roughness={0.5} />
          </mesh>
        </group>
      ))}
    </group>
  );
}

/** Rào chữ A chắn ngang (điểm dừng thang, nút, đoạn đường): hai chân và hai thanh sọc. */
function Barrier({ x, y, angle, reason }: { x: number; y: number; angle: number; reason: BlockReason }) {
  const stripes = useStripes(reason, 3);
  return (
    <group position={[x, y, 0]} rotation={[0, 0, angle]} scale={P}>
      {[-0.7, 0.7].map((offset) => (
        <group key={offset} position={[offset, 0, 0]}>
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
          <boxGeometry args={[1.6, 0.04, 0.16]} />
          <meshStandardMaterial map={stripes} roughness={0.5} />
        </mesh>
      ))}
    </group>
  );
}

/** Cửa cuốn kéo xuống kín ô cửa, thanh đáy màu lý do; vẽ trong nhóm đã hạ chiều cao tường như cửa kính. */
function Shutter({ door, reason }: { door: StorefrontDoor; reason: BlockReason }) {
  const { doorHeight } = storefrontHeader(door);
  const slats = Math.max(4, Math.round(doorHeight / 0.28));
  const stripes = useStripes(reason, Math.max(2, Math.round(door.width * 2)));
  return (
    <group position={[door.x - Math.sin(door.angle) * 0.06, door.y + Math.cos(door.angle) * 0.06, 0]} rotation={[0, 0, door.angle]}>
      <mesh position={[0, 0, doorHeight / 2]} raycast={noRaycast}>
        <boxGeometry args={[door.width, 0.05, doorHeight]} />
        <meshStandardMaterial color="#7b8794" roughness={0.45} metalness={0.5} />
      </mesh>
      {Array.from({ length: slats }, (_, index) => (
        <mesh key={index} position={[0, 0.03, ((index + 0.5) * doorHeight) / slats]} raycast={noRaycast}>
          <boxGeometry args={[door.width, 0.012, 0.035]} />
          <meshStandardMaterial color="#5b6573" roughness={0.5} metalness={0.5} />
        </mesh>
      ))}
      <mesh position={[0, 0.035, 0.16]} raycast={noRaycast}>
        <boxGeometry args={[door.width, 0.04, 0.32]} />
        <meshStandardMaterial map={stripes} roughness={0.5} />
      </mesh>
    </group>
  );
}

export default function BlockProps3D({ props, wallScale, labelHeight, occluded }: { props: BlockProp[]; wallScale: number; labelHeight: number; occluded: boolean }) {
  if (props.length === 0) return null;
  return (
    <group>
      {props.map((prop) => {
        const { main } = reasonPaint[prop.reason];
        const [cx, cy] = prop.center;
        // Biển đứng của gian hàng: trước cửa đầu tiên, lùi ra hành lang 0,9 m; vùng: ở giữa vùng.
        const front = prop.doors[0];
        const sign = front ? { x: front.x - Math.sin(front.angle) * 1.6, y: front.y + Math.cos(front.angle) * 1.6, angle: front.angle } : { x: cx, y: cy, angle: 0 };
        const labelAt = front ? [sign.x, sign.y] : [cx, cy];
        return (
          <group key={prop.blockId}>
            {prop.ring && <BlockFloor ring={prop.ring} color={main} />}
            {prop.kind === "fence" && prop.ring && <Fence ring={prop.ring} reason={prop.reason} />}
            {prop.kind === "shutters" && (
              <group scale={[1, 1, wallScale]}>
                {prop.doors.map((door) => <Shutter key={door.id} door={door} reason={prop.reason} />)}
              </group>
            )}
            {prop.kind === "barrier" ? <Barrier x={cx} y={cy} angle={prop.angle} reason={prop.reason} /> : <SignStand {...sign} reason={prop.reason} />}
            {/* Gian hàng đã có nhãn tên và "Tạm đóng" ở danh sách: không thêm nhãn lý do để khỏi đè nhãn tên. */}
            {prop.kind !== "shutters" && labelHeight > 0 && <Label3D text={reasonLabels[prop.reason]} occluded={occluded} position={[labelAt[0], labelAt[1], 3.4]} height={labelHeight} background={main} color="#ffffff" />}
          </group>
        );
      })}
    </group>
  );
}
