import React, { useEffect, useMemo, useState } from "react";
import { createRoot } from "react-dom/client";
import { useThree } from "@react-three/fiber";
import { Line } from "@react-three/drei";
import * as THREE from "three";
import BuildingView3D from "./BuildingView3D";
import { supportsWebGL } from "./webgl";
import { mobileFloorSpread } from "./scene-framing.mjs";
import { nativeRoutes } from "./native-routes.mjs";

const send = (type: string, id?: string | null) =>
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
        solids: features(model.structure.solids), columns: features(model.structure.columns) },
    };
  });
}

const seenCommands = { camera: 0, focus: 0 };
function NativeCamera({ data, elevation }: { data: any; elevation: number }) {
  const { camera, controls, invalidate } = useThree();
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
    if (data.focus !== seenCommands.focus && data.target) {
      const offset = camera.position.clone().sub(orbit.target);
      const target = new THREE.Vector3(data.target[0], elevation + .5, -data.target[1]);
      offset.setLength(Math.min(offset.length(), 40));
      orbit.target.copy(target);
      camera.position.copy(target.clone().add(offset));
    }
    seenCommands.camera = data.camera;
    seenCommands.focus = data.focus;
    orbit.update();
    invalidate();
  }, [data.camera, data.focus, camera, controls, invalidate, elevation]);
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
  const routes = useMemo(() => {
    return nativeRoutes(data?.selectedFloorId, JSON.parse(routeKey), data?.routeLegs);
  }, [routeKey, data?.selectedFloorId, data?.routeLegs]);
  if (!data || !models.length) return null;
  const spread = mobileFloorSpread(models);
  const elevation = (models.find((m) => m.floorId === data.selectedFloorId)?.elevation ?? 0) * spread;
  const step = (data.routes ?? []).find((r: any) => r.kind === "step");
  return <SafeScene>
    <BuildingView3D models={models} selectedFloorId={data.selectedFloorId} hidden={hidden}
      selectedSpaceId={data.selectedSpaceId} onlySelected={data.onlySelected}
      spaceColors={spaceColors}
      dragMode={data.dragMode ?? 'rotate'}
      spread={spread} rides={data.rides ?? []}
      viewMode={data.viewMode ?? '3d'}
      orderedRouteLegs={data.selectedFloorId ? undefined : (data.routeLegs ?? [])}
      chrome={false} command={{ action: "fit", nonce: data.fit }}
      onSelectSpace={(id) => send("space", id)}
      onSelectFloor={(id) => send("floor", id)}
      onPickOnFloor={(floor, version, space) => space ? send("space", space) : send("floor", floor)}
      routes={routes}>
      <NativeCamera data={data} elevation={elevation} />
      {step?.points.length > 1 && <Line
        points={step.points.map(([x, y]: number[]) => [x, elevation + .95, -y])}
        color="#123e8c" lineWidth={5} depthTest={false} renderOrder={1001} />}
    </BuildingView3D>
  </SafeScene>;
}

(window as any).WayFloMap = {
  setState: (data: any) => update?.(data),
  dispose: () => root.unmount(),
};
window.addEventListener("error", () => send("error"));
root.render(<App />);
