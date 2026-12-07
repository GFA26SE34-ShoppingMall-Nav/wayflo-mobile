"use client";

import { Edges, Grid, Line, OrbitControls } from "@react-three/drei";
import { Canvas, useFrame, useThree } from "@react-three/fiber";
import { useEffect, useLayoutEffect, useMemo, useRef } from "react";
import * as THREE from "three";
import { mergeGeometries } from "three/examples/jsm/utils/BufferGeometryUtils.js";
import { area, centroid, wallLength, type Column, type Marker, type Plan, type Room, type Solid, type Wall } from "./plan";

export type SceneSelection = { type: "wall" | "room" | "marker" | "floor"; id: string } | null;
export type SceneView = "perspective" | "top";
/** Lệnh cho camera từ các nút ngoài cảnh; `nonce` đổi mỗi lần bấm để cùng một lệnh chạy lại được. */
export type CameraCommand = { action: "in" | "out" | "fit"; nonce: number } | null;

const HIGHLIGHT = "#2563eb";
type Click = { stopPropagation: () => void };

/**
 * (Canvas cũng dùng `resize={{ offsetSize: true }}`: đo cỡ theo bố cục, nếu không canvas hụt 10% so với khung chứa.)
 * Tính vị trí con trỏ trong cảnh từ toạ độ trên MÀN HÌNH (clientX / getBoundingClientRect). Mặc định R3F chia
 * `event.offsetX` cho kích thước đo được của canvas; giao diện đang thu nhỏ bằng CSS `zoom: 0.9` trên <html> nên hai số
 * đó ở hai hệ đơn vị khác nhau, lệch 10% và lớn dần về phía phải / dưới: bấm vào gian hàng này lại trúng gian hàng khác.
 */
function useScreenPointer(): NonNullable<React.ComponentProps<typeof Canvas>["onCreated"]> {
  return (state) =>
    state.setEvents({
      compute: (event, root) => {
        const box = root.gl.domElement.getBoundingClientRect();
        root.pointer.set(((event.clientX - box.left) / box.width) * 2 - 1, -((event.clientY - box.top) / box.height) * 2 + 1);
        root.raycaster.setFromCamera(root.pointer, root.camera);
      },
    });
}

/** Nhãn tên gian hàng: chữ vẽ lên một canvas rồi dán thành sprite luôn quay về phía camera và không bị tường che. */
function Label({ text, position, size, selected }: { text: string; position: [number, number, number]; size: number; selected: boolean }) {
  const label = useMemo(() => {
    const canvas = document.createElement("canvas");
    const context = canvas.getContext("2d");
    const font = "600 40px system-ui, -apple-system, 'Segoe UI', sans-serif";
    if (!context) return null;
    context.font = font;
    canvas.width = Math.ceil(context.measureText(text).width) + 48;
    canvas.height = 68;
    context.font = font; // đổi kích thước canvas làm mất font đã đặt
    context.fillStyle = selected ? "#2563eb" : "rgba(15, 23, 42, 0.88)";
    context.beginPath();
    context.roundRect(0, 0, canvas.width, canvas.height, 34);
    context.fill();
    context.fillStyle = "#f8fafc";
    context.textBaseline = "middle";
    context.fillText(text, 24, 36);
    const texture = new THREE.CanvasTexture(canvas);
    texture.colorSpace = THREE.SRGBColorSpace;
    return { texture, aspect: canvas.width / canvas.height };
  }, [text, selected]);
  useEffect(() => () => label?.texture.dispose(), [label]);
  if (!label) return null;
  return (
    <sprite position={position} scale={[size * label.aspect, size, 1]} renderOrder={1000}>
      <spriteMaterial map={label.texture} depthTest={false} transparent />
    </sprite>
  );
}

/**
 * Mọi tường cùng loại vẽ bằng MỘT InstancedMesh (một lệnh vẽ) thay vì mỗi tường một mesh: một tầng thật có 600–700 đoạn
 * tường, vẽ riêng từng đoạn làm cảnh giật. Bấm vào một tường vẫn chọn được nhờ `instanceId` của sự kiện.
 */
