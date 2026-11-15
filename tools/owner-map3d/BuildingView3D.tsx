"use client";

import { RouteTrail } from "./Scene3D";
import { supportsWebGL } from "./webgl";
import { Line } from "@react-three/drei";
import { OwnerOrbitControls } from "./OwnerOrbitControls";
import { SceneFitRig } from "./SceneFitRig";
import { sceneFrame } from "./scene-framing.mjs";
import { routePath } from "./route-path.mjs";
import { Canvas, useFrame, useThree, type ThreeEvent } from "@react-three/fiber";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import * as THREE from "three";
import { mergeGeometries } from "three/examples/jsm/utils/BufferGeometryUtils.js";
const Icon = (_props: {name: string; size: number}) => null;
import type { Feature, Geometry, Space } from "@/lib/api/floor-maps";
import { spaceKind, spaceTitle, type SpaceKind } from "./space-kinds";
import { connectorLinks } from "./stack";
import Fixtures3D, { fixtureKind, fixturesOf, rampOf } from "./Fixtures3D";
import Label3D from "./Label3D";
import PoiLabels from "./PoiLabels";
import type { FloorModel } from "./useBuildingModels";

type BuildingView3DProps = {
  /** Mặt bằng các tầng đã có bản đồ, từ thấp lên cao. */
  models: FloorModel[];
  children?: React.ReactNode;
  dragMode?: 'pan' | 'rotate';
  viewMode?: '2d' | '3d';
  orderedRouteLegs?: { floorId: string; points: [number, number][] }[];
  /** Tầng đang chọn: hiện đậm và chọn được từng phòng; các tầng khác mờ, bấm vào để chọn tầng đó. */
  selectedFloorId: string | null;
  /** Tầng đang ẩn. */
  hidden: ReadonlySet<string>;
  /** Chỉ hiện tầng đang chọn. */
  onlySelected?: boolean;
  /** Giãn các tầng ra xa nhau để nhìn rõ từng tầng. */
  /** Hệ số giãn khoảng cách giữa các tầng (1 = đúng cao độ thật). */
  spread?: number;
  selectedSpaceId?: string | null;
  onSelectSpace?: (spaceId: string | null) => void;
  onSelectFloor?: (floorId: string) => void;
  /** Bấm vào một tầng không phải tầng đang chọn: tầng, phiên bản bản đồ của nó và phòng nằm dưới điểm bấm (nếu có). */
  onPickOnFloor?: (floorId: string, floorVersionId: string, spaceId: string | null) => void;
  /** Hiện tên điểm quan tâm trên phòng của tầng đang chọn (cùng lớp "Điểm quan tâm" của 2D). */
  showPois?: boolean;
  /** Lộ trình thử tìm đường theo từng tầng (floorId → các nét gãy, toạ độ mặt bằng của tầng đó). */
  routes?: Record<string, [number, number][][]>;
  /** Loại thang của từng lần đổi tầng trong lộ trình, theo thứ tự (elevator, stairs, escalator). */
  rides?: string[];
  /** Màu khối của phòng có gian hàng (spaceId → màu theo danh mục); phòng không có trong bảng dùng màu mặc định. */
  spaceColors?: Record<string, string>;
  /** false: bỏ nền và các nút phủ trên cảnh (kiosk có bộ nút riêng, điều khiển qua `command` và `tourSignal`). */
  chrome?: boolean;
  /** Lệnh camera từ bên ngoài: phóng to, thu nhỏ, về góc nhìn mặc định. Mỗi lệnh mới có `nonce` khác. */
  command?: { action: "in" | "out" | "fit"; nonce: number } | null;
  /** Đổi giá trị để bật / tắt camera đi theo lộ trình từ bên ngoài. */
  tourSignal?: number;
  onTouring?: (touring: boolean) => void;
  /** Mốc đánh dấu trên một tầng (ví dụ vị trí kiosk "Bạn đang ở đây"), toạ độ mặt bằng của tầng đó. */
  marker?: { floorId: string; x: number; y: number; label: string };
};

const WALL_TOP = 3;
const WALL_SCALE = 0.45;

// Màu 3D theo giao diện (three.js không đọc được biến CSS).
const palettes = {
  light: {
    floor: { room: "#93b8f8", circulation: "#f6f2e9", restroom: "#c4b5fd", core: "#f7cdd6", fixture: "#9aa3af", other: "#c4cbd6" } satisfies Record<SpaceKind, string>,
    /** Phòng chưa có gian hàng: cùng tông nhưng nhạt, để gian hàng đang hoạt động nổi lên. */
    vacant: "#dbe1ea",
    base: "#8492a8",
    wall: "#f1f4f8",
    column: "#aab3c2",
    selected: "#1f5fd0",
    poi: "#1f5fd0",
    ambient: 1.9,
    hemisphere: 1.1,
  },
};

