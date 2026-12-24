import UtilityPins from './UtilityPins';
import { routePersonAngle } from "./route-person.mjs";
import RoutePerson from "./RoutePerson";
import React, { useEffect, useMemo, useState, useRef } from "react";
import FloorPlanView, { type PlanHandle } from "./FloorPlanView";
import Label3D from "./Label3D";
import { RouteTrail } from "./Scene3D";
import { createRoot } from "react-dom/client";
import { useThree, useFrame } from "@react-three/fiber";
import * as THREE from "three";
import BuildingView3D from "./WebBuildingView3D";
import { addPoiLogos, usePoiLogos } from "./PoiLabels";
import { supportsWebGL } from "./webgl";
import { BUILDING_SPREAD } from "./scene-framing.mjs";
import { maxMapPolarAngle } from "./camera-limits.mjs";
import { milestoneCameraPose, milestoneDirection, milestoneLabelY, milestonePersonHeight } from "./milestone-camera.mjs";
import { floorOccluders, sightBlocked } from "./milestone-occlusion.mjs";
import { spaceKind } from "./space-kinds";
import { fixtureKind } from "./WebFixtures3D";
import { dimmedRouteFloors, nativeRoutes, routeOverviewFloors } from "./native-routes.mjs";
import { connectorApproaches, connectorEntranceAt, withConnectorApproach } from "./connector-approach";
import { routeHeading } from './plan-heading.mjs';
import { roundFloorStep } from "./rounded-route.mjs";

import { renderLoopForVisibility } from './render-activity.mjs';

const send = (type: string, id?: unknown) =>
  (window as any).WayFloNative?.postMessage(JSON.stringify({ type, id }));
const hidden = new Set<string>();
const routeOrigin = new THREE.Vector2();
const placeDot = (point: { x: number; y: number; z?: number }): [number, number, number] =>
  [point.x, point.z ?? 0, -point.y];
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
      ...space, floorId: model.floorId, geometry: shift(space.geometry, dx, dy),
      anchorX: space.anchorX + dx, anchorY: space.anchorY + dy,
      landing: space.landing?.at ? { ...space.landing, at: move(space.landing.at, dx, dy) } : space.landing,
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

type StepFraming = {
  points: [number, number][];
  direction: [number, number] | null;
};

function NativeCamera({ data, elevation, framing, occluders, waitingOnFloor }: {
  data: any; elevation: number; framing: StepFraming; occluders: ReturnType<typeof floorOccluders>; waitingOnFloor: boolean;
}) {
  const { camera, controls, size, invalidate } = useThree();
  const routeOverview = !data.milestone && data.routeLegs?.length > 0;
  const seenCommands = useRef({ camera: 0, focus: -1 });
  const lastSize = useRef('');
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
    // Keep the focus command pending until the destination floor has an elevation.
    if (waitingOnFloor) {
      animation.current = null;
      return;
    }
    if (data.camera !== seenCommands.current.camera) {
      const offset = camera.position.clone().sub(orbit.target);
      const spherical = new THREE.Spherical().setFromVector3(offset);
      spherical.theta = data.north ? 0 : spherical.theta + THREE.MathUtils.degToRad(data.rotate ?? 0);
      spherical.phi = THREE.MathUtils.clamp(
        spherical.phi - THREE.MathUtils.degToRad(data.tilt ?? 0), 0.05, maxMapPolarAngle);
      camera.position.copy(orbit.target.clone().add(new THREE.Vector3().setFromSpherical(spherical)));
    }
    const viewport = `${size.width}:${size.height}`;
    const recenter = viewport !== lastSize.current || data.fit !== lastFit.current ||
      (data.focus !== seenCommands.current.focus && data.focusedStep === lastStep.current);
    const changedStep = data.focusedStep != null && data.focusedStep !== lastStep.current;
    if (data.focusedStep == null && lastStep.current != null) animation.current = null;
    if (recenter || changedStep) following.current = true;
    lastSize.current = viewport;
    lastFit.current = data.fit;
    lastStep.current = data.focusedStep;
    if (routeOverview) animation.current = null;
    if (!routeOverview && (data.focus !== seenCommands.current.focus || recenter || changedStep) && (data.milestone || data.target) && following.current) {
      const offset = camera.position.clone().sub(orbit.target);
      const point = data.milestone ?? data.target;
      const target = new THREE.Vector3(point[0], elevation + .9, -point[1]);
      if (data.milestone) {
        const forward = orbit.target.clone().sub(camera.position).setY(0).normalize();
        const pose = milestoneCameraPose({
          at: data.milestone,
          elevation,
          points: framing.points,
          direction: framing.direction ?? (forward.lengthSq() > 1e-4 ? [forward.x, -forward.z] : null),
          aspect: size.width / Math.max(1, size.height),
          fov: (camera as THREE.PerspectiveCamera).fov ?? 42,
          blocked: occluders.length ? (eye, point) => sightBlocked(occluders, elevation, eye, point) : undefined,
        });
        target.copy(pose.target);
        offset.copy(pose.offset);
      } else if (data.focusBearing != null) {
        const bearing = THREE.MathUtils.degToRad(data.focusBearing);
        offset.set(-Math.sin(bearing) * 18, 16, Math.cos(bearing) * 18);
      } else {
        offset.setLength(Math.min(offset.length(), 32));
      }
      const from = new THREE.Spherical().setFromVector3(camera.position.clone().sub(orbit.target));
      const to = new THREE.Spherical().setFromVector3(offset);
      to.theta = from.theta + Math.atan2(Math.sin(to.theta-from.theta), Math.cos(to.theta-from.theta));
      animation.current = {
        from, to, target, startTarget: orbit.target.clone(), started: performance.now(),
        duration: data.milestone ? 480 : 280,
      };
    }
    seenCommands.current.camera = data.camera;
    seenCommands.current.focus = data.focus;
    orbit.update();
    invalidate();
  }, [data.camera, data.focus, data.fit, data.focusedStep, framing, occluders, routeOverview, waitingOnFloor, camera, controls, invalidate, elevation, size.width, size.height]);
  useFrame(() => {
    const move = animation.current;
    const orbit = controls as any;
    if (!move || !orbit) return;
    const t = Math.min((performance.now()-move.started)/move.duration,1);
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
  }, -1);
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