function WallInstances({ walls, offset, color, glazing, onPick }: { walls: Wall[]; offset: THREE.Vector2; color: string; glazing: boolean; onPick: (id: string, event: Click) => void }) {
  const mesh = useRef<THREE.InstancedMesh>(null);
  const invalidate = useThree((state) => state.invalidate);
  useLayoutEffect(() => {
    const target = mesh.current;
    if (!target) return;
    const matrix = new THREE.Matrix4();
    const rotation = new THREE.Quaternion();
    const up = new THREE.Vector3(0, 1, 0);
    walls.forEach((wall, index) => {
      rotation.setFromAxisAngle(up, -Math.atan2(wall.b.y - wall.a.y, wall.b.x - wall.a.x));
      // Dài thêm đúng độ dày để các góc tường khép kín.
      matrix.compose(new THREE.Vector3((wall.a.x + wall.b.x) / 2 - offset.x, wall.height / 2, (wall.a.y + wall.b.y) / 2 - offset.y), rotation, new THREE.Vector3(wallLength(wall) + wall.thickness, wall.height, wall.thickness));
      target.setMatrixAt(index, matrix);
    });
    target.instanceMatrix.needsUpdate = true;
    target.computeBoundingSphere();
    invalidate();
  }, [walls, offset, invalidate]);
  if (walls.length === 0) return null;
  return (
    <instancedMesh
      key={walls.length}
      ref={mesh}
      args={[undefined, undefined, walls.length]}
      onClick={(event) => {
        const wall = event.instanceId !== undefined ? walls[event.instanceId] : undefined;
        if (wall) onPick(wall.id, event);
      }}
    >
      <boxGeometry args={[1, 1, 1]} />
      {glazing ? <meshStandardMaterial color="#7dd3fc" transparent opacity={0.35} depthWrite={false} /> : <meshStandardMaterial color={color} />}
    </instancedMesh>
  );
}

/** Tường đang chọn: vẽ đè lên khối gốc, nhỉnh hơn một chút để hai mặt không trùng nhau. */
function SelectedWall({ wall, offset }: { wall: Wall; offset: THREE.Vector2 }) {
  return (
    <mesh position={[(wall.a.x + wall.b.x) / 2 - offset.x, wall.height / 2 + 0.02, (wall.a.y + wall.b.y) / 2 - offset.y]} rotation={[0, -Math.atan2(wall.b.y - wall.a.y, wall.b.x - wall.a.x), 0]}>
      <boxGeometry args={[wallLength(wall) + wall.thickness + 0.06, wall.height + 0.04, wall.thickness + 0.06]} />
      <meshStandardMaterial color={HIGHLIGHT} emissive={HIGHLIGHT} emissiveIntensity={0.3} />
    </mesh>
  );
}

/**
 * Tường dựng từ thân tường của AI (`plan.solids`): mỗi đa giác đùn lên theo cao độ của nó, gộp thành một hình cho tường
 * đặc và một hình cho vách kính (hai lệnh vẽ). Khác với hộp theo đường tim, thân tường liền ở các góc và đã khoét lỗ cửa.
 */
function SolidWalls({ solids, offset, color }: { solids: Solid[]; offset: THREE.Vector2; color: string }) {
  const { masonry, glass } = useMemo(() => {
    const build = (items: Solid[]) => {
      // Vòng của thân tường có thể suy biến (điểm trùng nhau, lỗ chỉ còn một nét) và làm phép chia tam giác của three.js
      // ném lỗi: bỏ điểm lặp, bỏ vòng không còn diện tích, và bỏ qua riêng thân tường nào vẫn lỗi.
      const ring = (points: Solid["points"]) => {
        const kept = points.filter((point, index) => index === 0 || point.x !== points[index - 1].x || point.y !== points[index - 1].y);
        if (kept.length > 1 && kept[0].x === kept[kept.length - 1].x && kept[0].y === kept[kept.length - 1].y) kept.pop();
        return kept.length >= 3 && area(kept) > 0.0005 ? kept.map((point) => new THREE.Vector2(point.x - offset.x, -(point.y - offset.y))) : null;
      };
      const parts: THREE.ExtrudeGeometry[] = [];
      for (const solid of items) {
        const outline = ring(solid.points);
        if (!outline) continue;
        try {
          const shape = new THREE.Shape(outline);
          shape.holes = solid.holes.flatMap((hole) => {
            const inner = ring(hole);
            return inner ? [new THREE.Path(inner)] : [];
          });
          const geometry = new THREE.ExtrudeGeometry(shape, { depth: Math.max(0.1, solid.z1 - solid.z0), bevelEnabled: false });
          geometry.translate(0, 0, solid.z0);
          parts.push(geometry);
        } catch {
          // thân tường này không chia tam giác được: bỏ qua, các thân tường khác vẫn dựng
        }
      }
      const merged = parts.length ? mergeGeometries(parts) : null;
      parts.forEach((part) => part.dispose());
      return merged;
    };
    return { masonry: build(solids.filter((solid) => !solid.glass)), glass: build(solids.filter((solid) => solid.glass)) };
  }, [solids, offset]);
  useEffect(
    () => () => {
      masonry?.dispose();
      glass?.dispose();
    },
    [masonry, glass],
  );
  return (
    <group rotation={[-Math.PI / 2, 0, 0]}>
      {masonry && (
        <mesh geometry={masonry}>
          <meshStandardMaterial color={color} roughness={0.9} metalness={0} />
          <Edges threshold={30} color="#64748b" />
        </mesh>
      )}
      {glass && (
        <mesh geometry={glass} renderOrder={500}>
          <meshStandardMaterial color="#7dd3fc" transparent opacity={0.32} roughness={0.15} depthWrite={false} />
        </mesh>
      )}
    </group>
  );
}