/** Phòng (gian hàng, vệ sinh, thang) dựng thành khối thấp hơn nóc tường một chút, nên tường hiện thành viền sáng quanh khối. */
const BLOCK_HEIGHT = WALL_TOP * WALL_SCALE * 0.78;
/** Bề dày bản sàn của tầng đang chọn. */
const BASE_DEPTH = 0.7;
// Thang máy, thang cuốn, cầu thang có mô hình riêng (Fixtures3D) nên sàn của chúng để phẳng.
const blockKinds: SpaceKind[] = ["room", "restroom"];

const rideKinds: Record<string, "lift" | "stair" | "escalator"> = { elevator: "lift", lift: "lift", stairs: "stair", stair: "stair", escalator: "escalator" };
/** Chiều dài chân (m) của một vế thang tự dựng khi bản vẽ không có mô hình thang ở chỗ đổi tầng. */
const RAMP_RUN = 7;
/** Chuột dời quá mức này (px) giữa lúc nhấn và thả thì coi là kéo, không phải bấm. */
const DRAG_PX = 4;

function shapesOf(geometry: Geometry): THREE.Shape[] {
  const polygons = geometry.type === "Polygon" ? [geometry.coordinates] : geometry.type === "MultiPolygon" ? geometry.coordinates : [];
  return polygons
    .filter((rings) => (rings[0]?.length ?? 0) >= 3)
    .map((rings) => {
      const shape = new THREE.Shape(rings[0].map(([x, y]) => new THREE.Vector2(x, y)));
      for (const hole of rings.slice(1)) shape.holes.push(new THREE.Path(hole.map(([x, y]) => new THREE.Vector2(x, y))));
      return shape;
    });
}

/** Đùn mọi đa giác từ z0M đến z1M (mặc định 0 đến 3 m) rồi gộp thành một khối để vẽ một lần. */
function extrude(features: Feature<{ z0M?: number; z1M?: number }>[]): THREE.BufferGeometry | null {
  const parts: THREE.BufferGeometry[] = [];
  for (const feature of features) {
    const z0 = feature.properties.z0M ?? 0;
    const depth = Math.max((feature.properties.z1M ?? WALL_TOP) - z0, 0.05);
    for (const shape of shapesOf(feature.geometry)) {
      const part = new THREE.ExtrudeGeometry(shape, { depth, bevelEnabled: false });
      part.translate(0, 0, z0);
      parts.push(part);
    }
  }
  return merge(parts);
}

function merge(parts: THREE.BufferGeometry[]): THREE.BufferGeometry | null {
  if (parts.length === 0) return null;
  if (parts.length === 1) return parts[0];
  const merged = mergeGeometries(parts);
  parts.forEach((part) => part.dispose());
  return merged;
}

const flatOf = (spaces: Space[]) => merge(spaces.flatMap((space) => shapesOf(space.geometry)).map((shape) => new THREE.ShapeGeometry(shape)));
/** Khối đùn từ mặt bằng của các phòng, cao `depth`, đáy ở `z0`. */
const blockOf = (spaces: Space[], depth: number, z0 = 0) =>
  merge(
    spaces
      .flatMap((space) => shapesOf(space.geometry))
      .map((shape) => {
        const part = new THREE.ExtrudeGeometry(shape, { depth, bevelEnabled: false });
        if (z0 !== 0) part.translate(0, 0, z0);
        return part;
      }),
  );

type Built = { model: FloorModel; walls: THREE.BufferGeometry | null; columns: THREE.BufferGeometry | null; base: THREE.BufferGeometry | null; rooms: Map<string, THREE.BufferGeometry | null> };

const ORIGIN = new THREE.Vector2(0, 0);
// Cảnh này trục z hướng lên; đường đi nổi 0,9 m trên sàn của tầng.
const placeRoute = (point: { x: number; y: number }): [number, number, number] => [point.x, point.y, 0.9];

