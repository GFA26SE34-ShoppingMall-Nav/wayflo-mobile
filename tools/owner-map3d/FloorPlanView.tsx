"use client";

import { useImperativeHandle, useMemo, useState, type KeyboardEvent, type MouseEvent, type Ref } from "react";

import type { Bounds, Space, Structure } from "@/lib/api/floor-maps";
import { geometryBounds, geometryPath, viewAround, viewBox } from "./geometry";
import PlanGrid from "./PlanGrid";
import { planPaint } from "./plan-paint";
import { spaceKind, spaceTitle, spaceTypeLabel } from "./space-kinds";
import { isConnector } from "./stack";
import { useViewport } from "./useViewport";
import { isMapKiosk, kioskIcon, type MapKioskSpace } from './map-kiosks';

export type PlanLayers = { rooms: boolean; walls: boolean; doors: boolean; columns: boolean; pois: boolean; labels: boolean };
export const allLayers: PlanLayers = { rooms: true, walls: true, doors: true, columns: true, pois: true, labels: true };

/** Điều khiển từ ngoài: bay tới một phòng, vừa khung hình. */
export type PlanHandle = { focusSpace: (spaceId: string) => void; focusPoint: (x: number, y: number, heading?: number) => void; fit: () => void; zoomIn: () => void; zoomOut: () => void };

export type PlanGhost = { structure: Structure | null; spaces: Space[]; floorNumber: string };

type FloorPlanViewProps = {
  bounds: Bounds;
  structure: Structure | null;
  spaces: Space[];
  selectedSpaceId?: string | null;
  onSelectSpace?: (spaceId: string | null) => void;
  layers?: PlanLayers;
  label: string;
  ghost?: PlanGhost | null;
  /** Lộ trình thử tìm đường trên tầng này: các nét gãy theo toạ độ của mặt bằng (mét, y hướng bắc). */
  route?: [number, number][][];
  activeRoute?: [number, number][];
  /** Mốc đánh dấu trên mặt bằng (điểm đi A, điểm đến B khi thử tìm đường). */
  onSelectPin?: (id: string) => void;
  pins?: { id?: string; icon?: string; x: number; y: number; color: string; text: string; label?: string }[];
  spaceColors?: Record<string, string>;
  poiImages?: Record<string, string>;
  ref?: Ref<PlanHandle>;
  onManual?: () => void;
};