/** Ánh sáng dùng chung cho cảnh một tầng và cảnh cả toà nhà. */
function Stage({ reach }: { reach: number }) {
  return (
    <>
      <ambientLight intensity={0.8} />
      <directionalLight position={[reach * 0.5, reach, reach * 0.3]} intensity={1.1} />
    </>
  );
}

type Trail = { points: [number, number, number][]; lengths: number[]; total: number };
type DashedLine = { material: { dashOffset: number } };

/**
 * Lộ trình trong cảnh 3D, có hiệu ứng: một nét mờ cho thấy cả đường đi, và một nét cam đậm CHẠY DẦN từ điểm đi tới điểm
 * đến, có chấm sáng dẫn đầu; tới nơi thì dừng một nhịp rồi chạy lại. Chấm xanh là điểm đi, chấm đỏ là điểm đến.
 * Nét chạy dùng nét đứt của Line2: mỗi chặng là một "gạch" dài đúng bằng chặng đó, lộ dần bằng cách dịch `dashOffset`.
 * Cảnh chỉ vẽ lại khi cần (frameloop="demand") nên trong lúc có lộ trình, mỗi khung hình tự xin khung kế tiếp.
 */
export function RouteTrail({ lines, offset, size, place, loops = Infinity, revealOnly = false }: { lines: { x: number; y: number }[][]; offset: THREE.Vector2; size: number; /** Đặt một điểm của lộ trình vào cảnh; mặc định cảnh trục y hướng lên, mặt bằng nằm trên mặt phẳng xz. */ place?: (point: { x: number; y: number }) => [number, number, number]; /** Số lần chạy lại trước khi đứng yên (hiện cả đường). Mặc định chạy mãi (kiosk). Giới hạn lại ở cảnh nặng để máy không phải vẽ 60 khung hình mỗi giây suốt lúc có lộ trình. */ loops?: number; revealOnly?: boolean }) {
  const trails = useMemo<Trail[]>(
    () =>
      lines
        .filter((line) => line.length > 1)
        .map((line) => {
          const points = line.map((point): [number, number, number] => (
            place ? place(point) : [point.x - offset.x, 0.6, point.y - offset.y]
          ));
          const lengths = [0];
          for (let index = 1; index < points.length; index++) lengths.push(lengths[index - 1] + Math.hypot(points[index][0] - points[index - 1][0], points[index][1] - points[index - 1][1], points[index][2] - points[index - 1][2]));
          return { points, lengths, total: Math.max(lengths[lengths.length - 1], 0.01) };
        }),
    [lines, offset, place],
  );
  const total = trails.reduce((sum, trail) => sum + trail.total, 0);
  // Chạy hết đường trong 2,5–7 giây tuỳ độ dài, rồi nghỉ 1,4 giây trước khi chạy lại.
  const duration = THREE.MathUtils.clamp(total / 14, 2.5, 7);
  const refs = useRef<(DashedLine | null)[]>([]);
  const behindRefs = useRef<(DashedLine | null)[]>([]);
  const head = useRef<THREE.Mesh>(null);
  const started = useRef<number | null>(null);
  const invalidate = useThree((state) => state.invalidate);
  useEffect(() => {
    started.current = null;
    invalidate();
  }, [trails, invalidate]);

  useFrame((state) => {
    if (trails.length === 0) return;
    started.current ??= state.clock.elapsedTime;
    const elapsed = state.clock.elapsedTime - started.current;
    const finished = elapsed >= loops * (duration + 1.4);
    const cycle = elapsed % (duration + 1.4);
    const eased = finished ? 1 : Math.min(1, cycle / duration);
    if (head.current) {
      head.current.visible = !revealOnly || eased < 1;
      if (eased === 0) head.current.position.set(...trails[0].points[0]);
    }
    let left = total * (1 - (1 - eased) * (1 - eased)); // chậm dần khi tới nơi
    trails.forEach((trail, index) => {
      const shown = THREE.MathUtils.clamp(left, 0, trail.total);
      left -= trail.total;
      const line = refs.current[index];
      if (line) line.material.dashOffset = trail.total - shown;
      const behind = behindRefs.current[index];
      if (behind) behind.material.dashOffset = trail.total - shown;
      // Chấm dẫn đầu nằm trên chặng đang chạy.
      if (head.current && shown > 0 && (shown < trail.total || index === trails.length - 1)) {
        let segment = 1;
        while (segment < trail.lengths.length - 1 && trail.lengths[segment] < shown) segment++;
        const [from, to] = [trail.points[segment - 1], trail.points[segment]];
        const span = trail.lengths[segment] - trail.lengths[segment - 1] || 1;
        const ratio = THREE.MathUtils.clamp((shown - trail.lengths[segment - 1]) / span, 0, 1);
        head.current.position.set(from[0] + (to[0] - from[0]) * ratio, from[1] + (to[1] - from[1]) * ratio, from[2] + (to[2] - from[2]) * ratio);
      }
    });
    // Hết số lần chạy thì dừng xin khung hình mới: cảnh trở lại chỉ vẽ khi có thay đổi.
    if (!finished) state.invalidate();
  });

  if (trails.length === 0) return null;
  const [first, last] = [trails[0].points[0], trails[trails.length - 1].points[trails[trails.length - 1].points.length - 1]];
  return (
    <group>
      {trails.map((trail, index) => (
        <group key={index}>
          {!revealOnly && <Line points={trail.points} color="#fdba74" lineWidth={4} depthTest={false} transparent opacity={0.45} renderOrder={899} />}
          {revealOnly && <Line
            ref={(line) => { behindRefs.current[index] = line as unknown as DashedLine | null; }}
            points={trail.points}
            color="#1664FF"
            lineWidth={4}
            dashed
            dashSize={trail.total}
            gapSize={trail.total}
            dashOffset={trail.total}
            depthFunc={THREE.GreaterDepth}
            depthWrite={false}
            transparent
            opacity={0.48}
            renderOrder={899}
          />}
          <Line
            ref={(line) => {
              refs.current[index] = line as unknown as DashedLine | null;
            }}
            points={trail.points}
            color={revealOnly ? "#1664FF" : "#f97316"}
            lineWidth={revealOnly ? 5 : 7}
            dashed
            dashSize={trail.total}
            gapSize={trail.total}
            dashOffset={trail.total}
            depthTest={revealOnly}
            depthWrite={false}
            transparent
            renderOrder={900}
          />
        </group>
      ))}
      <mesh ref={head} position={first} renderOrder={902}>
        <sphereGeometry args={[size * 0.75, 20, 20]} />
        <meshBasicMaterial color={revealOnly ? "#ffffff" : "#fff7ed"} depthTest={revealOnly} depthWrite={false} transparent />
      </mesh>
      {!revealOnly && <><mesh position={first} renderOrder={901}>
        <sphereGeometry args={[size, 20, 20]} />
        <meshBasicMaterial color="#16a34a" depthTest={false} transparent />
      </mesh>
      <mesh position={last} renderOrder={901}>
        <sphereGeometry args={[size, 20, 20]} />
        <meshBasicMaterial color="#dc2626" depthTest={false} transparent />
      </mesh></>}
    </group>
  );
}

