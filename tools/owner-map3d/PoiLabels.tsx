"use client";

import { useFrame, useThree } from "@react-three/fiber";
import { useLayoutEffect, useMemo, useRef, useSyncExternalStore } from "react";
import * as THREE from "three";
import { labelBudget, canShowLabel } from "./label-layout.mjs";

export type PoiLabel = {
  id: string;
  text: string;
  /** Vị trí trong nhóm cha (toạ độ mặt bằng, z hướng lên). */
  position: [number, number, number];
  /** Nhãn ưu tiên cao hơn được giữ lại khi hai nhãn đè nhau (ví dụ diện tích phòng). */
  priority: number;
  /** Màu danh mục cho huy hiệu dự phòng. */
  dot?: string;
  poiId?: string;
  iconUrl?: string;
  routeEndpoint?: boolean;
};

const TALL = 25;
const GAP = 6;
let poiLogos: Record<string, string> = {};
const logoListeners = new Set<() => void>();

export function addPoiLogos(logos: Record<string, string>) {
  if (Object.keys(logos).every(id => poiLogos[id] === logos[id])) return;
  poiLogos = { ...poiLogos, ...logos };
  logoListeners.forEach(listener => listener());
}

function subscribeToLogos(listener: () => void) {
  logoListeners.add(listener);
  return () => { logoListeners.delete(listener); };
}

const currentLogos = () => poiLogos;

export function usePoiLogos() {
  return useSyncExternalStore(subscribeToLogos, currentLogos);
}

export default function PoiLabels({ labels, selectedId, dot, guiding = false, focus }: {
  labels: PoiLabel[]; selectedId: string | null; dot: string; guiding?: boolean;
  focus?: [number, number];
}) {
  const { camera, size, gl, invalidate } = useThree();
  const logos = usePoiLogos();
  const anchorGroup = useRef<THREE.Group>(null);
  const nodes = useRef<{ point: THREE.Vector3; element: HTMLElement; width: number; selected: boolean }[]>([]);
  const projected = useMemo(() => new THREE.Vector3(), []);
  const labelKey = JSON.stringify(labels);
  const [focusX, focusY] = focus ?? [];

  useLayoutEffect(() => {
    const viewport = gl.domElement.closest(".canvas-unzoom");
    if (!viewport) return;
    const layer = document.createElement("div");
    layer.className = "wayflo-poi-label-layer";
    layer.setAttribute("aria-hidden", "true");
    viewport.append(layer);

    const isPriority = (label: PoiLabel) => label.routeEndpoint === true || label.id === selectedId;
    const distance = (label: PoiLabel) => focusX != null && focusY != null
      ? (label.position[0] - focusX) ** 2 + (label.position[1] - focusY) ** 2
      : 0;
    nodes.current = (JSON.parse(labelKey) as PoiLabel[])
      .sort((a, b) => Number(isPriority(b)) - Number(isPriority(a)) ||
        distance(a) - distance(b) || b.priority - a.priority)
      .map(label => {
        const element = document.createElement("div");
        const selected = isPriority(label);
        element.className = selected ? "wayflo-poi-label selected" : "wayflo-poi-label";
        element.style.visibility = "hidden";
        const badge = document.createElement("span");
        badge.className = "wayflo-poi-badge";
        badge.style.backgroundColor = label.dot ?? dot;
        badge.textContent = (label.text.match(/[\p{L}\p{N}]+/gu) ?? [])
          .slice(0, 2).map(word => Array.from(word)[0]).join("").toLocaleUpperCase("vi") || "•";
        const logo = label.iconUrl ?? (label.poiId && logos[label.poiId]);
        if (logo) {
          const image = document.createElement("img");
          image.alt = "";
          image.onload = () => badge.replaceChildren(image);
          image.src = logo;
        }
        const text = document.createElement("span");
        text.className = "wayflo-poi-name";
        text.textContent = label.text;
        element.append(badge, text);
        layer.append(element);
        return { element, point: new THREE.Vector3(...label.position), selected, width: 0 };
      });
    for (const node of nodes.current) node.width = node.element.offsetWidth;
    invalidate();

    return () => {
      nodes.current = [];
      layer.remove();
    };
  }, [gl, labelKey, selectedId, dot, logos, invalidate, focusX, focusY]);

  useFrame(() => {
    const group = anchorGroup.current;
    if (!group) return;
    group.updateWorldMatrix(true, false);
    camera.updateMatrixWorld();
    const kept: [number, number, number, number][] = [];
    const limit = labelBudget(size.width, size.height);

    for (const node of nodes.current) {
      projected.copy(node.point).applyMatrix4(group.matrixWorld).project(camera);
      const x = (projected.x * .5 + .5) * size.width;
      const y = (.5 - projected.y * .5) * size.height;
      const half = node.width / 2 + GAP;
      const anchorVisible = projected.z >= -1 && projected.z <= 1 &&
        x >= 0 && x <= size.width && y >= 0 && y <= size.height;
      // At navigation zoom, keep edge labels readable inside the viewport.
      const left = guiding ? Math.max(half + 10, Math.min(x, size.width - half - 10)) : x;
      const bottom = guiding ? Math.max(TALL + GAP + 16, Math.min(y, size.height - GAP - 16)) : y;
      const box: [number, number, number, number] = [left - half, bottom - TALL - GAP, left + half, bottom + GAP];
      const visible = anchorVisible && canShowLabel(box, kept, size.width, size.height, limit, node.selected);
      const visibility = visible ? "visible" : "hidden";
      if (node.element.style.visibility !== visibility) node.element.style.visibility = visibility;
      if (visible) {
        const transform = `translate3d(${Math.round(left - node.width / 2)}px, ${Math.round(bottom - TALL)}px, 0)`;
        if (node.element.style.transform !== transform) node.element.style.transform = transform;
        kept.push(box);
      }
    }
  });

  return <group ref={anchorGroup} />;
}