let renderingEnabled = true;
function setRenderingEnabled(enabled: boolean) {
  renderingEnabled = enabled;
  // Keep the DOM layout/camera, but stop Chromium compositing the covered scene.
  document.getElementById('root')!.style.visibility = enabled ? 'visible' : 'hidden';
  window.dispatchEvent(new Event('wayflo-render-activity'));
}

function CanvasHealth() {
  const setFrameloop = useThree((state) => state.setFrameloop);
  const invalidate = useThree((state) => state.invalidate);
  const frameloop = useThree((state) => state.frameloop);
  useEffect(() => {
    const apply = () => {
      const next = renderLoopForVisibility(renderingEnabled, frameloop);
      if (next !== frameloop) {
        setFrameloop(next);
        if (renderingEnabled) invalidate();
      }
    };
    // Canvas can reapply its props after asynchronous geometry/logo updates.
    apply();
    window.addEventListener('wayflo-render-activity', apply);
    return () => window.removeEventListener('wayflo-render-activity', apply);
  }, [setFrameloop, invalidate, frameloop]);
  const canvas = useThree((state) => state.gl.domElement);
  useEffect(() => {
    // The native map still has the route and can display it if WebGL drops.
    const lost = () => (window as any).WayFloNative?.postMessage(JSON.stringify({
      type: "error", reason: "webgl-context-lost",
    }));
    canvas.addEventListener("webglcontextlost", lost);
    return () => canvas.removeEventListener("webglcontextlost", lost);
  }, [canvas]);
  return null;
}