/** Camera đi theo lộ trình: bám sau và phía trên một điểm chạy dọc đường đi, nhìn về phía trước. Chạy hết đường, hoặc người dùng kéo chuột, thì dừng. */
function TourRig({ path, back, height, onDone }: { path: THREE.Vector3[]; back: number; height: number; onDone: () => void }) {
  const { camera, controls, invalidate } = useThree();
  const marker = useRef<THREE.Mesh>(null);
  const started = useRef<number | null>(null);
  const last = useRef(0);
  // Độ dài cộng dồn tới từng điểm, để nội suy vị trí theo quãng đường đã đi.
  const sums = useMemo(() => path.reduce<number[]>((all, point, index) => [...all, index === 0 ? 0 : all[index - 1] + point.distanceTo(path[index - 1])], []), [path]);
  const total = sums[sums.length - 1] ?? 0;
  const duration = Math.min(Math.max(total / 7, 8), 40) * 1000;

  useEffect(() => {
    const orbit = controls as unknown as { addEventListener: (type: string, fn: () => void) => void; removeEventListener: (type: string, fn: () => void) => void } | null;
    if (!orbit) return;
    orbit.addEventListener("start", onDone);
    invalidate();
    return () => orbit.removeEventListener("start", onDone);
  }, [controls, invalidate, onDone]);

  useFrame(() => {
    const orbit = controls as unknown as { target: THREE.Vector3; update: () => void } | null;
    if (!orbit || total <= 0) return;
    const now = performance.now();
    started.current ??= now;
    const dt = Math.min((now - (last.current || now)) / 1000, 0.1);
    last.current = now;
    const t = Math.min((now - started.current) / duration, 1);
    const at = (distance: number) => {
      const d = Math.min(Math.max(distance, 0), total);
      let i = 1;
      while (i < sums.length - 1 && sums[i] < d) i++;
      const span = sums[i] - sums[i - 1] || 1;
      return path[i - 1].clone().lerp(path[i], (d - sums[i - 1]) / span);
    };
    const here = at(t * total);
    // Hướng nhìn lấy theo một đoạn dài phía trước nên camera không giật ở các khúc rẽ ngắn.
    const forward = at(t * total + back).sub(at(t * total - back * 0.4)).setY(0);
    if (forward.lengthSq() < 1e-6) forward.set(0, 0, -1);
    forward.normalize();
    marker.current?.position.copy(here);
    const ease = 1 - Math.exp(-dt * 3.5);
    orbit.target.lerp(here.clone().addScaledVector(forward, back * 0.25), ease);
    camera.position.lerp(here.clone().addScaledVector(forward, -back).setY(here.y + height), ease);
    orbit.update();
    if (t < 1) invalidate();
    else onDone();
  });

  return (
    <mesh ref={marker} position={path[0]} renderOrder={9}>
      <sphereGeometry args={[Math.max(back * 0.028, 0.45), 20, 20]} />
      <meshStandardMaterial color="#1f5fd0" emissive="#1f5fd0" emissiveIntensity={0.5} depthTest={false} />
    </mesh>
  );
}

/** Lia camera tới một điểm trong 0,6 giây: tâm xoay dời tới đó, camera giữ nguyên hướng nhìn và lại gần nếu đang ở xa. Người dùng bắt đầu kéo thì dừng. */
function FocusRig({ point, near, home, homeNonce }: { point: [number, number, number] | null; near: number; home: { target: [number, number, number]; position: [number, number, number] }; homeNonce: number }) {
  const { camera, controls, invalidate } = useThree();
  const run = useRef<{ fromTarget: THREE.Vector3; toTarget: THREE.Vector3; fromOffset: THREE.Vector3; toOffset: THREE.Vector3; started: number } | null>(null);
  const [x, y, z] = point ?? [NaN, NaN, NaN];
  // Chỉ lia khi lựa chọn ĐỔI sau khi cảnh đã dựng; dựng lại cảnh ("Đặt lại góc nhìn") thì giữ góc nhìn mặc định.
  // homeNonce tăng mỗi lần bấm vào khoảng trống: kể cả khi không có phòng nào đang chọn, camera vẫn lùi về toàn cảnh.
  const key = `${x},${y},${z},${homeNonce}`;
  const last = useRef(key);

  useEffect(() => {
    const orbit = controls as unknown as { target: THREE.Vector3; addEventListener: (type: string, fn: () => void) => void; removeEventListener: (type: string, fn: () => void) => void } | null;
    if (key === last.current) return;
    last.current = key;
    if (!orbit) return;
    const offset = camera.position.clone().sub(orbit.target);
    // Không còn phòng nào được chọn (bấm ra ngoài, bỏ chọn): lùi về góc nhìn toàn cảnh mặc định.
    const toTarget = Number.isNaN(x) ? new THREE.Vector3(...home.target) : new THREE.Vector3(x, y, z);
    const toOffset = Number.isNaN(x) ? new THREE.Vector3(...home.position).sub(toTarget) : offset.clone().setLength(Math.min(offset.length(), near));
    run.current = { fromTarget: orbit.target.clone(), toTarget, fromOffset: offset, toOffset, started: performance.now() };
    const stop = () => (run.current = null);
    orbit.addEventListener("start", stop);
    invalidate();
    return () => orbit.removeEventListener("start", stop);
  // eslint-disable-next-line react-hooks/exhaustive-deps -- `home` là mảng mới mỗi lần vẽ; chỉ chạy lại khi lựa chọn đổi
  }, [key, x, y, z, near, camera, controls, invalidate]);

  useFrame(() => {
    const move = run.current;
    const orbit = controls as unknown as { target: THREE.Vector3; update: () => void } | null;
    if (!move || !orbit) return;
    const t = Math.min((performance.now() - move.started) / 600, 1);
    const eased = 1 - (1 - t) ** 3;
    orbit.target.lerpVectors(move.fromTarget, move.toTarget, eased);
    camera.position.copy(orbit.target).add(move.fromOffset.clone().lerp(move.toOffset, eased));
    orbit.update();
    if (t < 1) invalidate();
    else run.current = null;
  });
  return null;
}