/** Cột: đa giác đáy đùn lên bằng chiều cao tường. */
function ColumnMesh({ column, offset, height }: { column: Column; offset: THREE.Vector2; height: number }) {
  const geometry = useMemo(() => new THREE.ExtrudeGeometry(new THREE.Shape(column.points.map((point) => new THREE.Vector2(point.x - offset.x, -(point.y - offset.y)))), { depth: height, bevelEnabled: false }), [column.points, offset, height]);
  useEffect(() => () => geometry.dispose(), [geometry]);
  return (
    <mesh geometry={geometry} rotation={[-Math.PI / 2, 0, 0]}>
      <meshStandardMaterial color="#64748b" roughness={0.9} />
    </mesh>
  );
}

function RoomMesh({ room, order, offset, labelSize, labelHeight, selected, onSelect }: { room: Room; order: number; offset: THREE.Vector2; labelSize: number; labelHeight: number; selected: boolean; onSelect: (event: Click) => void }) {
  // Sàn phòng: đa giác trong mặt phẳng XY với y đảo dấu, rồi xoay nằm xuống để trục y của mặt bằng thành trục z của cảnh.
  const floor = useMemo(() => new THREE.ShapeGeometry(new THREE.Shape(room.points.map((point) => new THREE.Vector2(point.x - offset.x, -(point.y - offset.y))))), [room.points, offset]);
  useEffect(() => () => floor.dispose(), [floor]);
  const center = centroid(room.points);
  return (
    <group>
      {/* Các tấm sàn phòng có thể chồng lên nhau (sảnh trùm lên thông tầng): không ghi độ sâu và vẽ theo thứ tự cố định,
          nếu không hai tấm cùng cao độ tranh nhau từng điểm ảnh làm cảnh nhấp nháy. */}
      <mesh geometry={floor} rotation={[-Math.PI / 2, 0, 0]} position={[0, 0.05 + order * 0.002, 0]} onClick={onSelect} renderOrder={1 + order}>
        <meshStandardMaterial depthWrite={false} roughness={0.95} color={selected ? HIGHLIGHT : room.assigned ? room.color : room.role === "blocked" ? "#475569" : room.role === "transit" ? "#e0f2fe" : "#cbd5e1"} transparent opacity={selected ? 0.9 : room.assigned ? 0.92 : room.role === "blocked" ? 0.7 : 0.4} side={THREE.DoubleSide} />
      </mesh>
      {room.assigned && labelSize > 0 && <Label text={room.name} position={[center.x - offset.x, labelHeight, center.y - offset.y]} size={labelSize} selected={selected} />}
    </group>
  );
}

