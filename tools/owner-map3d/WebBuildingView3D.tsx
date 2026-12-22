"use client";

import { routePath } from "./route-path.mjs";
import { roundFloorRoute } from "./rounded-route.mjs";
import { RouteTrail } from "./Scene3D";
import { supportsWebGL } from "./webgl";
import { Edges, Grid, Line, OrbitControls } from "@react-three/drei";
import { Canvas, useFrame, useThree } from "@react-three/fiber";
import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import * as THREE from "three";
import { mergeGeometries } from "three/examples/jsm/utils/BufferGeometryUtils.js";
const Icon = (_props: any) => null;
import { OwnerOrbitControls } from "./OwnerOrbitControls";
import { SceneFitRig } from "./SceneFitRig";
import { CameraDepthRig } from "./CameraDepthRig";
import { NativeFxaa } from "./NativeFxaa";
import { NativeQuality } from "./NativeQuality";
import { routeFrame, sceneFrame } from "./scene-framing.mjs";
import { floorPresentation } from "./floor-presentation.mjs";
import type { Feature, Geometry, Space } from "@/lib/api/floor-maps";
import { spaceKind, spaceTitle, type SpaceKind } from "./space-kinds";
import { floorColors } from "./category-colors";
import { connectorLinks } from "./stack";
import { escalatorConnections, escalatorOriginsBelow } from "./escalator-layout";
import Fixtures3D, { fixtureKind, fixturesOf, stairPath } from "./WebFixtures3D";
import { escalatorRide } from "./escalator-ride.mjs";
import Elevators3D from "./Elevators3D";
import StorefrontDoors3D from "./StorefrontDoors3D";
import BuildingDoors3D from "./BuildingDoors3D";
import BlockProps3D from "./BlockProps3D";
import { blockProps, floorBlocks, routeOnlyZones, type Block, type RouteBlockedArea } from "./block-props";
import { useFixtureModel } from "./fixture-models";
import { escalatorCutoutEdges, interiorDisplayGeometry } from "./interior-display";
import { buildingDoors, storefrontDoors, type BuildingDoor, type StorefrontDoor } from "./storefront-doors";
import EventKiosks3D from "./EventKiosks3D";
import Atm3D from "./Atm3D";
import { atmSpots, type AtmSpot } from "./atm-model";
import MapKiosks3D from './MapKiosks3D';
import { isMapKiosk, kioskIcon } from './map-kiosks';
import { eventPlacements, type EventPlacement, type MapEvent } from "./event-placements";
import FloorRooms from "./FloorRooms";
import { wallAoOf, type AoInfo } from "./wall-ao";
import { CeilingLights, OutdoorTrees } from "./Decor3D";
import { floorTexture } from "./floor-textures";
import ShellMeshes from "./ShellMeshes";
import { footprintOf, insideSpace, openingsOf, skylightFrameOf, skylightGlassOf } from "./building-shell";
import type { MultiPolygon } from "polygon-clipping";
import RealismRig, { registerIn, type RealismRegistry } from "./RealismRig";
import Label3D from "./Label3D";
import PoiLabels, { usePoiLogos, type PoiLabel } from "./PoiLabels";
import { isRestroom, restroomIcon, restroomLabel } from './restroom-label.mjs';
import SceneEffects, { type SceneQuality } from "./SceneEffects";
import type { FloorModel } from "./useBuildingModels";

type BuildingView3DProps = {
  children?: React.ReactNode;
  blocks?: Block[];
  routeBlockedAreas?: RouteBlockedArea[];
  viewMode?: "2d" | "3d";
  dragMode?: "rotate" | "pan";
  dimmedFloors?: ReadonlySet<string>;
  orderedRouteLegs?: { floorId: string; points: [number, number][] }[];
  routeTransitions?: { type: string; afterLeg: number; fromFloorId: string; toFloorId: string }[];
  followingMilestone?: boolean;
  routeEndpoints?: { poiId?: string; spaceId?: string }[];
  labelFocus?: [number, number];
  /** Mặt bằng các tầng đã có bản đồ, từ thấp lên cao. */
  models: FloorModel[];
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

  events?: MapEvent[];
  onSelectEvents?: (ids: string[]) => void;
  /** false: bỏ nền và các nút phủ trên cảnh (kiosk có bộ nút riêng, điều khiển qua `command` và `tourSignal`). */
  chrome?: boolean;
  /** iOS WebView: keep full screen resolution and detailed rendering during gestures. */
  fullGraphics?: boolean;
  /** Lệnh camera từ bên ngoài: phóng to, thu nhỏ, về góc nhìn mặc định. Mỗi lệnh mới có `nonce` khác. */
  command?: { action: "in" | "out" | "fit"; nonce: number } | null;
  /** Đổi giá trị để bật / tắt camera đi theo lộ trình từ bên ngoài. */
  tourSignal?: number;
  onTouring?: (touring: boolean) => void;
  /** Mốc đánh dấu trên một tầng (ví dụ vị trí kiosk "Bạn đang ở đây"), toạ độ mặt bằng của tầng đó. */
  marker?: { floorId: string; x: number; y: number; label: string };
  /** Dịch chuyển phối cảnh sang trái màn hình theo tỉ lệ độ rộng toà nhà (dùng cho kiosk có thanh sidebar bên phải) */
  screenShiftLeft?: number;
};

const WALL_TOP = 3;
const WALL_SCALE = 0.45;
/** Độ cao thật của khối tường trong bản vẽ (z1M của dịch vụ AI) và bề dày mái khi nhìn từ ngoài. */
const SOLID_TOP = 3.2;
const ROOF_DEPTH = 0.4;
const WALL_ROLE = { role: "wall" } as const;
const BLOCK_ROLE = { role: "block", base: 1 } as const;

// Màu 3D theo giao diện (three.js không đọc được biến CSS).
const palettes = {
  light: {
    // màu sàn lấy từ bảng dùng chung với mặt bằng 2D (lib/map/category-colors.ts)
    floor: { room: floorColors.room, circulation: floorColors.circulation, restroom: floorColors.restroom, core: floorColors.core, fixture: floorColors.fixture, other: floorColors.other } satisfies Record<SpaceKind, string>,
    /** Phòng chưa có gian hàng: cùng tông nhưng nhạt, để gian hàng đang hoạt động nổi lên. */
    vacant: floorColors.vacant,
    /** Bản sàn: ốp sáng như mép sàn thật (trước đây xám xanh). */
    base: "#d3d9e1",
    wall: "#f1f4f8",
    /** Viền cạnh tường: đậm hơn tường một chút, đủ để khối sắc nét mà không thành nét vẽ. */
    edge: "#b4bfcd",
    /** Cột bê tông, khác màu tường để đọc ra là kết cấu. */
    column: "#d9dde3",
    glass: "#bfe3f6",
    /** Mái toà nhà khi nhìn từ ngoài. */
    roof: "#e4e9f0",
    /** Kính mặt đứng của vỏ toà nhà (xanh nhạt phản chiếu). */
    facade: "#9cc7e8",
    /** Lưới nền dưới chân toà (theo --wf-border-subtle / --wf-border-default). */
    gridCell: "#e7eff9",
    gridSection: "#c9d8ec",
    rail: "#5b6474",
    selected: "#1f5fd0",
    poi: "#1f5fd0",
    ambient: 1.9,
    hemisphere: 1.1,
  },
};

/** Phòng (gian hàng, vệ sinh, thang) dựng thành khối thấp hơn nóc tường một chút, nên tường hiện thành viền sáng quanh khối. */
const BLOCK_HEIGHT = WALL_TOP * WALL_SCALE * 0.78;
/** Lựa chọn "Hiệu ứng ánh sáng" của người xem, nhớ trong trình duyệt. */
const QUALITY_KEY = "wayflo-3d-quality";
function storedQuality(): SceneQuality {
  try {
    return window.localStorage.getItem(QUALITY_KEY) === "low" ? "low" : "high";
  } catch {
    return "high";
  }
}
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