function App() {
  const [data, setData] = useState<any>(null);
  useEffect(() => {
    update = (next) => setData((previous: any) => ({
      ...next,
      models: next.models ?? previous?.models,
    }));
    send(supportsWebGL() ? "ready" : "error");
  }, []);
  const rawModels = data?.models;
  const models = useMemo(() => modelsOf(rawModels ?? []), [rawModels]);
  const spaceColors = useMemo(() => Object.fromEntries(models.flatMap((model) => model.spaces
    .filter((space: any) => /^#[0-9a-f]{6}$/i.test(space.poiColor ?? ''))
    .map((space: any) => [space.spaceId, space.poiColor]))), [models]);
  const routeKey = JSON.stringify(data?.routes ?? []);
  const eventKey = JSON.stringify(data?.events ?? []);
  const events = useMemo(() => JSON.parse(eventKey), [eventKey]);
  const blockKey = JSON.stringify(data?.blocks ?? []);
  const blocks = useMemo(() => JSON.parse(blockKey), [blockKey]);
  const blockedAreaKey = JSON.stringify(data?.routeBlockedAreas ?? []);
  const routeBlockedAreas = useMemo(() => JSON.parse(blockedAreaKey), [blockedAreaKey]);
  const routeLegKey = JSON.stringify(data?.routeLegs ?? []);
  const routeLegs = useMemo(() => JSON.parse(routeLegKey), [routeLegKey]);
  const transferKey = JSON.stringify(data?.transitions ?? []);
  const elevatorStopKey = JSON.stringify(data?.elevatorStops ?? []);
  const approaches = useMemo(() => connectorApproaches(models, routeLegs, JSON.parse(transferKey), JSON.parse(elevatorStopKey)),
    [models, routeLegs, transferKey, elevatorStopKey]);
  const routes = useMemo(() => {
    const features = JSON.parse(routeKey);
    return nativeRoutes(data?.selectedFloorId, features, routeLegs);
  }, [routeKey, data?.selectedFloorId, routeLegs, data?.focusedStep]);
  const milestone = data?.milestone as [number, number] | undefined;
  const selectedFloorId = data?.selectedFloorId;
  const verticalStep = data?.verticalStep;
  const [mx, my] = milestone ?? [];
  const framing = useMemo<StepFraming>(() => {
    const segment = JSON.parse(routeKey).find((feature: any) => feature.kind === "step")?.points ?? [];
    const at: [number, number] | undefined = mx == null || my == null ? undefined : [mx, my];
    const entrance = verticalStep ? connectorEntranceAt(at, selectedFloorId, approaches) : undefined;
    const points = verticalStep
      ? at && entrance ? [at, entrance] : []
      : withConnectorApproach(segment, selectedFloorId, approaches);
    const direction = mx == null || my == null
      ? null
      : milestoneDirection([mx, my], points, routeLegs, selectedFloorId);
    return { points, direction };
  }, [routeKey, routeLegs, selectedFloorId, verticalStep, approaches, mx, my]);
  const occluderFloor = models.find((m) => m.floorId === selectedFloorId);
  // Same rooms WebBuildingView3D caps with a roof (event kiosks aside).
  const occluders = useMemo(() => floorOccluders(occluderFloor, (occluderFloor?.spaces ?? []).filter((space: any) =>
    spaceKind(space) === "room" && !fixtureKind(space) && !space.kioskId && space.amenityKind !== "ATM")), [occluderFloor]);
  const spread = BUILDING_SPREAD;
  const elevation = (occluderFloor?.elevation ?? 0) * spread;
  const drawnLines = useMemo(() => {
    if (!occluderFloor) return [];
    return (routes[occluderFloor.floorId] ?? []).map(line => withConnectorApproach(line, occluderFloor.floorId, approaches));
  }, [routes, occluderFloor, approaches]);
  const guiding = data?.focusedStep != null && milestone != null;
  const dotLines = useMemo(() => {
    if (!guiding || data?.lastStep || !occluderFloor || framing.points.length < 2) return [];
    const line = roundFloorStep(framing.points, drawnLines, occluderFloor);
    return [line.map(([x, y]) => ({ x, y, z: elevation + 0.97 }))];
  }, [guiding, data?.lastStep, occluderFloor, framing.points, drawnLines, elevation]);
  if (!data || !models.length) return null;
  const activeFloor = occluderFloor;
  if (data.viewMode === '2d') return <NativePlan data={data} models={models} routes={routes} colors={spaceColors} />;
  const overview = !data.selectedFloorId && data.focusedStep == null;
  const hiddenFloors = new Set<string>(hidden);
  let dimmedFloors: Set<string> | undefined;
  if (overview) {
    const routeFloors = routeOverviewFloors(routeLegs, data.transitions);
    if (routeFloors.size > 1 || routeLegs.some((leg: { floorId: string }) => !routeFloors.has(leg.floorId))) {
      dimmedFloors = dimmedRouteFloors(models, routeFloors, routeLegs);
      for (const model of models) {
        if (!routeFloors.has(model.floorId) && !dimmedFloors.has(model.floorId)) hiddenFloors.add(model.floorId);
      }
    }
  }
  return <SafeScene>
    <BuildingView3D models={models} selectedFloorId={data.selectedFloorId} hidden={hiddenFloors} dimmedFloors={dimmedFloors}
      fullGraphics={data.fullGraphics === true}
      selectedSpaceId={data.selectedSpaceId} onlySelected={data.onlySelected}
      spaceColors={spaceColors}
      followingMilestone={guiding}
      routeEndpoints={data.routeEndpoints}
      labelFocus={data.milestone ?? routes[data.selectedFloorId]?.[0]?.[0]}
      events={events}
      blocks={blocks}
      routeBlockedAreas={routeBlockedAreas}
      onSelectEvents={(ids) => send("events", ids)}
      dragMode={data.dragMode ?? 'rotate'}
      spread={spread} rides={data.rides ?? []}
      viewMode={data.viewMode ?? '3d'}
      orderedRouteLegs={data.selectedFloorId || data.focusedStep != null ? undefined : routeLegs}
      routeTransitions={data.transitions}
      chrome={false} command={{ action: "fit", nonce: data.fit }}
      onSelectSpace={(id) => send("space", id)}
      onSelectFloor={(id) => send("floor", id)}
      onPickOnFloor={(floor, version, space) => space ? send("space", space) : send("floor", floor)}
      routes={activeFloor && approaches.length ? { ...routes, [activeFloor.floorId]: drawnLines } : routes}>
      <UtilityPins data={data} models={models} spread={spread} onPick={(id: string) => send('utility', id)} />
      <CanvasHealth />
      <NativeCamera data={data} elevation={elevation} framing={framing} occluders={occluders}
        waitingOnFloor={guiding && !activeFloor} />
      {dotLines.length > 0 && <RouteTrail key={`${selectedFloorId}:${data.focusedStep}`} lines={dotLines}
        offset={routeOrigin} place={placeDot} size={0.18} loops={3} dotOnly />}
      {milestone && data.focusedStep != null && activeFloor && (
        <group position={[milestone[0], elevation + 0.03, -milestone[1]]}>
          <RoutePerson position={[0, 0, 0]} angle={framing.direction
            ? Math.atan2(framing.direction[1], framing.direction[0]) + Math.PI / 2
            : 0} height={milestonePersonHeight} occluded={false}
            showDirection={!data.lastStep && framing.direction != null} />
          <Label3D text={`Mốc ${data.focusedStep + 1}`} position={[0, milestoneLabelY, 0]}
            height={0.44} background="#1664FF" color="#ffffff" occluded={false} />
        </group>
      )}
      <RoutePins data={data} models={models} spread={spread} />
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
  const active = (data.routes ?? []).find((r: any) => r.kind === 'step');
  if (data.focusedStep != null && active?.points?.length) {
    pins.push({floorId:data.selectedFloorId, point:active.points[0], color:'#1664FF',
      text:'●', label:'Bạn đang ở đây'});
  }
  return pins;
}

function RoutePins({ data, models, spread }: any) {
  const guiding = data.focusedStep != null;
  return <>{routePins(data).filter(pin =>
    (!data.selectedFloorId || pin.floorId === data.selectedFloorId) &&
    !guiding
  ).map(pin => {
    const model = models.find((m: any) => m.floorId === pin.floorId);
    if (!model) return null;
    if (pin.text === 'A') return <group key={pin.text}>
      <RoutePerson position={[pin.point[0], model.elevation*spread, -pin.point[1]]}
        angle={routePersonAngle(data.routeLegs?.[0]?.points)} height={1.75} />
      <RouteEndpointMarker pin={pin} elevation={model.elevation * spread} />
    </group>;
    return <RouteEndpointMarker key={pin.text} pin={pin} elevation={model.elevation * spread} />;
  })}</>;
}

function RouteEndpointMarker({ pin, elevation }: {
  pin: { point: [number, number]; text: string; label: string; color: string };
  elevation: number;
}) {
  return <group position={[pin.point[0], elevation + 1.2, -pin.point[1]]}>
      <mesh renderOrder={1010}><sphereGeometry args={[.65,12,12]} /><meshBasicMaterial color={pin.color} depthTest={false} /></mesh>
      <Label3D text={`${pin.text} · ${pin.label}`} position={[0,2,0]} height={1.7} background={pin.color} color="#ffffff" />
  </group>;
}

function NativePlan({ data, models, routes, colors }: any) {
  const poiImages = usePoiLogos();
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
  const utilityPins = (data.utilityPins ?? []).filter((p: any) => p.floorId === model.floorId)
    .map((p: any, index: number) => ({...p, icon: data.utilityIcons?.[p.kind], text: String(index + 1),
      color: p.id === data.selectedUtilityId ? data.utilityActiveColor : data.utilityColor}));
  return <FloorPlanView key={model.floorId} ref={plan} bounds={model.bounds}
    onManual={() => { following.current = false; }}
    structure={model.structure} spaces={model.spaces} label={`Mặt bằng tầng ${model.label}`}
    selectedSpaceId={data.selectedSpaceId} onSelectSpace={id => send('space',id)}
    spaceColors={colors} poiImages={poiImages} route={routes[model.floorId]} pins={[...pins, ...utilityPins]} onSelectPin={id => send('utility', id)}
    activeRoute={(data.routes ?? []).find((r: any) => r.kind === 'step')?.points} />;
}

(window as any).WayFloMap = {
  setState: (data: any) => update?.(data),
  addPoiLogos,
  setRenderingEnabled,
  isRenderingEnabled: () => renderingEnabled,
  dispose: () => root.unmount(),
};
window.addEventListener("error", () => send("error"));
root.render(<App />);