function MarkerMesh({ marker, offset, wallHeight, selected, onSelect }: { marker: Marker; offset: THREE.Vector2; wallHeight: number; selected: boolean; onSelect: (event: Click) => void }) {
  const tint = (color: string) => (selected ? HIGHLIGHT : color);
  return (
    <group position={[marker.x - offset.x, 0, marker.y - offset.y]} rotation={[0, (-marker.rotation * Math.PI) / 180, 0]} onClick={onSelect}>
      {marker.type === "door" && (
        <mesh position={[0, Math.min(2.1, wallHeight) / 2, 0]}>
          <boxGeometry args={[marker.width, Math.min(2.1, wallHeight), 0.34]} />
          <meshStandardMaterial color={tint("#b45309")} />
        </mesh>
      )}
      {marker.type === "window" && (
        <mesh position={[0, Math.min(1.7, wallHeight * 0.55), 0]}>
          <boxGeometry args={[marker.width, Math.min(1.1, wallHeight * 0.4), 0.34]} />
          <meshStandardMaterial color={tint("#67e8f9")} transparent opacity={0.7} />
        </mesh>
      )}
      {marker.type === "stairs" &&
        [0, 1, 2, 3].map((step) => (
          <mesh key={step} position={[-0.68 + step * 0.45, 0.15 + step * 0.3, 0]}>
            <boxGeometry args={[0.45, 0.3 + step * 0.6, 1.2]} />
            <meshStandardMaterial color={tint("#f59e0b")} />
          </mesh>
        ))}
      {marker.type === "connector" && (
        <mesh position={[0, wallHeight / 2, 0]}>
          <cylinderGeometry args={[0.7, 0.7, wallHeight, 24]} />
          <meshStandardMaterial color={tint("#8b5cf6")} transparent opacity={0.75} />
        </mesh>
      )}
      {marker.type === "furniture" && (
        <mesh position={[0, 0.4, 0]}>
          <boxGeometry args={[1.2, 0.8, 0.8]} />
          <meshStandardMaterial color={tint("#94a3b8")} />
        </mesh>
      )}
    </group>
  );
}

/** Đặt camera theo góc nhìn và thực hiện lệnh phóng to / thu nhỏ / vừa khung từ các nút ngoài cảnh. */
function CameraRig({ span, view, command, low = false }: { span: number; view: SceneView; command: CameraCommand; /** Góc nhìn thấp hơn, để thấy khe giữa các tầng xếp chồng. */ low?: boolean }) {
  const { camera, controls, invalidate } = useThree();
  const home = useMemo(() => (view === "top" ? new THREE.Vector3(0, span * 1.25, 0.01) : new THREE.Vector3(span * (low ? 0.55 : 0.35), span * (low ? 0.4 : 0.75), span * 0.85)), [span, view, low]);
  const orbit = controls as unknown as { target: THREE.Vector3; update: () => void } | null;

  useEffect(() => {
    camera.position.copy(home);
    camera.lookAt(0, 0, 0);
    orbit?.target.set(0, 0, 0);
    orbit?.update();
    invalidate();
  }, [camera, home, orbit, invalidate]);

  const handled = useRef(0);
  useEffect(() => {
    if (!command || command.nonce === handled.current) return;
    handled.current = command.nonce;
    if (command.action === "fit") {
      camera.position.copy(home);
      orbit?.target.set(0, 0, 0);
    } else {
      const target = orbit?.target ?? new THREE.Vector3();
      const direction = camera.position.clone().sub(target);
      const length = THREE.MathUtils.clamp(direction.length() * (command.action === "in" ? 0.8 : 1.25), 3, span * 4);
      camera.position.copy(target.clone().add(direction.setLength(length)));
    }
    orbit?.update();
    invalidate();
  }, [command, camera, home, orbit, span, invalidate]);
  return null;
}