/** Vùng đang bị chặn: mảng đỏ trong mờ sát sàn và viền đỏ, không bắt chuột. */
function BlockedZones({ zones }: { zones: [number, number][][][] }) {
  const { fill, outline } = useMemo(() => {
    const shapes = zones.flatMap((rings) => shapesOf({ type: "Polygon", coordinates: rings } as Geometry));
    const edges: number[] = [];
    for (const rings of zones) {
      for (const ring of rings) {
        ring.forEach(([x, y], index) => {
          const [nx, ny] = ring[(index + 1) % ring.length];
          edges.push(x, y, 0, nx, ny, 0);
        });
      }
    }
    const lines = new THREE.BufferGeometry();
    lines.setAttribute("position", new THREE.Float32BufferAttribute(edges, 3));
    return { fill: new THREE.ShapeGeometry(shapes), outline: lines };
  }, [zones]);
  useEffect(() => () => { fill.dispose(); outline.dispose(); }, [fill, outline]);
  return (
    <group position={[0, 0, 0.08]} raycast={() => null}>
      <mesh geometry={fill} raycast={() => null} renderOrder={2}>
        <meshBasicMaterial color="#dc2626" opacity={0.35} transparent depthWrite={false} side={THREE.DoubleSide} />
      </mesh>
      <lineSegments geometry={outline} raycast={() => null} renderOrder={3}>
        <lineBasicMaterial color="#dc2626" />
      </lineSegments>
    </group>
  );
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

/** Làm dịu màu: trộn 30% về trắng xám ấm (kết quả nhớ lại, gọi nhiều lần mỗi lần vẽ). */
const SOFT_TARGET = new THREE.Color("#f4f5f7");
const softened = new Map<string, string>();
function soften(color: string): string {
  let out = softened.get(color);
  if (!out) {
    out = `#${new THREE.Color(color).lerp(SOFT_TARGET, 0.3).getHexString()}`;
    softened.set(color, out);
  }
  return out;
}

/** Giếng trời / khoảng thông tầng: không có sàn, không có bản sàn bên dưới, mép có lan can kính. */
const OPEN_TYPES = new Set(["void", "atrium"]);
const isOpen = (space: Space) => OPEN_TYPES.has(space.spaceType ?? "");
/** Lối đi, sảnh: sàn bóng nhẹ (đá mài); gian hàng, phòng: sàn nhám. */
const isGlossy = (space: Space) => spaceKind(space) === "circulation";

const RAIL_HEIGHT = 1.1;
/** Lan can quanh mép các giếng trời của một tầng: tấm kính dày 3 cm và tay vịn tối màu, gộp thành hai hình. */
function railingsOf(spaces: Space[], lowerSpaces: Space[]): { glass: THREE.BufferGeometry | null; rail: THREE.BufferGeometry | null } {
  const panels: THREE.BufferGeometry[] = [];
  const rails: THREE.BufferGeometry[] = [];
  const place = (geometry: THREE.BufferGeometry, a: THREE.Vector2, b: THREE.Vector2, z: number) =>
    geometry.applyMatrix4(new THREE.Matrix4().compose(new THREE.Vector3((a.x + b.x) / 2, (a.y + b.y) / 2, z), new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 0, 1), Math.atan2(b.y - a.y, b.x - a.x)), new THREE.Vector3(1, 1, 1)));
  const addEdge = (a: THREE.Vector2, b: THREE.Vector2) => {
    const length = a.distanceTo(b);
    if (length < 0.05) return;
    panels.push(place(new THREE.BoxGeometry(length, 0.03, RAIL_HEIGHT - 0.08), a, b, (RAIL_HEIGHT - 0.08) / 2));
    rails.push(place(new THREE.BoxGeometry(length + 0.04, 0.07, 0.06), a, b, RAIL_HEIGHT));
  };
  for (const space of spaces.filter(isOpen)) {
    for (const shape of shapesOf(space.geometry)) {
      const points = shape.getPoints();
      for (let i = 0; i < points.length; i++) {
        addEdge(points[i], points[(i + 1) % points.length]);
      }
    }
  }
  try {
    for (const [a, b] of escalatorCutoutEdges(spaces, lowerSpaces)) {
      addEdge(new THREE.Vector2(...a), new THREE.Vector2(...b));
    }
  } catch (error) {
    console.warn("WayFlo 3D could not resolve escalator cutout edges", error);
  }
  return { glass: merge(panels), rail: merge(rails) };
}

/** Mái che ở các cửa ra ngoài (cửa chỉ một phía thuộc toà nhà): tấm mái nhô ra phía ngoài, ngay dưới mép tường. */
function canopiesOf(model: FloorModel): THREE.BufferGeometry | null {
  const byId = new Map(model.spaces.map((space) => [space.spaceId, space]));
  const parts: THREE.BufferGeometry[] = [];
  for (const door of model.structure.openings.features) {
    if (door.geometry.type !== "LineString") continue;
    const sides = [door.properties.spaceAId, door.properties.spaceBId].map((id) => (id ? byId.get(id) : undefined));
    const inside = sides.filter((space): space is Space => Boolean(space));
    if (inside.length !== 1) continue;
    const line = door.geometry.coordinates;
    const a = new THREE.Vector2(line[0][0], line[0][1]);
    const b = new THREE.Vector2(line[line.length - 1][0], line[line.length - 1][1]);
    const mid = a.clone().add(b).multiplyScalar(0.5);
    const along = b.clone().sub(a).normalize();
    let out = new THREE.Vector2(-along.y, along.x);
    const probe = mid.clone().add(out.clone().multiplyScalar(0.6));
    if (insideSpace(inside[0], probe.x, probe.y)) out = out.negate();
    const width = THREE.MathUtils.clamp((door.properties.widthM ?? a.distanceTo(b)) + 1.6, 2.6, 7);
    const depth = 1.8;
    const center = mid.clone().add(out.clone().multiplyScalar(depth / 2));
    parts.push(
      new THREE.BoxGeometry(width, depth, 0.16).applyMatrix4(
        new THREE.Matrix4().compose(new THREE.Vector3(center.x, center.y, SOLID_TOP - 0.35), new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 0, 1), Math.atan2(along.y, along.x)), new THREE.Vector3(1, 1, 1)),
      ),
    );
  }
  return merge(parts);
}

const SKY_TOP = "#b9d6f1";
const SKY_HORIZON = "#e4eef8";
const SKY_GROUND = "#eef2f6";

/** Quảng trường lát gạch quanh toà, mặt đường bên ngoài và hàng cây (chế độ nhìn từ ngoài). */
function SiteGround({ site, shadows }: { site: { plaza: { x: number; y: number; w: number; h: number }; trees: [number, number][]; z: number }; shadows: boolean }) {
  const { plaza, trees, z } = site;
  const paving = useMemo(() => {
    const base = floorTexture("tile");
    if (!base) return null;
    const texture = base.clone();
    texture.repeat.set(plaza.w / 4, plaza.h / 4); // viên lát 2 m
    texture.needsUpdate = true;
    return texture;
  }, [plaza.w, plaza.h]);
  useEffect(() => () => paving?.dispose(), [paving]);
  return (
    <group>
      {/* mặt đường */}
      <mesh position={[plaza.x, plaza.y, z - 0.06]} receiveShadow raycast={() => null}>
        <planeGeometry args={[plaza.w + 80, plaza.h + 80]} />
        <meshStandardMaterial color="#9aa3ae" roughness={0.95} />
      </mesh>
      {/* dải cỏ giữa quảng trường và đường */}
      <mesh position={[plaza.x, plaza.y, z - 0.045]} receiveShadow raycast={() => null}>
        <planeGeometry args={[plaza.w + 10, plaza.h + 10]} />
        <meshStandardMaterial color="#9cc28b" roughness={1} />
      </mesh>
      {/* vạch kẻ đường đứt khúc chạy vòng quanh khu đất */}
      <RoadMarks x={plaza.x} y={plaza.y} w={plaza.w + 34} h={plaza.h + 34} z={z - 0.05} />
      {/* bó vỉa và quảng trường lát gạch */}
      <mesh position={[plaza.x, plaza.y, z - 0.03]} receiveShadow raycast={() => null}>
        <planeGeometry args={[plaza.w + 1.2, plaza.h + 1.2]} />
        <meshStandardMaterial color="#d5dae1" roughness={0.8} />
      </mesh>
      <mesh position={[plaza.x, plaza.y, z]} receiveShadow={shadows} raycast={() => null}>
        <planeGeometry args={[plaza.w, plaza.h]} />
        <meshStandardMaterial map={paving} color="#eceae6" roughness={0.75} />
      </mesh>
      <group position={[0, 0, z]}>
        <OutdoorTrees points={trees} shadows={shadows} />
      </group>
    </group>
  );
}

