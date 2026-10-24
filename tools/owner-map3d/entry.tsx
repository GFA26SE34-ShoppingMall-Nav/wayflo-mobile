import React, { useEffect, useMemo, useState, useRef } from "react";
import FloorPlanView, { type PlanHandle } from "./FloorPlanView";
import Label3D from "./Label3D";
import { createRoot } from "react-dom/client";
import { useThree, useFrame } from "@react-three/fiber";
import { NativeAntialias } from './NativeAntialias';
import { Line } from "@react-three/drei";
import * as THREE from "three";
import BuildingView3D from "./WebBuildingView3D";
import { supportsWebGL } from "./webgl";
import { mobileFloorSpread } from "./scene-framing.mjs";
import { nativeRoutes } from "./native-routes.mjs";
import { routeHeading } from './plan-heading.mjs';

const send = (type: string, id?: unknown) =>
  (window as any).WayFloNative?.postMessage(JSON.stringify({ type, id }));
const hidden = new Set<string>();
const root = createRoot(document.getElementById("root")!);
let update: (value: any) => void;
const shift = (geometry: any, dx: number, dy: number) => ({
  ...geometry,
  coordinates: move(geometry.coordinates, dx, dy),
});
function move(value: any, dx: number, dy: number): any {
  if (!Array.isArray(value)) return value;
  return typeof value[0] === "number"
    ? [value[0] + dx, value[1] + dy, ...value.slice(2)]
    : value.map((item: any) => move(item, dx, dy));
}
function modelsOf(input: any[]) {
  return input.map((model) => {
    const [dx, dy] = model.offset ?? [0, 0];
    const spaces = model.spaces.map((space: any) => ({
      ...space, geometry: shift(space.geometry, dx, dy),
      anchorX: space.anchorX + dx, anchorY: space.anchorY + dy,
    }));
    const points = spaces.flatMap((space: any) => {
      const flatten = (v: any): number[][] => typeof v?.[0] === "number"
        ? [v] : Array.isArray(v) ? v.flatMap(flatten) : [];
      return flatten(space.geometry.coordinates);
    });
    const bounds = model.bounds
      ? [model.bounds[0] + dx, model.bounds[1] + dy, model.bounds[2] + dx, model.bounds[3] + dy]
      : points.length ? [
        Math.min(...points.map((p: any) => p[0])), Math.min(...points.map((p: any) => p[1])),
        Math.max(...points.map((p: any) => p[0])), Math.max(...points.map((p: any) => p[1])),
      ] : [0, 0, 10, 10];
    const features = (collection: any) => ({
      ...collection,
      features: (collection?.features ?? []).map((feature: any) => ({
        ...feature, geometry: shift(feature.geometry, dx, dy),
      })),
    });
    return { ...model, bounds, spaces,
      structure: { ...model.structure,
        solids: features(model.structure.solids), columns: features(model.structure.columns),
        openings: features(model.structure.openings) },
    };
  });
}

const seenCommands = { camera: 0, focus: 0 };
function NativeCamera({ data, elevation }: { data: any; elevation: number }) {
  const { camera, controls, invalidate } = useThree();
  const following = useRef(true);
  const lastStep = useRef(data.focusedStep);
  const lastFit = useRef(data.fit);
  const animation = useRef<any>(null);
  useEffect(() => {
    const orbit = controls as any;
    if (!orbit) return;
    const stop = () => { following.current = false; animation.current = null; };
    orbit.addEventListener('start', stop);
    return () => orbit.removeEventListener('start', stop);
  }, [controls]);
  useEffect(() => {
    const orbit = controls as any;
    if (!orbit?.target) return;
    if (data.camera !== seenCommands.camera) {
      const offset = camera.position.clone().sub(orbit.target);
      const spherical = new THREE.Spherical().setFromVector3(offset);
      spherical.theta = data.north ? 0 : spherical.theta + THREE.MathUtils.degToRad(data.rotate ?? 0);
      spherical.phi = THREE.MathUtils.clamp(
        spherical.phi - THREE.MathUtils.degToRad(data.tilt ?? 0), 0.05, Math.PI / 2.05);
      camera.position.copy(orbit.target.clone().add(new THREE.Vector3().setFromSpherical(spherical)));
    }
    const recenter = data.fit !== lastFit.current ||
      (data.focus !== seenCommands.focus && data.focusedStep === lastStep.current);
    if (recenter) following.current = true;
    lastFit.current = data.fit;
    lastStep.current = data.focusedStep;
    if ((data.focus !== seenCommands.focus || recenter) && data.target && following.current) {
      const offset = camera.position.clone().sub(orbit.target);
      const target = new THREE.Vector3(data.target[0], elevation + .5, -data.target[1]);
      if (data.viewMode === '2d') {
        offset.set(0, 32, .01);
      } else if (data.focusBearing != null) {
        const bearing = THREE.MathUtils.degToRad(data.focusBearing);
        offset.set(-Math.sin(bearing) * 18, 16, Math.cos(bearing) * 18);
      } else {
        offset.setLength(Math.min(offset.length(), 32));
      }
      const from = new THREE.Spherical().setFromVector3(camera.position.clone().sub(orbit.target));
      const to = new THREE.Spherical().setFromVector3(offset);
      to.theta = from.theta + Math.atan2(Math.sin(to.theta-from.theta), Math.cos(to.theta-from.theta));
      animation.current = {from, to, target, startTarget: orbit.target.clone(), started: performance.now()};
    }
    seenCommands.camera = data.camera;
    seenCommands.focus = data.focus;
    orbit.update();
    invalidate();
  }, [data.camera, data.focus, data.fit, camera, controls, invalidate, elevation]);
  useFrame(() => {
    const move = animation.current;
    const orbit = controls as any;
    if (!move || !orbit) return;
    const t = Math.min((performance.now()-move.started)/420,1);
    const k = 1-Math.pow(1-t,3);
    orbit.target.lerpVectors(move.startTarget,move.target,k);
    const spherical = new THREE.Spherical(
      THREE.MathUtils.lerp(move.from.radius,move.to.radius,k),
      THREE.MathUtils.lerp(move.from.phi,move.to.phi,k),
      THREE.MathUtils.lerp(move.from.theta,move.to.theta,k));
    camera.position.copy(orbit.target).add(new THREE.Vector3().setFromSpherical(spherical));
    camera.lookAt(orbit.target); orbit.update();
    if (t === 1) animation.current = null;
    else invalidate();
  });
  return null;
}