// Cảnh 3D của bước Dựng 3D, dựng từ chính mặt bằng 2D: mỗi tường là một khối hộp theo độ dày và chiều cao của nó, mỗi phòng
// là một tấm sàn màu của gian hàng (kèm nhãn tên), cửa / cửa sổ / cầu thang / điểm nối tầng / nội thất là các khối đặt đúng vị trí.
// Xoay / kéo / lăn chuột bằng OrbitControls; bấm một thành phần để chọn.
export default function Scene3D({
  plan,
  selection,
  view,
  showGrid,
  command,
  onSelect,
  route,
  solidWalls = false,
  pin,
}: {
  plan: Plan;
  selection: SceneSelection;
  view: SceneView;
  showGrid: boolean;
  command: CameraCommand;
  onSelect: (selection: SceneSelection) => void;
  /** Lộ trình thử tìm đường trên tầng này (toạ độ mặt bằng): vẽ nổi trên sàn, chấm xanh điểm đi, chấm đỏ điểm đến. */
  route?: { x: number; y: number }[][];
  /** Dựng tường từ thân tường của AI (`plan.solids`) thay cho hộp theo đường tim; chỉ bật khi tường chưa bị sửa. */
  solidWalls?: boolean;
  /** Một mốc đứng trên sàn kèm nhãn (kiosk: "Bạn đang ở đây"), theo toạ độ mặt bằng. */
  pin?: { x: number; y: number; label: string };
}) {
  const screenPointer = useScreenPointer();
  const offset = useMemo(() => new THREE.Vector2(plan.width / 2, plan.height / 2), [plan.width, plan.height]);
  const span = Math.max(plan.width, plan.height);
  const tallest = plan.walls.reduce((max, wall) => Math.max(max, wall.height), 0) || 3.2;
  const labelSize = Math.max(0.8, span / 30);
  const pick = (type: "wall" | "room" | "marker" | "floor", id: string) => (event: Click) => {
    event.stopPropagation();
    onSelect({ type, id });
  };
  const chosen = (type: string, id: string) => selection?.type === type && selection.id === id;
  // Phòng lớn nằm dưới, phòng nhỏ nằm trên (mỗi bậc cao hơn 2 mm): sảnh / hành lang là một đa giác trùm lên cả các gian
  // hàng bên trong nó, nên nếu cùng cao độ thì bấm vào gian hàng lại trúng sảnh, và hai tấm sàn tranh nhau làm nhấp nháy.
  const stack = useMemo(() => new Map([...plan.rooms].sort((a, b) => area(b.points) - area(a.points)).map((room, index) => [room.id, index])), [plan.rooms]);
  const solid = useMemo(() => plan.walls.filter((wall) => wall.kind !== "glazing"), [plan.walls]);
  const glazing = useMemo(() => plan.walls.filter((wall) => wall.kind === "glazing"), [plan.walls]);
  const selectedWall = selection?.type === "wall" ? plan.walls.find((wall) => wall.id === selection.id) : undefined;
  const pickWall = (id: string, event: Click) => pick("wall", id)(event);
  const useSolids = solidWalls && Boolean(plan.solids?.length);
  // Chỉ vẽ lại khi có thay đổi (xoay, chọn, đổi dữ liệu) thay vì 60 khung hình mỗi giây; không đổ bóng; mặt phẳng gần / xa
  // theo cỡ mặt bằng để bộ đệm độ sâu đủ chính xác (near 0.1 với toà nhà 150 m làm các mặt sát nhau nhấp nháy).
  return (
    <Canvas resize={{ offsetSize: true }} onCreated={screenPointer} frameloop="demand" dpr={[1, 1.5]} camera={{ fov: 45, near: Math.max(0.5, span / 200), far: span * 8, position: [span * 0.35, span * 0.75, span * 0.85] }} onPointerMissed={() => onSelect(null)} aria-label="Cảnh 3D của tầng">
      <color attach="background" args={["#0b1424"]} />
      <Stage reach={span} />
      <mesh rotation={[-Math.PI / 2, 0, 0]} onClick={pick("floor", "floor")}>
        <planeGeometry args={[plan.width, plan.height]} />
        <meshStandardMaterial color={plan.floorColor} emissive={selection?.type === "floor" ? HIGHLIGHT : "#000000"} emissiveIntensity={selection?.type === "floor" ? 0.2 : 0} />
      </mesh>
      {plan.rooms.map((room) => (
        <RoomMesh key={room.id} room={room} order={stack.get(room.id) ?? 0} offset={offset} labelSize={labelSize} labelHeight={tallest + labelSize * 0.8} selected={chosen("room", room.id)} onSelect={pick("room", room.id)} />
      ))}
      {useSolids ? (
        <SolidWalls solids={plan.solids!} offset={offset} color={plan.wallColor} />
      ) : (
        <>
          <WallInstances walls={solid} offset={offset} color={plan.wallColor} glazing={false} onPick={pickWall} />
          <WallInstances walls={glazing} offset={offset} color={plan.wallColor} glazing onPick={pickWall} />
        </>
      )}
      {selectedWall && <SelectedWall wall={selectedWall} offset={offset} />}
      {plan.columns.map((column) => (
        <ColumnMesh key={column.id} column={column} offset={offset} height={tallest} />
      ))}
      {/* Thân tường của AI đã khoét sẵn lỗ cửa nên không đặt khối cửa đè lên. */}
      {plan.markers.filter((marker) => !useSolids || marker.type !== "door").map((marker) => (
        <MarkerMesh key={marker.id} marker={marker} offset={offset} wallHeight={tallest} selected={chosen("marker", marker.id)} onSelect={pick("marker", marker.id)} />
      ))}
      {route && route.length > 0 && <RouteTrail lines={route} offset={offset} size={Math.max(0.6, span / 160)} />}
      {pin && (
        <group position={[pin.x - offset.x, 0, pin.y - offset.y]}>
          <mesh position={[0, tallest * 0.6, 0]} rotation={[Math.PI, 0, 0]} renderOrder={902}>
            <coneGeometry args={[Math.max(0.9, span / 110), tallest * 1.2, 24]} />
            <meshBasicMaterial color="#2563eb" depthTest={false} transparent />
          </mesh>
          <Label text={pin.label} position={[0, tallest * 1.2 + labelSize * 1.6, 0]} size={labelSize * 1.15} selected />
        </group>
      )}
      {showGrid && <Grid position={[0, -0.05, 0]} args={[span * 6, span * 6]} cellSize={1} sectionSize={5} cellColor="#1e293b" sectionColor="#334155" fadeDistance={span * 4} />}
      <OrbitControls makeDefault enableRotate={view === "perspective"} maxPolarAngle={Math.PI / 2 - 0.05} minDistance={3} maxDistance={span * 4} />
      <CameraRig span={span} view={view} command={command} />
    </Canvas>
  );
}