/** Mái kính có khung thép trên các lỗ giếng trời của tầng trên cùng (nhìn từ ngoài); dựng khi gắn vào cảnh. */
function Skylight({ footprint, colors, shadows }: { footprint: MultiPolygon; colors: { glass: string; frame: string }; shadows: boolean }) {
  const { glass, frame } = useMemo(() => {
    const openings = openingsOf(footprint);
    return { glass: skylightGlassOf(openings, SOLID_TOP + ROOF_DEPTH), frame: skylightFrameOf(openings, SOLID_TOP + ROOF_DEPTH + 0.01) };
  }, [footprint]);
  useEffect(
    () => () => {
      glass?.dispose();
      frame?.dispose();
    },
    [glass, frame],
  );
  return (
    <>
      {glass && (
        <mesh geometry={glass} raycast={() => null} renderOrder={2}>
          <meshStandardMaterial color={colors.glass} roughness={0.05} metalness={0.25} transparent opacity={0.4} depthWrite={false} side={THREE.DoubleSide} />
        </mesh>
      )}
      {frame && (
        <mesh geometry={frame} raycast={() => null} castShadow={shadows}>
          <meshStandardMaterial color={colors.frame} roughness={0.4} metalness={0.6} />
        </mesh>
      )}
    </>
  );
}

/** Vạch sơn trắng đứt khúc (dài 2 m, cách 2 m) theo hình chữ nhật, một lệnh vẽ. */
function RoadMarks({ x, y, w, h, z }: { x: number; y: number; w: number; h: number; z: number }) {
  const geometry = useMemo(() => {
    const parts: THREE.BufferGeometry[] = [];
    const dash = (cx: number, cy: number, along: boolean) => parts.push(new THREE.PlaneGeometry(along ? 2 : 0.18, along ? 0.18 : 2).translate(cx, cy, 0));
    for (let t = -w / 2; t <= w / 2; t += 4) {
      dash(x + t, y - h / 2, true);
      dash(x + t, y + h / 2, true);
    }
    for (let t = -h / 2 + 4; t < h / 2; t += 4) {
      dash(x - w / 2, y + t, false);
      dash(x + w / 2, y + t, false);
    }
    const merged = mergeGeometries(parts);
    parts.forEach((part) => part.dispose());
    return merged;
  }, [x, y, w, h]);
  useEffect(() => () => geometry?.dispose(), [geometry]);
  if (!geometry) return null;
  return (
    <mesh geometry={geometry} position={[0, 0, z]} raycast={() => null}>
      <meshBasicMaterial color="#f4f4f2" />
    </mesh>
  );
}

type Built = {
  model: FloorModel;
  /** Nhìn từ ngoài: mái kính trên giếng trời, mái che ở cửa ra ngoài (mái và vỏ kính liền: ShellMeshes). */
  canopies: THREE.BufferGeometry | null;
  /** Tường gạch (đặc) và mặt tiền kính, tách theo vật liệu của khối tường. */
  walls: THREE.BufferGeometry | null;
  glass: THREE.BufferGeometry | null;
  base: THREE.BufferGeometry | null;
  rooms: Map<string, THREE.BufferGeometry | null>;
  roofSpaces: Space[];
  roofs: Map<string, THREE.BufferGeometry | null>;
  doorways: StorefrontDoor[];
  entrances: BuildingDoor[];
  kiosks: EventPlacement[];
  atms: AtmSpot[];
  /** Phòng chia theo loại sàn (bóng / nhám), chia sẵn một lần để FloorRooms không gộp lại hình mỗi lần vẽ lại. */
  glossy: Space[];
  matte: Space[];
  railings: { glass: THREE.BufferGeometry | null; rail: THREE.BufferGeometry | null };
  /** Bóng chân tường tính sẵn (aoMap của sàn). */
  ao: AoInfo | null;
};

const ORIGIN = new THREE.Vector2(0, 0);
/** Khối chỉ để nhìn (tường, kính, cột): bấm xuyên qua vẫn chọn được phòng bên dưới. */
const noRaycast = () => null;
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
/** Mở cảnh: camera bay từ xa và cao xuống góc nhìn mặc định (~1,2 giây). Người xem kéo chuột thì dừng ngay; hệ điều hành
 *  bật giảm chuyển động thì bỏ qua. Chạy mỗi lần cảnh được dựng (mở trang, "Đặt lại góc nhìn"). */
function IntroRig({ home }: { home: { target: [number, number, number]; position: [number, number, number] } }) {
  const { camera, controls, invalidate } = useThree();
  const run = useRef<{ from: THREE.Vector3; to: THREE.Vector3; started: number } | null>(null);
  const done = useRef(false);

  useEffect(() => {
    const orbit = controls as unknown as { addEventListener: (type: string, fn: () => void) => void; removeEventListener: (type: string, fn: () => void) => void } | null;
    if (!orbit || done.current) return;
    done.current = true;
    if (window.matchMedia?.("(prefers-reduced-motion: reduce)").matches) return;
    const target = new THREE.Vector3(...home.target);
    const to = new THREE.Vector3(...home.position);
    // Điểm xuất phát: lùi xa gấp 1,9 lần theo cùng hướng nhìn, cao hơn và lệch góc một chút.
    const from = to.clone().sub(target).multiplyScalar(1.9).applyAxisAngle(new THREE.Vector3(0, 1, 0), -0.35).add(target);
    from.y += to.distanceTo(target) * 0.35;
    camera.position.copy(from);
    run.current = { from, to, started: performance.now() };
    const stop = () => (run.current = null);
    orbit.addEventListener("start", stop);
    invalidate();
    return () => orbit.removeEventListener("start", stop);
  // eslint-disable-next-line react-hooks/exhaustive-deps -- `home` là mảng mới mỗi lần vẽ; chỉ chạy một lần khi cảnh dựng xong
  }, [controls, camera, invalidate]);

  useFrame(() => {
    const move = run.current;
    const orbit = controls as unknown as { update: () => void } | null;
    if (!move || !orbit) return;
    const t = Math.min((performance.now() - move.started) / 1200, 1);
    const eased = 1 - (1 - t) ** 3;
    camera.position.lerpVectors(move.from, move.to, eased);
    orbit.update();
    if (t < 1) invalidate();
    else run.current = null;
  });
  return null;
}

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
const placeOverviewRoutePoint = (point: { x: number; y: number; z?: number }): [number, number, number] =>
  [point.x, point.y, point.z ?? 0];

function OverviewRouteTrail({ pathKey }: { pathKey: string }) {
  const { origin, lines } = useMemo(() => {
    const points: [number, number, number][] = JSON.parse(pathKey);
    const origin = points[0];
    return {
      origin,
      lines: [points.map(([x, y, z]) => ({ x: x - origin[0], y: y - origin[1], z: z - origin[2] }))],
    };
  }, [pathKey]);
  return <group position={origin}>
    <RouteTrail lines={lines} offset={ORIGIN} place={placeOverviewRoutePoint}
      size={0.65} loops={3} revealOnly />
  </group>;
}