class SafeScene extends React.Component<React.PropsWithChildren, { error: boolean }> {
  state = { error: false };
  static getDerivedStateFromError() { return { error: true }; }
  componentDidCatch(error: Error) {
    (window as any).WayFloNative?.postMessage(JSON.stringify({
      type: "error", reason: "react", message: String(error.message).slice(0,300),
    }));
  }
  render() { return this.state.error ? null : this.props.children; }
}

function App() {
  const [data, setData] = useState<any>(null);
  useEffect(() => {
    update = setData;
    send(supportsWebGL() ? "ready" : "error");
  }, []);
  const modelKey = JSON.stringify(data?.models ?? []);
  const models = useMemo(() => modelsOf(JSON.parse(modelKey)), [modelKey]);
  const spaceColors = useMemo(() => Object.fromEntries(models.flatMap((model) => model.spaces
    .filter((space: any) => /^#[0-9a-f]{6}$/i.test(space.poiColor ?? ''))
    .map((space: any) => [space.spaceId, space.poiColor]))), [models]);
  const routeKey = JSON.stringify(data?.routes ?? []);
  const routeLegKey = JSON.stringify(data?.routeLegs ?? []);
  const routeLegs = useMemo(() => JSON.parse(routeLegKey), [routeLegKey]);
  const routes = useMemo(() => {
    const features = JSON.parse(routeKey);
    return nativeRoutes(data?.selectedFloorId, features, routeLegs);
  }, [routeKey, data?.selectedFloorId, routeLegs, data?.focusedStep]);
  if (!data || !models.length) return null;
  const spread = mobileFloorSpread(models);
  const elevation = (models.find((m) => m.floorId === data.selectedFloorId)?.elevation ?? 0) * spread;
  const step = (data.routes ?? []).find((r: any) => r.kind === "step");
  if (data.viewMode === '2d') return <NativePlan data={data} models={models} routes={routes} colors={spaceColors} />;
  return <SafeScene>
    <BuildingView3D models={models} selectedFloorId={data.selectedFloorId} hidden={hidden}
      selectedSpaceId={data.selectedSpaceId} onlySelected={data.onlySelected}
      spaceColors={spaceColors}
      dragMode={data.dragMode ?? 'rotate'}
      spread={spread} rides={data.rides ?? []}
      viewMode={data.viewMode ?? '3d'}
      orderedRouteLegs={data.selectedFloorId ? undefined : routeLegs}
      chrome={false} command={{ action: "fit", nonce: data.fit }}
      onSelectSpace={(id) => send("space", id)}
      onSelectFloor={(id) => send("floor", id)}
      onPickOnFloor={(floor, version, space) => space ? send("space", space) : send("floor", floor)}
      routes={routes}>
      <NativeCamera data={data} elevation={elevation} />
      <NativeAntialias />
      <RoutePins data={data} models={models} spread={spread} />
      {step?.points.length > 1 && <Line
        points={step.points.map(([x, y]: number[]) => [x, elevation + .95, -y])}
        color="#1664FF" lineWidth={5} depthTest={false} renderOrder={1001} />}
    </BuildingView3D>
  </SafeScene>;
}

function routePins(data: any) {
  const legs = (data.routeLegs ?? []).filter((leg: any) => leg.points?.length);
  if (!legs.length) return [];
  const first = legs[0], last = legs[legs.length - 1];
  const pins = [
    { floorId: first.floorId, point: first.points[0], color: '#16a34a', text: 'A', label: 'Bắt đầu' },
    { floorId: last.floorId, point: last.points[last.points.length-1], color: '#dc2626', text: 'B', label: 'Kết thúc' },
  ];
  for (const [index, t] of (data.transitions ?? []).entries()) {
    const leg = data.routeLegs?.[t.afterLeg];
    if (!leg?.points?.length) continue;
    const name = t.type === 'elevator' ? 'Thang máy' : t.type === 'escalator' ? 'Thang cuốn' : 'Cầu thang';
    const floor = (data.models ?? []).find((m: any) => m.floorId === t.toFloorId)?.label ?? '';
    pins.push({floorId: leg.floorId, point: leg.points[leg.points.length-1],
      color:'#6d4ecb', text:`T${index+1}`, label:`${name} → ${floor}`});
  }
  const active = (data.routes ?? []).find((r: any) => r.kind === 'step');
  if (data.focusedStep != null && active?.points?.length) {
    pins.push({floorId:data.selectedFloorId, point:active.points[0], color:'#1664FF',
      text:'●', label:'Bạn đang ở đây'});
  }
  return pins;
}

function RoutePins({ data, models, spread }: any) {
  return <>{routePins(data).filter(pin => !data.selectedFloorId || pin.floorId === data.selectedFloorId).map(pin => {
    const model = models.find((m: any) => m.floorId === pin.floorId);
    if (!model) return null;
    return <group key={pin.text} position={[pin.point[0], model.elevation*spread+1.2, -pin.point[1]]}>
      <mesh renderOrder={1010}><sphereGeometry args={[.65,12,12]} /><meshBasicMaterial color={pin.color} depthTest={false} /></mesh>
      <Label3D text={`${pin.text} · ${pin.label}`} position={[0,2,0]} height={1.7} background={pin.color} color="#ffffff" />
    </group>;
  })}</>;
}

function NativePlan({ data, models, routes, colors }: any) {
  const plan = useRef<PlanHandle>(null);
  const following = useRef(true);
  const lastFocus = useRef(data.focus);
  const lastStep = useRef(data.focusedStep);
  const lastFit = useRef(data.fit);
  const model = models.find((m: any) => m.floorId === data.selectedFloorId) ?? models[0];
  useEffect(() => {
    if (data.fit !== lastFit.current) following.current = true;
    lastFit.current = data.fit;
    const segment = (data.routes ?? []).find((r: any) => r.kind === 'step')?.points;
    if (following.current && data.focusedStep != null && segment?.length) {
      plan.current?.focusPoint(segment[0][0], segment[0][1], routeHeading(segment) ?? undefined);
    } else plan.current?.fit();
  }, [data.fit, model.floorId]);
  useEffect(() => {
    const explicitRecenter = data.focus !== lastFocus.current && data.focusedStep === lastStep.current;
    if (explicitRecenter) following.current = true;
    lastFocus.current = data.focus;
    lastStep.current = data.focusedStep;
    const segment = (data.routes ?? []).find((r: any) => r.kind === 'step')?.points;
    if (data.focusedStep != null && following.current && segment?.length) {
      plan.current?.focusPoint(segment[0][0], segment[0][1], routeHeading(segment) ?? undefined);
    } else if (data.focusedStep == null && data.target) {
      plan.current?.focusPoint(data.target[0], data.target[1]);
    }
  }, [data.focus, model.floorId]);
  const pins = routePins(data).filter(pin => pin.floorId === model.floorId)
    .map(pin => ({x:pin.point[0], y:pin.point[1], color:pin.color, text:pin.text,
      label:pin.text === '●' ? pin.label : undefined}));
  return <FloorPlanView key={model.floorId} ref={plan} bounds={model.bounds}
    onManual={() => { following.current = false; }}
    structure={model.structure} spaces={model.spaces} label={`Mặt bằng tầng ${model.label}`}
    selectedSpaceId={data.selectedSpaceId} onSelectSpace={id => send('space',id)}
    spaceColors={colors} route={routes[model.floorId]} pins={pins}
    activeRoute={(data.routes ?? []).find((r: any) => r.kind === 'step')?.points} />;
}

(window as any).WayFloMap = {
  setState: (data: any) => update?.(data),
  dispose: () => root.unmount(),
};
window.addEventListener("error", () => send("error"));
root.render(<App />);