/** Một tầng trong cảnh cả toà nhà: mặt bằng của nó và độ dời đưa nó về khung chung của toà nhà. */
export type BuildingLevel = { id: string; label: string; plan: Plan; shift: { x: number; y: number }; route?: { x: number; y: number }[][] };

/** Mô hình một tầng (sàn, phòng, tường, cột) đặt tại gốc của nhóm; `offset` trừ vào toạ độ mặt bằng để canh giữa toà nhà. */
function LevelModel({ level, offset, labelSize, selected, onSelect }: { level: BuildingLevel; offset: THREE.Vector2; labelSize: number; selected: boolean; onSelect: (event: Click) => void }) {
  const { plan } = level;
  const tallest = plan.walls.reduce((max, wall) => Math.max(max, wall.height), 0) || 3.2;
  const stack = useMemo(() => new Map([...plan.rooms].sort((a, b) => area(b.points) - area(a.points)).map((room, index) => [room.id, index])), [plan.rooms]);
  const solid = useMemo(() => plan.walls.filter((wall) => wall.kind !== "glazing"), [plan.walls]);
  const glazing = useMemo(() => plan.walls.filter((wall) => wall.kind === "glazing"), [plan.walls]);
  const corner: [number, number, number] = [-offset.x, tallest + labelSize, plan.height - offset.y];
  return (
    <group>
      {/* Tấm sàn có bề dày, để các tầng xếp chồng trông như những bản sàn thật. */}
      <mesh position={[plan.width / 2 - offset.x, -0.3, plan.height / 2 - offset.y]} onClick={onSelect}>
        <boxGeometry args={[plan.width, 0.6, plan.height]} />
        <meshStandardMaterial color={plan.floorColor} roughness={0.95} emissive={selected ? HIGHLIGHT : "#000000"} emissiveIntensity={selected ? 0.3 : 0} />
      </mesh>
      {plan.rooms.map((room) => (
        <RoomMesh key={room.id} room={room} order={stack.get(room.id) ?? 0} offset={offset} labelSize={0} labelHeight={0} selected={false} onSelect={onSelect} />
      ))}
      {plan.solids?.length ? (
        <SolidWalls solids={plan.solids} offset={offset} color={plan.wallColor} />
      ) : (
        <>
          <WallInstances walls={solid} offset={offset} color={plan.wallColor} glazing={false} onPick={(_, event) => onSelect(event)} />
          <WallInstances walls={glazing} offset={offset} color={plan.wallColor} glazing onPick={(_, event) => onSelect(event)} />
        </>
      )}
      {plan.columns.map((column) => (
        <ColumnMesh key={column.id} column={column} offset={offset} height={tallest} />
      ))}
      <Label text={level.label} position={corner} size={labelSize} selected={selected} />
      {level.route && level.route.length > 0 && <RouteTrail lines={level.route} offset={offset} size={Math.max(0.8, labelSize * 0.55)} />}
    </group>
  );
}