export default function BuildingView3D({ models, selectedFloorId, hidden, onlySelected = false, spread = 1, selectedSpaceId = null, onSelectSpace, onSelectFloor, onPickOnFloor, showPois = true, routes, rides, spaceColors, events, onSelectEvents, chrome = true, fullGraphics = false, command = null, tourSignal = 0, onTouring, marker, screenShiftLeft = 0, children, viewMode = "3d", dragMode = "rotate", orderedRouteLegs, routeTransitions, dimmedFloors, followingMilestone = false, routeEndpoints, labelFocus, blocks, routeBlockedAreas }: BuildingView3DProps) {
  const gestureMoved = useRef(false);
  const onGestureChange = useCallback((moved: boolean) => { gestureMoved.current = moved; }, []);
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
  // Các mesh đổi độ cao theo khoảng cách camera (RealismRig).
  const [realism] = useState<RealismRegistry>(() => new Map());
  // Hiệu ứng ánh sáng: người xem bật / tắt; máy yếu (khung hình tụt khi xoay) thì tự chuyển sang chế độ nhẹ cho phiên này.
  const [quality, setQuality] = useState<SceneQuality>(() => chrome ? storedQuality() : "low");
  const [degraded, setDegraded] = useState(false);
  const effective: SceneQuality = fullGraphics ? "high" : degraded ? "low" : quality;
  const useNativeQualityBudget = !chrome && !fullGraphics;
  const toggleQuality = () => {
    const next: SceneQuality = effective === "high" ? "low" : "high";
    setDegraded(false);
    setQuality(next);
    try {
      window.localStorage.setItem(QUALITY_KEY, next);
    } catch {
      // trình duyệt chặn lưu trữ: vẫn đổi cho lần xem này
    }
  };
  // Nền của khung quản trị (--wf-bg-subtle) cho sương theo khoảng cách; kiosk để nền trong suốt nên không dùng sương.
  const [background] = useState(() => (typeof document === "undefined" ? "" : getComputedStyle(document.documentElement).getPropertyValue("--wf-bg-subtle").trim()));

  const hasRoute = Object.values(routes ?? {}).some((lines) => lines.length > 0);
  // While browsing, retain quiet silhouettes of other floors for context.
  // Navigation keeps its existing isolated-floor view.
  const contextFloors = !chrome && !hasRoute && !followingMilestone;
  const visible = useMemo(() => models.filter((model) => !hidden.has(model.floorId) && (!onlySelected || contextFloors || touring || model.floorId === selectedFloorId)), [models, hidden, onlySelected, contextFloors, touring, selectedFloorId]);
  const cameraModels = selectedFloorId && contextFloors
    ? visible.filter(model => model.floorId === selectedFloorId) : visible;
  const poiLogos = usePoiLogos();
  const logosBySpace = useMemo(() => Object.fromEntries(models.flatMap(model =>
    model.spaces.flatMap(space => {
      const logo = space.poiId ? poiLogos[space.poiId] : null;
      return logo ? [[space.spaceId, logo]] : [];
    })
  )), [models, poiLogos]);
  // Native controls hide web chrome; transport models still match the web.
  const liftModel = useFixtureModel("elevator", visible.some((model) => model.spaces.some((space) => fixtureKind(space) === "lift")));
  // Nhìn từ ngoài: tường mọi tầng cao đủ, mái phủ tầng trên cùng, mái kính giếng trời, mái che cửa ra ngoài; các tầng xếp
  // sát theo cao độ thật (bỏ giãn tầng) để ra hình một toà nhà liền khối.
  const [exterior, setExterior] = useState(false);
  const factor = exterior ? 1 : Math.max(spread, 1);
  const connectionLevels = useMemo(() => [...models].sort((a, b) => a.elevation - b.elevation), [models]);

  // Các nét của lộ trình giữ nguyên giữa các lần vẽ lại (rê chuột qua phòng làm component vẽ lại): nếu tạo mảng mới mỗi lần
  // thì hiệu ứng đường chạy bị bắt đầu lại liên tục.
  const trails = useMemo(() => Object.fromEntries(Object.entries(routes ?? {}).filter(([, lines]) => lines.length > 0).map(([id, lines]) => [id, lines.map((line) => line.map(([x, y]) => ({ x, y })))])), [routes]);

  // Hình học dựng một lần cho mỗi bộ dữ liệu của tầng. Mọi tầng đang hiện đều dựng đủ từng phòng (tô màu, chọn được).
  const built = useMemo<Built[]>(
    () =>
      visible.map((model) => {
        // Keep legacy drawings usable if polygon clipping rejects a CAD outline.
        let display = { solids: model.structure.solids.features, spaces: model.spaces };
        try {
          display = interiorDisplayGeometry(model.structure, model.spaces);
        } catch (error) {
          console.warn("WayFlo 3D could not clean the floor geometry", model.floorId, error);
        }
        const floorSpaces = display.spaces.filter((space) => !isOpen(space) && space.spaceType !== "column");
        const slabSpaces = floorSpaces.filter((space) => {
          const kind = fixtureKind(space);
          return kind !== "lift" && kind !== "escalator";
        });
        const kiosks = eventPlacements(events ?? [], model.spaces);
        const eventSpaces = new Set(kiosks.map(({ space }) => space.spaceId));
        const roofSpaces = floorSpaces.filter((space) => spaceKind(space) === "room" && !fixtureKind(space) && !space.kioskId && space.amenityKind !== "ATM" && !eventSpaces.has(space.spaceId));
        const roofs = new Map(roofSpaces.map((space) => [space.spaceId, blockOf([space], 0.12, SOLID_TOP)] as const));
        return {
          model,
          // Display cleanup cuts column footprints out of the wall solids.
          walls: extrude([...display.solids.filter((feature) => feature.properties.material !== "glass"), ...model.structure.columns.features]),
          glass: extrude(display.solids.filter((feature) => feature.properties.material === "glass")),
          doorways: storefrontDoors(model.structure.openings.features, display.spaces, display.solids),
          entrances: buildingDoors(model.structure.openings.features, model.spaces, display.solids),
          base: blockOf(slabSpaces, BASE_DEPTH, -BASE_DEPTH - 0.15),
          rooms: new Map(slabSpaces.map((space) => {
            const kind = spaceKind(space);
            const raised = space.amenityKind !== "ATM" && !space.kioskId && !eventSpaces.has(space.spaceId) && (blockKinds.includes(kind) || (kind === "core" && !fixtureKind(space)));
            return [space.spaceId, raised ? blockOf([space], BLOCK_HEIGHT) : flatOf([space])] as const;
          })),
          roofSpaces,
          roofs,
          kiosks,
          atms: atmSpots(model.spaces, model.structure.openings.features),
          railings: railingsOf(display.spaces, connectionLevels[connectionLevels.indexOf(model) - 1]?.spaces ?? []),
          canopies: canopiesOf(model),
          ao: wallAoOf(model, display.solids),
          glossy: slabSpaces.filter(isGlossy),
          matte: slabSpaces.filter((space) => !isGlossy(space)),
        };
      }),
    [visible, events, connectionLevels],
  );
  const closures = useMemo(() => new Map(built.map(({ model, doorways }) => {
    const offset: [number, number] = (model as FloorModel & { offset?: [number, number] }).offset ?? [0, 0];
    const props = blockProps(floorBlocks(blocks ?? [], model.floorId, offset), model.floorId, model.spaces, doorways);
    return [model.floorId, { props, zones: routeOnlyZones(routeBlockedAreas ?? [], model.floorId, offset, props) }];
  })), [built, blocks, routeBlockedAreas]);

  // Vỏ toà nhà theo đường bao liền của từng tầng: chỉ tính khi bật nhìn từ ngoài (ghép đa giác tốn vài trăm ms mỗi tầng).
  const shells = useMemo(() => {
    if (!exterior) return new Map<string, { footprint: ReturnType<typeof footprintOf> }>();
    return new Map(visible.map((model) => [model.floorId, { footprint: footprintOf(model) }]));
  }, [exterior, visible]);

  useEffect(() => {
    const current = built;
    return () =>
      current.forEach((item) => {
        item.walls?.dispose();
        item.glass?.dispose();
        item.ao?.texture.dispose();
        item.canopies?.dispose();
        item.railings.glass?.dispose();
        item.railings.rail?.dispose();
        item.base?.dispose();
        item.rooms.forEach((geometry) => geometry?.dispose());
        item.roofs.forEach((geometry) => geometry?.dispose());
      });
  }, [built]);

  // Khung nhìn theo hộp bao của mọi tầng đang hiện.
  const frame = useMemo(() => {
    const boxes = visible.length > 0 ? visible : models;
    const minX = Math.min(...boxes.map((m) => m.bounds[0]));
    const minY = Math.min(...boxes.map((m) => m.bounds[1]));
    const maxX = Math.max(...boxes.map((m) => m.bounds[2]));
    const maxY = Math.max(...boxes.map((m) => m.bounds[3]));
    const base = Math.min(...boxes.map((m) => m.elevation), 0);
    const top = Math.max(...boxes.map((m) => m.elevation), 0) + WALL_TOP;
    return { cx: (minX + maxX) / 2, cy: (minY + maxY) / 2, reach: Math.max(maxX - minX, maxY - minY, 10), midY: ((base + top) / 2) * factor, topY: top * factor, bottomY: base * factor - BASE_DEPTH };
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

  const { cx, cy, reach, midY, topY, bottomY } = frame;
  const high = effective === "high";
  // Ghép thang của các tầng liền kề (theo vị trí).
  const stacked = [...visible].sort((a, b) => a.elevation - b.elevation);
  const topFloorId = stacked[stacked.length - 1]?.floorId;
  // Chiều cao vỏ mỗi tầng = khoảng cách tới tầng ngay trên (tầng trên cùng: tới mép mái).
  // Nhìn từ ngoài: quảng trường lát gạch quanh toà (lề 14 m), mặt đường bên ngoài, hàng cây dọc mép quảng trường.
  const site = (() => {
    if (!exterior || stacked.length === 0) return null;
    const [minX, minY, maxX, maxY] = [Math.min(...stacked.map((m) => m.bounds[0])), Math.min(...stacked.map((m) => m.bounds[1])), Math.max(...stacked.map((m) => m.bounds[2])), Math.max(...stacked.map((m) => m.bounds[3]))];
    const margin = 14;
    const plaza = { x: (minX + maxX) / 2, y: (minY + maxY) / 2, w: maxX - minX + margin * 2, h: maxY - minY + margin * 2 };
    const trees: [number, number][] = [];
    const inset = 4;
    const [l, r, b, t] = [minX - margin + inset, maxX + margin - inset, minY - margin + inset, maxY + margin - inset];
    for (let x = l; x <= r; x += 11) trees.push([x, b], [x, t]);
    for (let y = b + 11; y < t; y += 11) trees.push([l, y], [r, y]);
    return { plaza, trees, z: stacked[0].elevation * factor - BASE_DEPTH - 0.17 };
  })();
  const floorHeights = new Map(stacked.map((model, index) => [model.floorId, index < stacked.length - 1 ? (stacked[index + 1].elevation - model.elevation) * factor : SOLID_TOP + ROOF_DEPTH]));

  // Đường đi trong toạ độ cảnh (y hướng lên), nối các chặng theo thứ tự tầng của lộ trình. Giữa hai chặng khác tầng, đường
  // đi theo thang gần nhất: thang bộ và thang cuốn thì lên / xuống dọc mặt dốc của mô hình, thang máy thì thẳng đứng.
  // Like the web, resolve connections from all levels even when one is isolated.
  const escalatorLinks = escalatorConnections(connectionLevels.map(model => ({ elevation: model.elevation, items: fixturesOf(model.spaces) })), factor);
  const { tourPath, climbs } = (() => {
    const legs = orderedRouteLegs ? orderedRouteLegs.flatMap((leg) => {
      const model = visible.find((item) => item.floorId === leg.floorId);
      return model && leg.points.length > 0 ? [{ model, line: leg.points }] : [];
    }) : Object.entries(routes ?? {}).flatMap(([id, lines]) => {
      const model = visible.find((item) => item.floorId === id);
      return model ? lines.filter((line) => line.length > 0).map((line) => ({ model, line })) : [];
    });
    const at = (x: number, y: number, model: FloorModel, up = 0) => new THREE.Vector3(x, model.elevation * factor + 0.9 + up, -y);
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
      const ride = kind === "escalator" ? escalatorRide(leg.model.spaces, [x, y], next.model.spaces, [next.line[0][0], next.line[0][1]]) : null;
      if (ride) climb.push(at(ride[0][0], ride[0][1], leg.model), at(ride[1][0], ride[1][1], next.model));
      for (let level = from, turn = 1; kind !== "escalator" && level !== to; level += step, turn = -turn) {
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
        const near = fixture && fixture.gap < 12 ? fixture.item : null;
        if (near && kind === "stair") {
          // Thang bộ: đi theo từng vế và chiếu nghỉ (hoặc theo vòng xoắn) của mô hình, cùng độ cao như mô hình vẽ.
          const lowerModel = step > 0 ? here : there;
          const upperModel = step > 0 ? there : here;
          const rise = (upperModel.elevation - lowerModel.elevation) * factor;
          const points = stairPath(near, rise);
          for (const [px, py, t] of step > 0 ? points : [...points].reverse()) climb.push(at(px, py, lowerModel, t * rise));
          const exit = step > 0 ? points[points.length - 1] : points[0];
          [x, y] = [exit[0], exit[1]];
          continue;
        }
        // Bản vẽ không có mô hình thang ở đây: tự đi xéo một vế dài RAMP_RUN mét theo hướng đang đi, đổi chiều ở mỗi tầng
        // (như thang gấp khúc) để sau vài tầng vẫn quay về gần chỗ cũ.
        const end: [number, number] = [x + heading[0] * RAMP_RUN * turn, y + heading[1] * RAMP_RUN * turn];
        climb.push(at(end[0], end[1], there));
        [x, y] = end;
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
  const shownConnectorIds = new Set(visible.filter(model =>
    (!touring || onTour(model)) && (!contextFloors || model.floorId === selectedFloorId)
  ).map(model => model.floorId));
  const shownConnectorKey = [...shownConnectorIds].sort().join('|');
  const escalatorsBelow = useMemo(() => {
    const origins = escalatorOriginsBelow([...models].sort((a,b) => a.elevation-b.elevation).map(model => ({
      floorId: model.floorId, elevation: model.elevation, items: fixturesOf(model.spaces),
    })), new Set(shownConnectorKey ? shownConnectorKey.split('|') : []), factor);
    return [...new Set(origins.map(item => item.floorId))].map(floorId => {
      const group = origins.filter(item => item.floorId === floorId);
      return { floorId, z: group[0].z, items: group.map(item => item.item), spaces: [] as Space[] };
    });
  }, [models, shownConnectorKey, factor]);
  const rises = { ...Object.fromEntries(connectorLinks(connectionLevels).filter(link => link.type !== "escalator").map((link) => [link.lowerId, (connectionLevels[link.upper].elevation - connectionLevels[link.lower].elevation) * factor])), ...escalatorLinks.rises };
  // Camera đi theo lộ trình bay thấp hơn sàn của tầng liền trên (65% khoảng cách giữa hai tầng gần nhau nhất), nếu không
  // tầng trên chắn giữa camera và đường đi. Chỉ có một tầng thì giữ độ cao theo cỡ toà nhà.
  const gaps = stacked.slice(1).map((model, index) => (model.elevation - stacked[index].elevation) * factor);
  const tourHeight = Math.min(Math.max(reach * 0.15, 10), gaps.length > 0 ? Math.max(Math.min(...gaps) * 0.65, 2.5) : Infinity);
  const tourBack = Math.min(Math.max(reach * 0.17, 12), tourHeight * 2.2);
  const fitFrame = (!followingMilestone && hasRoute
    ? routeFrame(cameraModels, routes, factor) : null) ?? sceneFrame(cameraModels, factor);
  const shift = screenShiftLeft * reach;
  const dx = shift * 0.83;
  const dz = shift * 0.56;
  const baseTarget: [number, number, number] = [cx + dx, midY, -cy + dz];
  const homePosition: [number, number, number] = [cx + reach * 0.62 + dx, topY + reach * 0.72, -cy + reach * 0.92 + dz];
  const selectedModel = models.find((model) => model.floorId === selectedFloorId) ?? null;
  // Phòng đang chọn (toạ độ cảnh: mặt bằng nằm trên mặt phẳng xz, y hướng lên) để camera lia tới.
  const focusSpace = selectedSpaceId ? selectedModel?.spaces.find((space) => space.spaceId === selectedSpaceId) : undefined;
  const focus: [number, number, number] | null = focusSpace && selectedModel ? [focusSpace.anchorX, selectedModel.elevation * factor, -focusSpace.anchorY] : null;

  // Màu sàn của phòng: gian hàng theo màu danh mục, phòng trống nhạt, phòng đang chọn màu chọn (trừ gian hàng giữ màu riêng).
  // Trong cảnh 3D màu được làm dịu (trộn về trắng xám) để ra vật liệu công trình hơn là mảng màu bản đồ; vẫn cùng sắc với
  // chú thích. Màu chọn giữ nguyên để nổi bật.
  const roomColor = (space: Space, chosen: boolean) => {
    const kind = spaceKind(space);
    const vacant = palette.vacant;
    const base = kind === "room" ? (space.poiId ? (spaceColors?.[space.spaceId] ?? palette.floor.room) : chosen ? palette.selected : vacant) : chosen ? palette.selected : palette.floor[kind];
    return chosen && base === palette.selected ? base : soften(base);
  };
  const selectedSpace = selectedSpaceId ? selectedModel?.spaces.find((space) => space.spaceId === selectedSpaceId) : undefined;

  return (
    <div
      className={`canvas-unzoom relative size-full ${chrome && !exterior ? "bg-plan-bg" : ""}`}
      // Nhìn từ ngoài: bầu trời chuyển màu sau canvas trong suốt (CSS, không tốn GPU).
      style={exterior ? { background: `linear-gradient(to bottom, ${SKY_TOP} 0%, ${SKY_HORIZON} 62%, ${SKY_GROUND} 100%)` } : undefined}
    >
      <Canvas
        // Camera commands keep the current GPU resources. Only a quality change rebuilds the canvas.
        key={chrome ? effective : "native"}
        // Không ánh xạ tông màu: màu trong cảnh đúng bằng màu của bảng màu, không bị ngả xám.
        flat
        frameloop={touring ? "always" : "demand"}
        // Bóng lọc PCF thường: bóng chỉ tính một lần nên đã mịn, lọc mềm (PCFSoft) tốn hơn nhiều ở màn độ phân giải cao.
        shadows={high}
        // iOS uses the screen DPR throughout rotation and zoom.
        dpr={fullGraphics ? window.devicePixelRatio : chrome ? [1, 1.75] : 1.75}
        gl={{ alpha: true, antialias: !useNativeQualityBudget }}
        camera={{ position: homePosition, fov: 42, near: 0.1, far: reach * 30 }}
        aria-label="Toà nhà 3D"
        onPointerMissed={() => {
          if (gestureMoved.current) return;
          onSelectSpace?.(null);
          if (chrome) setHomeNonce((value) => value + 1);
        }}
      >
        {/* Chế độ nhẹ: ánh sáng phẳng như cũ. Hiệu ứng ánh sáng: ánh sáng môi trường + đèn chính có bóng (SceneEffects) gánh
            phần lớn, đèn nền giảm xuống để màu không bị bệt. */}
        <ambientLight intensity={high ? 0.75 : chrome ? palette.ambient : 0.85} />
        <hemisphereLight args={["#ffffff", "#9aa3b2", high ? 0.55 : chrome ? palette.hemisphere : 0.65]} />
        {!high && <directionalLight position={[cx + reach, topY + reach * 1.4, -cy + reach * 0.6]} intensity={chrome ? 1.7 : 2.2} />}
        <directionalLight position={[cx - reach, topY + reach * 0.6, -cy - reach]} intensity={high ? 0.35 : chrome ? 0.5 : 0.45} />
        <SceneEffects
          quality={effective}
          shadows={high}
          bounds={{ cx, cz: -cy, reach, bottomY, topY }}
          shadowKey={`${visible.map((model) => model.floorId).join(",")}|${factor}|${selectedFloorId}|${selectedSpaceId}|${touring}`}
          background={exterior ? SKY_HORIZON : background}
          onSlow={chrome && !fullGraphics ? () => setDegraded(true) : undefined}
        />
        <OwnerOrbitControls target={followingMilestone ? undefined : baseTarget} frame={sceneFrame(cameraModels, factor)} dragMode={viewMode === "2d" ? "pan" : dragMode} flat={viewMode === "2d"} onGestureChange={onGestureChange} />
        <SceneFitRig frame={fitFrame} flat={viewMode === "2d"} nonce={`${resetKey}:${homeNonce}`} paused={followingMilestone} />
        {!chrome && <CameraDepthRig frame={sceneFrame(visible, factor)} />}
        {useNativeQualityBudget && <NativeFxaa />}
        {useNativeQualityBudget && <NativeQuality />}
        {/* Lưới nền theo mét dưới chân toà (ô 5 m, ô lớn 25 m), nhạt dần theo khoảng cách. Một mặt phẳng shader, một lệnh vẽ. */}
        {!exterior && (
          <Grid
            position={[cx, bottomY - 0.08, -cy]}
            infiniteGrid
            cellSize={5}
            sectionSize={25}
            cellThickness={0.6}
            sectionThickness={1}
            cellColor={palette.gridCell}
            sectionColor={palette.gridSection}
            fadeDistance={reach * 3}
            fadeStrength={1.5}
            followCamera={false}
          />
        )}
        <ZoomRig command={zoom} />
        {touring && tourPath.length >= 2 && <TourRig path={tourPath} back={tourBack} height={tourHeight} onDone={stopTour} />}
        {chrome && <IntroRig home={{ target: baseTarget, position: homePosition }} />}
        {chrome && <FocusRig point={focus} near={reach * 0.95} home={{ target: baseTarget, position: homePosition }} homeNonce={homeNonce} />}
        <RealismRig registry={realism} reach={reach} wallScale={WALL_SCALE} exterior={exterior} guiding={(hasRoute || followingMilestone) && viewMode === "3d"} />
        <group rotation={[-Math.PI / 2, 0, 0]}>
          {site && <SiteGround site={site} shadows={high} />}
          {liftModel && <Elevators3D model={liftModel} levels={models} spread={factor}
            visibleFloorIds={visible.filter((model) => (!touring || onTour(model)) &&
              (!contextFloors || !selectedFloorId || model.floorId === selectedFloorId) && !dimmedFloors?.has(model.floorId)).map((model) => model.floorId)}
            lightweight={useNativeQualityBudget} shadows={high} animate={chrome && !onlySelected && !touring && !hasRoute} />}
          {escalatorsBelow.map(group => <group key={`below-${group.floorId}`} position={[0, 0, group.z]}>
            <Fixtures3D spaces={group.spaces} itemsOverride={group.items}
              rises={rises} shadows={high} hasElevators escalatorLandings={escalatorLinks.landings} />
          </group>)}
          {built.map(({ model, walls, glass, base, rooms, roofSpaces, roofs, doorways, entrances, kiosks, atms, railings, glossy, matte, canopies, ao }) => {
            const selected = model.floorId === selectedFloorId;
            const z = model.elevation * factor;
            // Đang đi theo lộ trình: ẩn các tầng không có đường đi, nếu không tầng phía trên che mất đường.
            if (touring && !onTour(model)) return null;
            const presentation = floorPresentation(model.floorId, selectedFloorId);
            if (dimmedFloors?.has(model.floorId)) {
              return <group key={model.floorId} position={[0, 0, z]}>
                {base && <mesh geometry={base} raycast={noRaycast}>
                  <meshBasicMaterial color="#a4b5cc" transparent opacity={0.20} depthWrite={false} toneMapped={false} />
                </mesh>}
                {walls && <mesh geometry={walls} scale={[1, 1, WALL_SCALE]} raycast={noRaycast}>
                  <meshBasicMaterial color="#96a8be" transparent opacity={0.17} depthWrite={false} toneMapped={false} />
                </mesh>}
                {railings.glass && <mesh geometry={railings.glass} raycast={noRaycast}>
                  <meshBasicMaterial color="#a4b5cc" transparent opacity={0.18} depthWrite={false} toneMapped={false} />
                </mesh>}
                {railings.rail && <mesh geometry={railings.rail} raycast={noRaycast}>
                  <meshBasicMaterial color={palette.rail} transparent opacity={0.45} depthWrite={false} toneMapped={false} />
                </mesh>}
                <Fixtures3D spaces={model.spaces}
                  itemsOverride={fixturesOf(model.spaces).filter(item => item.kind === "escalator")}
                  rises={rises} escalatorLandings={escalatorLinks.landings} />
              </group>;
            }
            if (contextFloors && presentation.dimmed) {
              return <group key={model.floorId} position={[0, 0, z]}>
                {base && <mesh geometry={base} raycast={noRaycast}>
                  <meshBasicMaterial color="#b8cbe3" transparent opacity={0.10}
                    depthWrite={false} side={THREE.DoubleSide} toneMapped={false} />
                </mesh>}
              </group>;
            }
            const labeledEvents = new Set(!hasRoute ? kiosks.map(({ space }) => space.spaceId) : []);
            return (
              <group key={model.floorId} position={[0, 0, z]}>
                <group ref={registerIn(realism, WALL_ROLE)} scale={[1, 1, WALL_SCALE]}>
                  <FloorRooms
                    spaces={roofSpaces}
                    geometries={roofs}
                    hoverEnabled={false}
                    shadows={high}
                    finish="terrazzo"
                    uvOrigin={[model.bounds[0], model.bounds[1]]}
                    colorOf={(space) => roomColor(space, space.spaceId === selectedSpaceId)}
                    onPick={(space, event) => {
                      if (gestureMoved.current || event.delta > DRAG_PX) return;
                      if (selected) onSelectSpace?.(space.spaceId);
                      else if (onPickOnFloor) onPickOnFloor(model.floorId, model.structure.floorVersionId, space.spaceId);
                      else onSelectFloor?.(model.floorId);
                    }}
                  />
                </group>
                {/* Mọi phòng của tầng trong một mesh (FloorRooms); phòng đang chọn vẽ thêm một khối riêng nhô cao hẳn. */}
                {/* Lối đi, sảnh: sàn bóng nhẹ (đá mài) phản chiếu ánh sáng môi trường; gian hàng, phòng: sàn nhám. */}
                <FloorRooms
                  spaces={glossy}
                  hoverEnabled={chrome}
                  roughness={0.32}
                  finish="tile"
                  uvOrigin={[model.bounds[0], model.bounds[1]]}
                  register={registerIn(realism, BLOCK_ROLE)}
                  ao={ao}
                  geometries={rooms}
                  shadows={high}
                  colorOf={(space) => roomColor(space, false)}
                  onPick={(space, event) => {
                    // Kéo để xoay rồi thả chuột trên cùng một phòng không phải là bấm chọn.
                    if (event.delta > DRAG_PX) return;
                    // Phòng của tầng khác tầng đang làm việc: chuyển sang tầng đó và chọn luôn phòng.
                    if (gestureMoved.current) return;
                    if (selected) onSelectSpace?.(space.spaceId);
                    else if (onPickOnFloor) onPickOnFloor(model.floorId, model.structure.floorVersionId, space.spaceId);
                    else onSelectFloor?.(model.floorId);
                  }}
                  onHover={(space) =>
                    setHovered((current) => {
                      if (!space) return current?.floor === model.floorId ? null : current;
                      return current?.space.spaceId === space.spaceId ? current : { floor: model.floorId, space };
                    })
                  }
                />
                <FloorRooms
                  spaces={matte}
                  hoverEnabled={chrome}
                  finish="terrazzo"
                  uvOrigin={[model.bounds[0], model.bounds[1]]}
                  register={registerIn(realism, BLOCK_ROLE)}
                  ao={ao}
                  geometries={rooms}
                  shadows={high}
                  colorOf={(space) => roomColor(space, false)}
                  onPick={(space, event) => {
                    // Kéo để xoay rồi thả chuột trên cùng một phòng không phải là bấm chọn.
                    if (event.delta > DRAG_PX) return;
                    // Phòng của tầng khác tầng đang làm việc: chuyển sang tầng đó và chọn luôn phòng.
                    if (gestureMoved.current) return;
                    if (selected) onSelectSpace?.(space.spaceId);
                    else if (onPickOnFloor) onPickOnFloor(model.floorId, model.structure.floorVersionId, space.spaceId);
                    else onSelectFloor?.(model.floorId);
                  }}
                  onHover={(space) =>
                    setHovered((current) => {
                      if (!space) return current?.floor === model.floorId ? null : current;
                      return current?.space.spaceId === space.spaceId ? current : { floor: model.floorId, space };
                    })
                  }
                />
                {selected && selectedSpace && rooms.get(selectedSpace.spaceId) && (
                  <mesh
                    ref={registerIn(realism, { role: "block", base: blockKinds.includes(spaceKind(selectedSpace)) ? 2 : 1 })}
                    geometry={rooms.get(selectedSpace.spaceId) ?? undefined}
                    position={[0, 0, -0.005]}
                    scale={[1, 1, blockKinds.includes(spaceKind(selectedSpace)) ? 2 : 1]}
                    castShadow={high}
                    raycast={() => null}
                  >
                    <meshStandardMaterial color={roomColor(selectedSpace, true)} emissive={palette.selected} emissiveIntensity={0.12} side={THREE.DoubleSide} roughness={0.85} metalness={0} />
                    {/* Viền màu chọn dày 2,5 px trên các cạnh của khối đang chọn (một lệnh vẽ). */}
                    <Edges threshold={25} lineWidth={2.5} color={palette.selected} />
                  </mesh>
                )}
                {base && (
                  <mesh geometry={base} receiveShadow={high}>
                    <meshStandardMaterial color={palette.base} roughness={0.9} metalness={0} polygonOffset polygonOffsetFactor={2} polygonOffsetUnits={2} />
                  </mesh>
                )}
                {walls && (
                  <mesh ref={registerIn(realism, WALL_ROLE)} geometry={walls} scale={[1, 1, WALL_SCALE]} castShadow={high} receiveShadow={high} raycast={noRaycast}>
                    <meshStandardMaterial color={palette.wall} roughness={0.6} />
                    {/* Viền mảnh trên các cạnh của tường (tính một lần): khối sắc nét như bản phối cảnh kiến trúc. */}
                    <Edges threshold={30} color={palette.edge} />
                  </mesh>
                )}
                {/* Mặt tiền kính của gian hàng (khối tường vật liệu "glass" trong bản vẽ). */}
                <StorefrontDoors3D doors={doorways} logos={logosBySpace} shadows={high} realism={realism} wallScale={WALL_SCALE}
                  detailDistance={useNativeQualityBudget ? reach * 0.65 : undefined} />
                <BuildingDoors3D doors={entrances} shadows={high} realism={realism} wallScale={WALL_SCALE} exterior={exterior} />
                {(() => {
                  const closure = closures.get(model.floorId);
                  if (!closure) return null;
                  return <>
                    {closure.zones.length > 0 && <BlockedZones zones={closure.zones} />}
                    <BlockProps3D props={closure.props}
                      labelHeight={Math.min(Math.max(reach * 0.02, 1.2), 2.4)} occluded={!selectedFloorId} />
                  </>;
                })()}
                {glass && (
                  <mesh ref={registerIn(realism, WALL_ROLE)} geometry={glass} scale={[1, 1, WALL_SCALE]} raycast={noRaycast} renderOrder={2}>
                    <meshStandardMaterial color={palette.glass} roughness={0.08} metalness={0.15} transparent opacity={0.38} depthWrite={false} />
                    {/* khung nhôm mảnh theo các tấm kính mặt tiền */}
                    <Edges threshold={30} color={palette.rail} />
                  </mesh>
                )}
                {/* Nhìn từ ngoài: mái phủ tầng trên cùng (có mái kính trên giếng trời), mái che ở các cửa ra ngoài. */}
                {exterior && shells.get(model.floorId)?.footprint && (
                  <ShellMeshes
                    footprint={shells.get(model.floorId)!.footprint!}
                    height={floorHeights.get(model.floorId) ?? SOLID_TOP + ROOF_DEPTH}
                    roofAt={model.floorId === topFloorId ? SOLID_TOP : null}
                    roofDepth={ROOF_DEPTH}
                    colors={{ glass: palette.facade, frame: palette.rail, roof: palette.roof }}
                    shadows={high}
                  />
                )}
                {exterior && model.floorId === topFloorId && shells.get(model.floorId)?.footprint && <Skylight footprint={shells.get(model.floorId)!.footprint!} colors={{ glass: palette.glass, frame: palette.rail }} shadows={high} />}
                {exterior && canopies && (
                  <mesh geometry={canopies} castShadow={high} raycast={noRaycast}>
                    <meshStandardMaterial color={palette.rail} roughness={0.4} metalness={0.5} />
                  </mesh>
                )}
                {/* Lan can kính quanh giếng trời. */}
                {railings.glass && (
                  <mesh geometry={railings.glass} raycast={noRaycast} renderOrder={2}>
                    <meshStandardMaterial color={palette.glass} roughness={0.08} metalness={0.15} transparent opacity={0.32} depthWrite={false} />
                  </mesh>
                )}
                {railings.rail && (
                  <mesh geometry={railings.rail} raycast={noRaycast} castShadow={high}>
                    <meshStandardMaterial color={palette.rail} roughness={0.35} metalness={0.6} />
                  </mesh>
                )}
                {chrome && trails[model.floorId] ? <RouteTrail lines={trails[model.floorId]} offset={ORIGIN} size={Math.max(reach * 0.007, 0.4)} place={placeRoute} loops={3} /> : null}
                {!chrome && !orderedRouteLegs && (routes?.[model.floorId] ?? []).filter(line => line.length > 1).map((line, index) => {
                  const [originX, originY] = line[0];
                  const points = roundFloorRoute(line, model).map(([x, y]): [number, number, number] => [x - originX, y - originY, 0]);
                  if (points.length < 2) return null;
                  return (
                    <group key={`route-${index}`} position={[originX, originY, 0.95]}>
                      {!followingMilestone && <Line points={points} color="#ffffff" lineWidth={9}
                        depthTest={!selectedFloorId} depthWrite={false} transparent renderOrder={999} />}
                      <Line points={points} color={followingMilestone ? "#729FFF" : "#1664FF"}
                        lineWidth={followingMilestone ? 3 : 5} depthTest={!selectedFloorId}
                        depthWrite={false} transparent renderOrder={1000} />
                    </group>
                  );
                })}
                <Fixtures3D spaces={model.spaces} rises={rises} shadows={high} hasElevators={Boolean(liftModel)} escalatorLandings={escalatorLinks.landings} />
                <Atm3D spots={atms} shadows={high} />
                <MapKiosks3D spaces={model.spaces}
                  onSelect={id => { if (!gestureMoved.current) onSelectSpace?.(id); }} />
                {<EventKiosks3D placements={kiosks} spaces={model.spaces} doors={doorways} showLabels={!hasRoute && showPois && presentation.showPois}
                  onSelect={(ids) => { if (!gestureMoved.current) onSelectEvents?.(ids); }} />}
                {/* No generated lobby furniture: the deployed web reference has no benches here. */}
                {/* Đèn âm trần trên mặt dưới bản sàn của tầng này (trần của tầng ngay dưới). */}
                <CeilingLights spaces={model.spaces} z={-BASE_DEPTH - 0.16} />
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
                {presentation.showPois && showPois && !exterior && (
                  <PoiLabels
                    selectedId={selectedSpaceId ?? null}
                    guiding={hasRoute || followingMilestone}
                    focus={labelFocus}
                    dot={palette.poi}
                    labels={model.spaces.flatMap<PoiLabel>((space) => {
                      if (isMapKiosk(space)) {
                        if (followingMilestone) return [];
                        return [{ id: space.spaceId, text: space.kioskName!,
                          position: [space.anchorX, space.anchorY, 3.4] as [number, number, number],
                          priority: space.areaM2 ?? 0, iconUrl: kioskIcon }];
                      }
                      const restroom = isRestroom(space);
                      if ((!restroom && (!space.poiId || !space.poiName)) || labeledEvents.has(space.spaceId)) return [];
                      const height = roofs.has(space.spaceId)
                        ? (SOLID_TOP + 0.42) * WALL_SCALE
                        : BLOCK_HEIGHT * (space.spaceId === selectedSpaceId ? 2 : 1) + 0.3;
                      return [{
                        id: space.spaceId,
                        text: restroom ? restroomLabel(space) : space.poiName!,
                        iconUrl: restroom ? restroomIcon : undefined,
                        position: [space.anchorX, space.anchorY, height] as [number, number, number],
                        priority: space.areaM2 ?? 0,
                        dot: spaceColors?.[space.spaceId],
                        poiId: space.poiId,
                        routeEndpoint: routeEndpoints?.some(endpoint =>
                          endpoint.poiId === space.poiId || endpoint.spaceId === space.spaceId),
                      }];
                    })}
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
            <Line points={climb.map((point) => point.clone().sub(climb[0]))} color="#f97316" lineWidth={5} depthTest={false} renderOrder={8} />
          </group>
        ))}
        {!chrome && orderedRouteLegs && (() => {
          const path = routePath(models, orderedRouteLegs, factor, rides, roundFloorRoute, routeTransitions);
          return path.length > 1 ? <OverviewRouteTrail pathKey={JSON.stringify(path)} /> : null;
        })()}
        {children}
      </Canvas>

      {chrome && (
        <>
      <div role="group" aria-label="Phóng to, thu nhỏ" className="wf-control absolute right-3 bottom-[76px] flex flex-col overflow-hidden bg-surface">
        {([[0.8, "+", "Phóng to"], [1.25, "−", "Thu nhỏ"]] as const).map(([factor, sign, label]) => (
          <button key={label} type="button" aria-label={label} title={label} onClick={() => setZoom((current) => ({ factor, nonce: (current?.nonce ?? 0) + 1 }))} className="flex size-8 items-center justify-center text-heading leading-none text-fg2 hover:bg-hover hover:text-fg">
            {sign}
          </button>
        ))}
      </div>
      {tourPath.length >= 2 && (
        <button
          type="button"
          aria-pressed={touring}
          onClick={() => setTour(touring ? null : (routes ?? null))}
          className={`absolute top-14 right-3 flex h-8 items-center gap-1.5 rounded-control border px-2.5 shadow-xs text-ui font-medium ${touring ? "border-brand-600 bg-brand-600 text-on-brand" : "border-line2 bg-surface text-fg2 hover:bg-hover hover:text-fg"}`}
        >
          <Icon name="route" size={15} />
          {touring ? "Dừng đi theo lộ trình" : "Đi theo lộ trình"}
        </button>
      )}
      <div className="absolute top-3 right-3 flex items-center gap-2">
        <button
          type="button"
          aria-pressed={exterior}
          onClick={() => setExterior((value) => !value)}
          title="Nhìn toà nhà từ ngoài: tường cao đủ, mái, mái kính giếng trời, mái che cửa ra vào"
          className="wf-control flex h-8 items-center gap-1.5 bg-surface px-2.5 text-ui font-medium text-fg2 hover:bg-hover hover:text-fg"
        >
          <Icon name="building" size={15} className={exterior ? "text-brand-600" : undefined} />
          Nhìn từ ngoài: {exterior ? "Bật" : "Tắt"}
        </button>
        <button
          type="button"
          aria-pressed={effective === "high"}
          onClick={toggleQuality}
          title={degraded ? "Máy đang chạy chậm nên đã tự tắt hiệu ứng; bấm để bật lại" : "Bóng đổ, ánh sáng môi trường và bóng chân tường"}
          className="wf-control flex h-8 items-center gap-1.5 bg-surface px-2.5 text-ui font-medium text-fg2 hover:bg-hover hover:text-fg"
        >
          <Icon name="sun" size={15} className={effective === "high" ? "text-brand-600" : undefined} />
          Hiệu ứng ánh sáng: {effective === "high" ? "Bật" : degraded ? "Tự tắt" : "Tắt"}
        </button>
      </div>
      <button
        type="button"
        onClick={() => setResetKey((value) => value + 1)}
        className="wf-control absolute right-3 bottom-9 flex h-8 items-center gap-1.5 bg-surface px-2.5 text-ui font-medium text-fg2 hover:bg-hover hover:text-fg"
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
      <div className="pointer-events-none absolute inset-x-0 bottom-0 flex h-7 items-center border-t border-line bg-surface/90 px-3 font-mono text-caption text-fg3">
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