/** Phóng to / thu nhỏ bằng nút (cho người không có chuột lăn): dời camera lại gần hoặc ra xa điểm đang nhìn. */
function ZoomRig({ command }: { command: { factor: number; nonce: number } | null }) {
  const { camera, controls, invalidate } = useThree();
  const done = useRef(0);
  useEffect(() => {
    if (!command || command.nonce === done.current) return;
    done.current = command.nonce;
    const orbit = controls as unknown as { target: THREE.Vector3; update: () => void } | null;
    const target = orbit?.target ?? new THREE.Vector3();
    const offset = camera.position.clone().sub(target);
    camera.position.copy(target.clone().add(offset.multiplyScalar(command.factor)));
    orbit?.update();
    invalidate();
  }, [command, camera, controls, invalidate]);
  return null;
}

function webglAvailable() {
  // Thử một lần rồi nhớ kết quả và trả lại context thử (src/lib/webgl.ts): mỗi lần thử là một WebGL context, mà trình duyệt chỉ cho
  // khoảng 16 cái cùng lúc.
  return supportsWebGL();
}

// Xem 3D cả toà nhà: các tầng đã có bản đồ xếp chồng theo cao độ.
export default function BuildingView3D({ models, selectedFloorId, hidden, onlySelected = false, spread = 1, selectedSpaceId = null, onSelectSpace, onSelectFloor, onPickOnFloor, showPois = true, routes, rides, spaceColors, chrome = true, command = null, tourSignal = 0, onTouring, marker, children, dragMode = 'rotate', viewMode = '3d', orderedRouteLegs }: BuildingView3DProps) {
  const palette = palettes.light;
  const [supported] = useState(webglAvailable);
  const [resetKey, setResetKey] = useState(0);
  const [zoom, setZoom] = useState<{ factor: number; nonce: number } | null>(null);
  const [homeNonce, setHomeNonce] = useState(0);
  // Camera đi theo lộ trình: ghi kèm lộ trình đang đi, nên tìm đường khác (hoặc xoá lộ trình) thì tự dừng.
  const [tour, setTour] = useState<typeof routes | null>(null);
  const touring = tour !== null && tour === routes;
  const stopTour = useCallback(() => setTour(null), []);
  // Tín hiệu từ bên ngoài (kiosk): bật nếu đang tắt, tắt nếu đang bật.
  const [seenSignal, setSeenSignal] = useState(tourSignal);
  if (tourSignal !== seenSignal) {
    setSeenSignal(tourSignal);
    setTour(touring ? null : (routes ?? null));
  }
  useEffect(() => onTouring?.(touring), [touring, onTouring]);
  const [seenCommand, setSeenCommand] = useState(command?.nonce ?? 0);
  if (command && command.nonce !== seenCommand) {
    setSeenCommand(command.nonce);
    if (command.action === "fit") setResetKey((value) => value + 1);
    else setZoom((current) => ({ factor: command.action === "in" ? 0.8 : 1.25, nonce: (current?.nonce ?? 0) + 1 }));
  }
  const [hovered, setHovered] = useState<{ floor: string; space: Space } | null>(null);
  const gestureMoved = useRef(false);
  const onGestureChange = useCallback((moved: boolean) => { gestureMoved.current = moved; }, []);

  const visible = useMemo(() => models.filter((model) => !hidden.has(model.floorId) && (!onlySelected || model.floorId === selectedFloorId)), [models, hidden, onlySelected, selectedFloorId]);
  const factor = Math.max(spread, 1);

  // Các nét của lộ trình giữ nguyên giữa các lần vẽ lại (rê chuột qua phòng làm component vẽ lại): nếu tạo mảng mới mỗi lần
  // thì hiệu ứng đường chạy bị bắt đầu lại liên tục.
  const trails = useMemo(() => Object.fromEntries(Object.entries(routes ?? {}).filter(([, lines]) => lines.length > 0).map(([id, lines]) => [id, lines.map((line) => line.map(([x, y]) => ({ x, y })))])), [routes]);

  // Hình học dựng một lần cho mỗi bộ dữ liệu của tầng. Mọi tầng đang hiện đều dựng đủ từng phòng (tô màu, chọn được).
  const built = useMemo<Built[]>(
    () =>
      visible.map((model) => ({
        model,
        walls: extrude(model.structure.solids.features),
        columns: extrude(model.structure.columns.features),
        base: blockOf(model.spaces.filter((space) => space.spaceType !== "column"), BASE_DEPTH, -BASE_DEPTH - 0.15),
        rooms: new Map(model.spaces.map((space) => [space.spaceId, blockKinds.includes(spaceKind(space)) || (spaceKind(space) === "core" && !fixtureKind(space)) ? blockOf([space], BLOCK_HEIGHT) : flatOf([space])] as const)),
      })),
    [visible],
  );

  useEffect(() => {
    const current = built;
    return () =>
      current.forEach((item) => {
        item.walls?.dispose();
        item.columns?.dispose();
        item.base?.dispose();
        item.rooms.forEach((geometry) => geometry?.dispose());
      });
  }, [built]);

  // Khung nhìn theo hộp bao của mọi tầng đang hiện.
  const frame = useMemo(() => {
    const boxes = visible.length > 0 ? visible : models;
    return sceneFrame(boxes, factor);
  }, [visible, models, factor]);

  if (!supported) {
    return (
      <div role="alert" className="flex size-full flex-col items-center justify-center gap-2 bg-plan-bg p-6 text-center text-fg2">
        <Icon name="cube" size={22} />
        <p className="font-medium text-fg">Trình duyệt không bật được đồ hoạ 3D (WebGL).</p>
        <p>Xem mặt bằng ở chế độ 2D, hoặc bật tăng tốc phần cứng của trình duyệt rồi tải lại trang.</p>
      </div>
    );
  }

  const { cx, cy, reach, midY, topY } = frame;
  // Ghép thang của các tầng liền kề (theo vị trí).
  const stacked = [...visible].sort((a, b) => a.elevation - b.elevation);
  const mobilePaths = useMemo(() => {
    const batches = orderedRouteLegs ? [orderedRouteLegs] : Object.entries(routes ?? {}).flatMap(([floorId, lines]) => lines.map((points) => [{ floorId, points }]));
    return batches.map((legs) => routePath(visible, legs, factor).map((point: number[]) => new THREE.Vector3(...point as [number, number, number])));
  }, [visible, orderedRouteLegs, routes, factor]);
  const mobilePath = mobilePaths.flat();
  // Đường đi trong toạ độ cảnh (y hướng lên), nối các chặng theo thứ tự tầng của lộ trình. Giữa hai chặng khác tầng, đường
  // đi theo thang gần nhất: thang bộ và thang cuốn thì lên / xuống dọc mặt dốc của mô hình, thang máy thì thẳng đứng.
  const { tourPath, climbs } = (() => {
    const legs = orderedRouteLegs ? orderedRouteLegs.flatMap((leg) => {
      const model = visible.find((item) => item.floorId === leg.floorId);
      return model && leg.points.length > 0 ? [{ model, line: leg.points }] : [];
    }) : Object.entries(routes ?? {}).flatMap(([id, lines]) => {
      const model = visible.find((item) => item.floorId === id);
      return model ? lines.filter((line) => line.length > 0).map((line) => ({ model, line })) : [];
    });
    const at = (x: number, y: number, model: FloorModel) => new THREE.Vector3(x, model.elevation * factor + 0.9, -y);
    const path: THREE.Vector3[] = [];
    const climbs: THREE.Vector3[][] = [];
    legs.forEach((leg, index) => {
      path.push(...leg.line.map(([x, y]) => at(x, y, leg.model)));
      const next = legs[index + 1];
      if (!next || next.model === leg.model) return;
      let [x, y] = leg.line[leg.line.length - 1];
      const from = stacked.indexOf(leg.model);
      const to = stacked.indexOf(next.model);
      const step = to > from ? 1 : -1;
      const climb = [at(x, y, leg.model)];
      // Loại thang của lần đổi tầng này do backend trả; thang máy đi thẳng đứng, thang bộ và thang cuốn đi xéo.
      const kind = rideKinds[rides?.[index] ?? ""] ?? null;
      // Hướng đang đi trước khi tới thang, dùng khi phải tự dựng đoạn xéo.
      const before = leg.line[leg.line.length - 2] ?? [x - 1, y];
      const length = Math.hypot(x - before[0], y - before[1]) || 1;
      const heading: [number, number] = [(x - before[0]) / length, (y - before[1]) / length];
      for (let level = from, turn = 1; level !== to; level += step, turn = -turn) {
        const here = stacked[level];
        const there = stacked[level + step];
        if (kind === "lift" || kind === null) {
          climb.push(at(x, y, there));
          continue;
        }
        // Mô hình thang cùng loại của cặp tầng này (nằm ở tầng dưới của cặp), nếu có cái ở gần điểm đang đứng.
        const lower = step > 0 ? here : there;
        const fixture = fixturesOf(lower.spaces)
          .filter((item) => item.kind === kind)
          .map((item) => ({ item, gap: Math.hypot(item.x - x, item.y - y) }))
          .sort((p, q) => p.gap - q.gap)[0];
        const ramp = fixture && fixture.gap < 12 ? rampOf(fixture.item) : null;
        if (ramp) {
          const [start, end] = step > 0 ? [ramp.bottom, ramp.top] : [ramp.top, ramp.bottom];
          climb.push(at(start[0], start[1], here), at(end[0], end[1], there));
          [x, y] = end;
        } else {
          // Bản vẽ không có mô hình thang ở đây: tự đi xéo một vế dài RAMP_RUN mét theo hướng đang đi, đổi chiều ở mỗi tầng
          // (như thang gấp khúc) để sau vài tầng vẫn quay về gần chỗ cũ.
          const end: [number, number] = [x + heading[0] * RAMP_RUN * turn, y + heading[1] * RAMP_RUN * turn];
          climb.push(at(end[0], end[1], there));
          [x, y] = end;
        }
      }
      climb.push(at(next.line[0][0], next.line[0][1], next.model));
      climbs.push(climb);
      path.push(...climb.slice(1, -1));
    });
    return { tourPath: path, climbs };
  })();
  // Các tầng nằm trong khoảng lộ trình đi qua (kể cả tầng chỉ đi ngang qua bằng thang), để giữ lại khi đi theo lộ trình.
  const routeLevels = stacked.filter((model) => routes?.[model.floorId]).map((model) => stacked.indexOf(model));
  const onTour = (model: FloorModel) => routeLevels.length > 0 && stacked.indexOf(model) >= Math.min(...routeLevels) && stacked.indexOf(model) <= Math.max(...routeLevels);
  // Thang có thang khớp ở tầng liền trên thì mô hình của nó vươn tới sàn tầng đó (spaceId của thang tầng dưới → độ cao).
  const rises = Object.fromEntries(connectorLinks(stacked).map((link) => [link.lowerId, (stacked[link.upper].elevation - stacked[link.lower].elevation) * factor]));
  // Camera đi theo lộ trình bay thấp hơn sàn của tầng liền trên (65% khoảng cách giữa hai tầng gần nhau nhất), nếu không
  // tầng trên chắn giữa camera và đường đi. Chỉ có một tầng thì giữ độ cao theo cỡ toà nhà.
  const gaps = stacked.slice(1).map((model, index) => (model.elevation - stacked[index].elevation) * factor);
  const tourHeight = Math.min(Math.max(reach * 0.15, 10), gaps.length > 0 ? Math.max(Math.min(...gaps) * 0.65, 2.5) : Infinity);
  const tourBack = Math.min(Math.max(reach * 0.17, 12), tourHeight * 2.2);
  const homePosition: [number, number, number] = [cx + reach * 0.62, topY + reach * 0.72, -cy + reach * 0.92];
  const selectedModel = models.find((model) => model.floorId === selectedFloorId) ?? null;
  // Phòng đang chọn (toạ độ cảnh: mặt bằng nằm trên mặt phẳng xz, y hướng lên) để camera lia tới.
  const focusSpace = selectedSpaceId ? selectedModel?.spaces.find((space) => space.spaceId === selectedSpaceId) : undefined;
  const focus: [number, number, number] | null = focusSpace && selectedModel ? [focusSpace.anchorX, selectedModel.elevation * factor, -focusSpace.anchorY] : null;

  return (
    <div className={`canvas-unzoom relative size-full ${chrome ? "bg-plan-bg" : ""}`}>
      <Canvas
        key={resetKey}
        // Không ánh xạ tông màu: màu trong cảnh đúng bằng màu của bảng màu, không bị ngả xám.
        flat
        frameloop="demand"
        dpr={[1, 1.5]}
        camera={{ position: homePosition, fov: 42, near: 0.1, far: reach * 30 }}
        aria-label="Toà nhà 3D"
        onPointerMissed={() => {
          if (gestureMoved.current) return;
          onSelectSpace?.(null);
          setHomeNonce((value) => value + 1);
        }}
      >
        <ambientLight intensity={palette.ambient} />
        <hemisphereLight args={["#ffffff", "#9aa3b2", palette.hemisphere]} />
        <directionalLight position={[cx + reach, topY + reach * 1.4, -cy + reach * 0.6]} intensity={1.7} />
        <directionalLight position={[cx - reach, topY + reach * 0.6, -cy - reach]} intensity={0.5} />
        <OwnerOrbitControls target={[cx, midY, -cy]} maxPolarAngle={Math.PI / 2.05} onGestureChange={onGestureChange} dragMode={viewMode === '2d' ? 'pan' : dragMode} flat={viewMode === '2d'} />
        <SceneFitRig frame={frame} flat={viewMode === '2d'} />
        <ZoomRig command={zoom} />
        {touring && tourPath.length >= 2 && <TourRig path={tourPath} back={tourBack} height={tourHeight} onDone={stopTour} />}
        <FocusRig point={focus} near={reach * 0.95} home={{ target: [cx, midY, -cy], position: homePosition }} homeNonce={homeNonce} />
        <group rotation={[-Math.PI / 2, 0, 0]}>
          {built.map(({ model, walls, columns, base, rooms }) => {
            const selected = model.floorId === selectedFloorId;
            const z = model.elevation * factor;
            // Đang đi theo lộ trình: ẩn các tầng không có đường đi, nếu không tầng phía trên che mất đường.
            if (touring && !onTour(model)) return null;
            return (
              <group key={model.floorId} position={[0, 0, z]}>
                {model.spaces.map((space) => {
                    const geometry = rooms.get(space.spaceId);
                    if (!geometry) return null;
                    const chosen = selected && space.spaceId === selectedSpaceId;
                    return (
                      <mesh
                        key={space.spaceId}
                        geometry={geometry}
                        position={[0, 0, chosen ? -0.005 : -0.02]}
                        // Phòng đang chọn nhô cao hơn hẳn các khối bên cạnh (giữ nguyên màu danh mục của nó).
                        scale={[1, 1, chosen && blockKinds.includes(spaceKind(space)) ? 1.2 : 1]}
                        onClick={(event: ThreeEvent<MouseEvent>) => {
                          event.stopPropagation();
                          // Kéo để xoay rồi thả chuột trên cùng một phòng không phải là bấm chọn.
                          if (event.delta > DRAG_PX || gestureMoved.current) return;
                          // Phòng của tầng khác tầng đang làm việc: chuyển sang tầng đó và chọn luôn phòng.
                          if (selected) onSelectSpace?.(space.spaceId);
                          else if (onPickOnFloor) onPickOnFloor(model.floorId, model.structure.floorVersionId, space.spaceId);
                          else onSelectFloor?.(model.floorId);
                        }}
                        onPointerOver={chrome ? (event: ThreeEvent<PointerEvent>) => {
                          event.stopPropagation();
                          setHovered({ floor: model.floorId, space });
                        } : undefined}
                        onPointerOut={chrome ? () => setHovered((current) => (current?.space.spaceId === space.spaceId ? null : current)) : undefined}
                      >
                        <meshStandardMaterial color={chosen ? palette.selected : spaceKind(space) === "room" ? (space.poiId ? (spaceColors?.[space.spaceId] ?? palette.floor.room) : palette.vacant) : palette.floor[spaceKind(space)]} emissive={chosen ? palette.selected : "#000000"} emissiveIntensity={chosen ? 0.12 : 0} side={THREE.DoubleSide} roughness={0.9} metalness={0} />
                      </mesh>
                    );
                  })}
                {base && (
                  <mesh geometry={base}>
                    <meshStandardMaterial color={palette.base} roughness={0.9} metalness={0} polygonOffset polygonOffsetFactor={2} polygonOffsetUnits={2} />
                  </mesh>
                )}
                {walls && (
                  <mesh geometry={walls} scale={[1, 1, WALL_SCALE]}>
                    <meshStandardMaterial color={palette.wall} />
                  </mesh>
                )}
                {columns && (
                  <mesh geometry={columns} scale={[1, 1, WALL_SCALE]}>
                    <meshStandardMaterial color={palette.column} />
                  </mesh>
                )}
                {chrome && trails[model.floorId] ? <RouteTrail lines={trails[model.floorId]} offset={ORIGIN} size={Math.max(reach * 0.007, 0.4)} place={placeRoute} loops={3} /> : null}
                {chrome && <Label3D
                  text={model.label}
                  position={[model.bounds[0], model.bounds[1], WALL_TOP + 0.4]}
                  height={reach * 0.035}
                  background={selected ? palette.selected : "#e4e6eb"}
                  color={selected ? "#ffffff" : "#3c4350"}
                />}
                <Fixtures3D spaces={model.spaces} rises={rises} />
                {/* Ẩn mốc khi camera đang đi theo lộ trình: camera ở rất gần nên nhãn của mốc che gần hết màn hình. */}
                {marker && !touring && marker.floorId === model.floorId && (
                  <group position={[marker.x, marker.y, 0]}>
                    <mesh position={[0, 0, 1.6]} rotation={[-Math.PI / 2, 0, 0]} renderOrder={9}>
                      <coneGeometry args={[Math.max(reach * 0.009, 0.7), Math.max(reach * 0.022, 1.8), 20]} />
                      <meshStandardMaterial color={palette.selected} emissive={palette.selected} emissiveIntensity={0.4} />
                    </mesh>
                    <Label3D text={marker.label} position={[0, 0, Math.max(reach * 0.03, 2.6) + 2]} height={reach * 0.03} background={palette.selected} color="#ffffff" />
                  </group>
                )}
                {selected && showPois && (
                  <PoiLabels
                    selectedId={selectedSpaceId ?? null}
                    dot={palette.poi}
                    labels={model.spaces.filter((space) => space.poiId && space.poiName).map((space) => ({ id: space.spaceId, text: space.poiName ?? "", position: [space.anchorX, space.anchorY, BLOCK_HEIGHT * (space.spaceId === selectedSpaceId ? 1.2 : 1) + 0.3] as [number, number, number], priority: space.areaM2 ?? 0, dot: spaceColors?.[space.spaceId] }))}
                  />
                )}
              </group>
            );
          })}
        </group>
        {/* Đoạn đường đi trên thang giữa hai tầng (các chặng trên từng tầng do RouteTrail vẽ). */}
        {chrome && climbs.map((climb, index) => (
          // Toạ độ mặt bằng rất lớn (hàng trăm nghìn mét) làm nét vẽ mất chính xác, nên vẽ tương đối so với điểm đầu.
          <group key={index} position={climb[0]}>
            <Line points={climb.map((point) => point.clone().sub(climb[0]))} color="#1664FF" lineWidth={5} depthTest={false} renderOrder={8} />
          </group>
        ))}
        {!chrome && mobilePaths.filter((path) => path.length > 1).map((path, index) => (
          <group key={index} position={path[0]}>
            <Line points={path.map((p) => p.clone().sub(path[0]))} color="#ffffff" lineWidth={10} depthTest={false} renderOrder={1000} />
            <Line points={path.map((p) => p.clone().sub(path[0]))} color="#1664FF" lineWidth={6} depthTest={false} renderOrder={1001} />
            {[path[0], path[path.length - 1]].map((p, i) => (
              <mesh key={i} position={p.clone().sub(path[0])} renderOrder={1002}>
                <sphereGeometry args={[Math.max(reach * 0.005, 0.35), 12, 12]} />
                <meshBasicMaterial color={i === 0 ? '#16a34a' : '#dc2626'} depthTest={false} />
              </mesh>
            ))}
          </group>
        ))}
        {children}
      </Canvas>

      {chrome && (
        <>
      <div role="group" aria-label="Phóng to, thu nhỏ" className="absolute right-3 bottom-[76px] flex flex-col overflow-hidden rounded-element border border-line2 bg-surface">
        {([[0.8, "+", "Phóng to"], [1.25, "−", "Thu nhỏ"]] as const).map(([factor, sign, label]) => (
          <button key={label} type="button" aria-label={label} title={label} onClick={() => setZoom((current) => ({ factor, nonce: (current?.nonce ?? 0) + 1 }))} className="flex size-8 items-center justify-center text-[18px] leading-none text-fg2 hover:bg-hover hover:text-fg">
            {sign}
          </button>
        ))}
      </div>
      {tourPath.length >= 2 && (
        <button
          type="button"
          aria-pressed={touring}
          onClick={() => setTour(touring ? null : (routes ?? null))}
          className={`absolute top-14 right-3 flex h-8 items-center gap-1.5 rounded-element border px-2.5 text-[13px] font-medium ${touring ? "border-brand-600 bg-brand-600 text-on-brand" : "border-line2 bg-surface text-fg2 hover:bg-hover hover:text-fg"}`}
        >
          <Icon name="route" size={15} />
          {touring ? "Dừng đi theo lộ trình" : "Đi theo lộ trình"}
        </button>
      )}
      <button
        type="button"
        onClick={() => setResetKey((value) => value + 1)}
        className="absolute right-3 bottom-9 flex h-8 items-center gap-1.5 rounded-element border border-line2 bg-surface px-2.5 text-[13px] font-medium text-fg2 hover:bg-hover hover:text-fg"
      >
        <Icon name="fit" size={15} />
        Đặt lại góc nhìn
      </button>

        </>
      )}
      {visible.length === 0 && (
        <div className="pointer-events-none absolute inset-0 flex items-center justify-center text-fg2" role="status">
          {models.length === 0 ? "Chưa có tầng nào có bản đồ để dựng 3D." : "Mọi tầng đang ẩn. Bật lại tầng ở cột trái."}
        </div>
      )}

      {chrome && (
      <div className="pointer-events-none absolute inset-x-0 bottom-0 flex h-7 items-center border-t border-line bg-surface/90 px-3 font-mono text-[11px] text-fg3">
        <span className="truncate">
          {hovered
            ? `${selectedModel?.label ?? ""} · ${spaceTitle(hovered.space)}${hovered.space.areaM2 !== null ? ` · ${hovered.space.areaM2.toFixed(0)} m²` : ""}`
            : "Kéo để xoay · chuột phải để di chuyển · lăn chuột để phóng to · bấm phòng để xem chi tiết"}
        </span>
      </div>
      )}
    </div>
  );
}