// Cảnh 3D của CẢ TOÀ NHÀ ở bước 4: các tầng xếp chồng từ thấp lên cao, cách nhau một khoảng để nhìn được từng tầng, thẳng
// hàng theo khung chung của toà nhà. Bấm một tầng để chọn; các chặng của lộ trình đang thử vẽ trên đúng tầng của chúng.
export function BuildingScene3D({ levels, selectedId, view, showGrid, command, onSelect }: { levels: BuildingLevel[]; selectedId: string | null; view: SceneView; showGrid: boolean; command: CameraCommand; onSelect: (id: string | null) => void }) {
  const screenPointer = useScreenPointer();
  const frame = useMemo(() => {
    const [minX, maxX] = [Math.min(...levels.map((level) => level.shift.x)), Math.max(...levels.map((level) => level.shift.x + level.plan.width))];
    const [minY, maxY] = [Math.min(...levels.map((level) => level.shift.y)), Math.max(...levels.map((level) => level.shift.y + level.plan.height))];
    return { centerX: (minX + maxX) / 2, centerY: (minY + maxY) / 2, span: Math.max(maxX - minX, maxY - minY, 10) };
  }, [levels]);
  const offsets = useMemo(() => levels.map((level) => new THREE.Vector2(frame.centerX - level.shift.x, frame.centerY - level.shift.y)), [levels, frame]);
  const gap = Math.max(12, frame.span * 0.32);
  const reach = frame.span * 1.1 + gap * (levels.length - 1);
  const lift = -((levels.length - 1) * gap) / 2;
  return (
    <Canvas resize={{ offsetSize: true }} onCreated={screenPointer} frameloop="demand" dpr={[1, 1.5]} camera={{ fov: 45, near: Math.max(0.5, reach / 200), far: reach * 8, position: [reach * 0.55, reach * 0.4, reach * 0.85] }} onPointerMissed={() => onSelect(null)} aria-label="Cảnh 3D của cả toà nhà">
      <color attach="background" args={["#0b1424"]} />
      <Stage reach={reach} />
      {levels.map((level, index) => (
        <group key={level.id} position={[0, lift + index * gap, 0]}>
          <LevelModel
            level={level}
            offset={offsets[index]}
            labelSize={Math.max(1.2, frame.span / 22)}
            selected={selectedId === level.id}
            onSelect={(event) => {
              event.stopPropagation();
              onSelect(level.id);
            }}
          />
        </group>
      ))}
      {showGrid && <Grid position={[0, lift - 0.05, 0]} args={[reach * 6, reach * 6]} cellSize={1} sectionSize={5} cellColor="#1e293b" sectionColor="#334155" fadeDistance={reach * 4} />}
      <OrbitControls makeDefault enableRotate={view === "perspective"} maxPolarAngle={Math.PI / 2 - 0.05} minDistance={3} maxDistance={reach * 4} />
      <CameraRig span={reach} view={view} command={command} low />
    </Canvas>
  );
}