// Mặt bằng 2D vẽ bằng SVG từ GeoJSON của backend (mét, y hướng lên: lật y trong geometry.ts).
export default function FloorPlanView({ bounds, structure, spaces, selectedSpaceId = null, onSelectSpace, layers = allLayers, label, ghost = null, route, activeRoute, pins, onSelectPin, spaceColors, poiImages, ref, onManual }: FloorPlanViewProps) {
  const viewport = useViewport(bounds, onManual);
  const { view, home, size, frame, svg, flyTo, zoom, unit, scale, barMetres } = viewport;
  const [hovered, setHovered] = useState<string | null>(null);
  const showPoiNames = view.width < home.width * .65;
  const visiblePois: { space: Space; name: string; image?: string; width: number }[] = [];
  const occupied: { x: number; y: number; halfWidth: number }[] = [];
  const angle = viewport.rotation;
  const cos = Math.cos(angle), sin = Math.sin(angle);
  const centerX = view.x + view.width / 2, centerY = view.y + view.height / 2;
  const orderedSpaces = layers.pois
    ? [...spaces].sort((a, b) => Number(b.spaceId === selectedSpaceId) - Number(a.spaceId === selectedSpaceId) ||
        Number(Boolean(b.poiId && poiImages?.[b.poiId])) - Number(Boolean(a.poiId && poiImages?.[a.poiId])))
    : [];
  for (const space of orderedSpaces) {
    const kiosk = isMapKiosk(space as Space & MapKioskSpace);
    if (!kiosk && (!space.poiId || !space.poiName)) continue;
    const name = kiosk ? (space as Space & MapKioskSpace).kioskName! : space.poiName!;
    const selected = space.spaceId === selectedSpaceId;
    const image = kiosk ? kioskIcon : poiImages?.[space.poiId!];
    if (!selected && !showPoiNames && !image) continue;
    const dx = space.anchorX - centerX, dy = -space.anchorY - centerY;
    const x = centerX + dx * cos - dy * sin, y = centerY + dx * sin + dy * cos;
    if (x < view.x || x > view.x + view.width || y < view.y || y > view.y + view.height) continue;
    const width = Math.min(160, 43 + Array.from(name).length * 7);
    const halfWidth = width * unit / 2;
    if (!kiosk && occupied.some((other) => Math.abs(x - other.x) < halfWidth + other.halfWidth + 4 * unit &&
      Math.abs(y - other.y) < 28 * unit)) continue;
    occupied.push({ x, y, halfWidth });
    visiblePois.push({ space, name, image, width });
  }

  useImperativeHandle(
    ref,
    () => ({
      focusSpace(spaceId) {
        const space = spaces.find((item) => item.spaceId === spaceId);
        const box = space ? geometryBounds(space.geometry) : null;
        if (box) flyTo(viewAround(box, size.width > 0 && size.height > 0 ? size.width / size.height : 1.6, home.width * 0.12));
      },
      fit: () => flyTo(home, 0),
      focusPoint: (x, y, heading) => flyTo({ x: x-home.width*.15, y: -y-home.height*.15, width: home.width*.3, height: home.height*.3 }, heading),
      zoomIn: () => zoom(0.7),
      zoomOut: () => zoom(1 / 0.7),
    }),
    [spaces, size, home, flyTo, zoom],
  );

  function select(event: MouseEvent<SVGElement>, spaceId: string | null) {
    event.stopPropagation();
    if (viewport.takeDrag()) return;
    onSelectSpace?.(spaceId);
  }

  function onKeyDown(event: KeyboardEvent<SVGSVGElement>) {
    viewport.navigate(event);
  }

  const paths = useMemo(() => spaces.map((space) => geometryPath(space.geometry)), [spaces]);
  const solidsPath = useMemo(() => (structure?.solids.features ?? []).map((feature) => geometryPath(feature.geometry)).join(""), [structure]);
  const wallLines = useMemo(() => (structure?.walls?.features ?? []).map((feature) => geometryPath(feature.geometry)).join(""), [structure]);
  const columnsPath = useMemo(() => (structure?.columns.features ?? []).map((feature) => geometryPath(feature.geometry)).join(""), [structure]);
  const doorsPath = useMemo(() => (structure?.openings.features ?? []).map((feature) => geometryPath(feature.geometry)).join(""), [structure]);

  const ghostWalls = useMemo(() => (ghost?.structure?.solids.features ?? []).map((feature) => geometryPath(feature.geometry)).join(""), [ghost]);
  const ghostConnectors = useMemo(() => (ghost?.spaces ?? []).filter(isConnector).map((space) => geometryPath(space.geometry)), [ghost]);

  const hover = hovered ? (spaces.find((space) => space.spaceId === hovered) ?? null) : null;
  const selectedIndex = spaces.findIndex((space) => space.spaceId === selectedSpaceId);

  return (
    <div ref={frame} style={{position:"relative", width:"100%", height:"100%", overflow:"hidden"}}>
      <svg
        ref={svg}
        style={{width:"100%",height:"100%",touchAction:"none",display:"block"}}
        role="img"
        aria-label={label}
        tabIndex={0}
        viewBox={viewBox(view)}
        preserveAspectRatio="xMidYMid meet"
        className="relative size-full cursor-grab touch-none select-none outline-none focus-visible:ring-2 focus-visible:ring-brand-600 focus-visible:ring-inset active:cursor-grabbing"
        onPointerDown={(event) => viewport.onPointerDown(event)}
        onPointerMove={viewport.onPointerMove}
        onPointerUp={viewport.onPointerUp}
        onPointerLeave={(event) => {
          viewport.onPointerUp(event);
          setHovered(null);
        }}
        onPointerCancel={viewport.onPointerUp}
        onKeyDown={onKeyDown}
        onClick={(event) => select(event, null)}
      >
        <style>{`text { transform-box: fill-box; transform-origin: center; transform: rotate(var(--plan-counter-angle, 0rad)); }`}</style>
        {/* Lưới theo mét, đi theo bản vẽ khi kéo / phóng to. */}
        <g data-plan-camera="true" transform={`rotate(${viewport.rotation * 180 / Math.PI} ${view.x + view.width/2} ${view.y + view.height/2})`}>
        <PlanGrid view={view} />
        {ghost && (
          <g data-ghost={ghost.floorNumber} className="pointer-events-none" style={{ color: "var(--info)" }}>
            {ghostWalls && <path d={ghostWalls} fillRule="evenodd" fill="currentColor" opacity={0.28} />}
            {ghostConnectors.map((d, index) => (
              <path key={index} d={d} fillRule="evenodd" fill="currentColor" fillOpacity={0.12} stroke="currentColor" strokeWidth={1.6} strokeDasharray="5 3" vectorEffect="non-scaling-stroke" />
            ))}
          </g>
        )}

        {layers.rooms &&
          spaces.map((space, index) => {
            const kind = spaceKind(space);
            const hasPoi = Boolean(space.poiId);
            const { fill, stroke } = planPaint(kind, hasPoi, spaceColors?.[space.spaceId]);
            return (
              <path
                key={space.spaceId}
                data-space-id={space.spaceId}
                d={paths[index]}
                fillRule="evenodd"
                strokeWidth={hasPoi ? 1.4 : 1}
                vectorEffect="non-scaling-stroke"
                onClick={(event) => select(event, space.spaceId)}
                onPointerEnter={() => setHovered(space.spaceId)}
                onPointerLeave={() => setHovered((current) => (current === space.spaceId ? null : current))}
                className="cursor-pointer hover:brightness-110 transition-all"
                style={{ fill, stroke }}
              />
            );
          })}

        {layers.rooms && selectedIndex >= 0 && (
          <path
            d={paths[selectedIndex]}
            fillRule="evenodd"
            strokeWidth={3}
            vectorEffect="non-scaling-stroke"
            className="pointer-events-none"
            style={{ fill: "rgb(37 99 235 / 0.22)", stroke: "var(--wf-action)" }}
          />
        )}

        {layers.walls && solidsPath && <path d={solidsPath} fillRule="evenodd" className="pointer-events-none" style={{ fill: "var(--wall)" }} />}
        {layers.walls && !solidsPath && wallLines && (
          <path d={wallLines} fill="none" strokeWidth={2} vectorEffect="non-scaling-stroke" className="pointer-events-none" style={{ stroke: "var(--wall)" }} />
        )}
        {layers.columns && columnsPath && <path d={columnsPath} fillRule="evenodd" className="pointer-events-none" style={{ fill: "var(--stroke-other)" }} />}
        {layers.doors && doorsPath && (
          <path d={doorsPath} fill="none" strokeWidth={3} strokeLinecap="round" vectorEffect="non-scaling-stroke" className="pointer-events-none" style={{ stroke: "var(--warning)" }} />
        )}

        {route && route.length > 0 && (
          <g aria-label="Lộ trình tìm đường" className="pointer-events-none">
            {route.map((line, index) => {
              const d = `M${line.map(([x, y]) => `${x} ${-y}`).join("L")}`;
              return (
                <g key={index}>
                  <path d={d} fill="none" stroke="#fff" strokeWidth={7} strokeLinecap="round" strokeLinejoin="round" vectorEffect="non-scaling-stroke" />
                  <path d={d} fill="none" stroke="#1664FF" strokeWidth={3.5} strokeLinecap="round" strokeLinejoin="round" vectorEffect="non-scaling-stroke" />
                  {/* Nét đứt trắng chạy dọc đường đi cho thấy hướng đi từ điểm đầu tới điểm cuối. */}
                </g>
              );
            })}
          </g>
        )}

        {activeRoute && activeRoute.length > 1 && <path
          d={`M${activeRoute.map(([x,y]) => `${x} ${-y}`).join('L')}`}
          fill="none" stroke="#083dbd" strokeWidth={6} strokeLinecap="round"
          strokeLinejoin="round" vectorEffect="non-scaling-stroke"
          className="pointer-events-none" />}
        {pins?.map((pin) => (
          <g key={pin.id ?? pin.text} className={pin.id ? 'cursor-pointer' : 'pointer-events-none'}
            onPointerDown={pin.id ? e => e.stopPropagation() : undefined}
            onPointerUp={pin.id ? e => e.stopPropagation() : undefined}
            onClick={pin.id ? e => { e.stopPropagation(); onSelectPin?.(pin.id!); } : undefined}
            transform={`translate(${pin.x} ${-pin.y})`}>
            <circle r={pin.icon ? unit*20 : view.width * 0.014} fill={pin.icon ? '#fff' : pin.color}
              stroke={pin.icon ? pin.color : '#fff'} strokeWidth={2} vectorEffect="non-scaling-stroke" />
            {pin.icon ? <image href={pin.icon} x={-unit*16} y={-unit*16} width={unit*32} height={unit*32}
              pointerEvents="none" /> : <text textAnchor="middle" dominantBaseline="central" fontSize={view.width * 0.016} fontWeight={700} fill="#fff">
              {pin.text}
            </text>}
            {pin.label && <text y={-view.width*.025} textAnchor="middle"
              fontSize={unit*15} fontWeight={700} fill={pin.color}
              stroke="#ffffff" strokeWidth={unit*4} paintOrder="stroke">
              {pin.label}
            </text>}
          </g>
        ))}

        {layers.labels &&
          spaces
            .filter((space) => !space.poiId && Boolean(space.name) && (space.areaM2 ?? 0) > 0 && Math.sqrt(space.areaM2 ?? 0) > view.width * 0.05 && spaceKind(space) !== "other")
            .map((space) => (
              <text
                key={space.spaceId}
                x={space.anchorX}
                y={-space.anchorY}
                fontSize={unit * 15}
                textAnchor="middle"
                dominantBaseline="middle"
                strokeWidth={unit * 3.5}
                strokeLinejoin="round"
                paintOrder="stroke"
                className="pointer-events-none font-medium"
                style={{ fill: "var(--fg2)", stroke: "var(--plan-bg)" }}
              >
                {spaceTitle(space)}
              </text>
            ))}

        {visiblePois.map(({ space, name, image, width }) => (
          <g key={space.spaceId} data-poi-of={space.spaceId}
            opacity={space.poiDeleted ? .45 : 1}
            pointerEvents={isMapKiosk(space as Space & MapKioskSpace) ? 'auto' : 'none'}
            onClick={event => select(event, space.spaceId)}
            transform={`translate(${space.anchorX} ${-space.anchorY}) rotate(${-angle * 180 / Math.PI}) scale(${unit})`}>
            <foreignObject x={-width / 2} y={-12.5} width={width} height={25}>
              <div className={space.spaceId === selectedSpaceId ? "wayflo-poi-label selected" : "wayflo-poi-label"}
                style={{ width: "100%" }}>
                <span className="wayflo-poi-badge" style={image ? undefined : { backgroundColor: spaceColors?.[space.spaceId] ?? "#e2ebf9" }}>
                  {image ? <img src={image} alt="" /> : (
                    (name.match(/[\p{L}\p{N}]+/gu) ?? []).slice(0, 2)
                      .map(word => Array.from(word)[0]).join("").toLocaleUpperCase("vi") || "•"
                  )}
                </span>
                <span className="wayflo-poi-name">{name}</span>
              </div>
            </foreignObject>
          </g>
        ))}
        </g>
      </svg>

    </div>
  );
}

