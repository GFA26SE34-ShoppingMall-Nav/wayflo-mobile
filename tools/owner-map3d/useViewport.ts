"use client";

import { useCallback, useEffect, useRef, useState, type KeyboardEvent, type PointerEvent } from "react";
import type { Bounds, Point } from "@/lib/api/floor-maps";
import { niceLength, panView, viewOfBounds, zoomView, type View } from "./geometry";
import { angleDelta, unrotate } from './plan-heading.mjs';
import { frameBatcher } from './frame-batcher.mjs';

export const MIN_ZOOM = 1 / 80;
export const MAX_ZOOM = 4;
const DRAG_THRESHOLD = 4;

export function zoomedView(current: View, home: View, factor: number, fx: number, fy: number): View {
  const width = Math.min(Math.max(current.width * factor, home.width * MIN_ZOOM), home.width * MAX_ZOOM);
  return zoomView(current, width / current.width, fx, fy);
}

const ease = (t: number) => 1 - (1 - t) ** 3;
const lerp = (a: number, b: number, t: number) => a + (b - a) * t;

type Gesture = { kind: "pan"; x: number; y: number; view: View; moved: boolean } | { kind: "pinch"; distance: number; view: View; angle: number; rotation: number; x: number; y: number } | null;

export function useViewport(bounds: Bounds, onManual?: () => void) {
  const [rotation, commitRotation] = useState(0);
  const rotationRef = useRef(0);
  const [home] = useState<View>(() => viewOfBounds(bounds, 0.14));
  const [view, commitView] = useState<View>(home);
  const [size, setSize] = useState({ width: 0, height: 0 });
  const frame = useRef<HTMLDivElement>(null);
  const svg = useRef<SVGSVGElement>(null);
  const viewRef = useRef(view);
  const settle = useRef<ReturnType<typeof setTimeout> | null>(null);
  const batch = useRef<ReturnType<typeof frameBatcher> | null>(null);
  if (!batch.current) batch.current = frameBatcher(() => {
    const current = viewRef.current;
    const element = svg.current;
    if (!element) return;
    element.setAttribute('viewBox', `${current.x} ${current.y} ${current.width} ${current.height}`);
    element.querySelector('[data-plan-camera]')?.setAttribute('transform',
      `rotate(${rotationRef.current * 180 / Math.PI} ${current.x+current.width/2} ${current.y+current.height/2})`);
    element.style.setProperty('--plan-counter-angle', `${-rotationRef.current}rad`);
    if (settle.current !== null) clearTimeout(settle.current);
    settle.current = setTimeout(() => {
      // Recompute label visibility/grid only once movement has settled.
      commitView({...viewRef.current});
      commitRotation(rotationRef.current);
      settle.current = null;
    }, 120);
  });
  const setView = useCallback((value: View | ((current: View) => View)) => {
    viewRef.current = typeof value === 'function' ? value(viewRef.current) : value;
    batch.current?.schedule();
  }, []);
  const rotate = (value: number) => {
    rotationRef.current = value;
    batch.current?.schedule();
  };
  useEffect(() => () => {
    batch.current?.dispose();
    if (settle.current !== null) clearTimeout(settle.current);
  }, []);
  const flight = useRef<number | null>(null);
  const pointers = useRef(new Map<number, { x: number; y: number }>());
  const gesture = useRef<Gesture>(null);
  /** Lần bấm vừa rồi là kéo bản đồ (không phải chọn): bỏ qua sự kiện click đi kèm. */
  const dragged = useRef(false);

  useEffect(() => {
    viewRef.current = view;
  }, [view]);

  const stopFlight = useCallback(() => {
    if (flight.current !== null) cancelAnimationFrame(flight.current);
    flight.current = null;
  }, []);

  /** Chuyển vùng nhìn sang `target` trong ~240 ms. */
  const flyTo = useCallback(
    (target: View, heading = rotationRef.current) => {
      stopFlight();
      const from = viewRef.current;
      const fromAngle = rotationRef.current;
      const turn = angleDelta(fromAngle, heading);
      const start = performance.now();
      const step = (now: number) => {
        const t = Math.min((now - start) / 240, 1);
        const k = ease(t);
        rotate(fromAngle + turn * k);
        setView({ x: lerp(from.x, target.x, k), y: lerp(from.y, target.y, k), width: lerp(from.width, target.width, k), height: lerp(from.height, target.height, k) });
        flight.current = t < 1 ? requestAnimationFrame(step) : null;
      };
      flight.current = requestAnimationFrame(step);
    },
    [stopFlight],
  );

  useEffect(() => stopFlight, [stopFlight]);

  useEffect(() => {
    const element = frame.current;
    if (!element) return;
    const observer = new ResizeObserver(([entry]) => setSize({ width: entry.contentRect.width, height: entry.contentRect.height }));
    observer.observe(element);
    return () => observer.disconnect();
  }, []);

  const zoom = (factor: number, fx = 0.5, fy = 0.5) => {
    stopFlight();
    setView((current) => zoomedView(current, home, factor, fx, fy));
  };

  // Lăn chuột phải là listener không "passive" để chặn trang cuộn theo.
  useEffect(() => {
    const element = svg.current;
    if (!element) return;
    const onWheel = (event: WheelEvent) => {
      event.preventDefault();
      onManual?.();
      stopFlight();
      const rect = element.getBoundingClientRect();
      const factor = event.deltaY < 0 ? 0.85 : 1 / 0.85;
      setView((current) => zoomedView(current, home, factor, (event.clientX - rect.left) / rect.width, (event.clientY - rect.top) / rect.height));
    };
    element.addEventListener("wheel", onWheel, { passive: false });
    return () => element.removeEventListener("wheel", onWheel);
  }, [home, stopFlight]);

  /** `pan`: được kéo nền để di chuyển (ở chế độ sửa, công cụ vẽ giữ chuột chính cho việc vẽ). Chụm hai ngón thì luôn phóng. */
  function onPointerDown(event: PointerEvent<SVGSVGElement>, pan = true) {
    stopFlight();
    if (!pointers.current.size) dragged.current = false;
    event.currentTarget.setPointerCapture?.(event.pointerId);
    pointers.current.set(event.pointerId, { x: event.clientX, y: event.clientY });
    if (pointers.current.size === 2) {
      const [a, b] = [...pointers.current.values()];
      gesture.current = { kind: "pinch", distance: Math.hypot(a.x - b.x, a.y - b.y) || 1, view: viewRef.current,
        angle: Math.atan2(b.y-a.y,b.x-a.x), rotation: rotationRef.current,
        x: (a.x+b.x)/2, y: (a.y+b.y)/2 };
    } else if (pointers.current.size === 1 && pan) {
      gesture.current = { kind: "pan", x: event.clientX, y: event.clientY, view: viewRef.current, moved: false };
    }
  }

  function onPointerMove(event: PointerEvent<SVGSVGElement>) {
    if (!pointers.current.has(event.pointerId)) return;
    if (pointers.current.has(event.pointerId)) pointers.current.set(event.pointerId, { x: event.clientX, y: event.clientY });
    const current = gesture.current;
    if (!current) return;
    const rect = event.currentTarget.getBoundingClientRect();
    if (current.kind === "pinch" && pointers.current.size >= 2) {
      const [a, b] = [...pointers.current.values()];
      const distance = Math.hypot(a.x - b.x, a.y - b.y) || 1;
      dragged.current = true;
      onManual?.();
      const angle = Math.atan2(b.y-a.y,b.x-a.x);
      rotate(rotationRef.current + angleDelta(current.angle, angle));
      current.angle = angle;
      const next = zoomedView(current.view, home, current.distance / distance, .5, .5);
      const scale = Math.min(rect.width/next.width, rect.height/next.height);
      const [dx,dy] = unrotate((current.x-(a.x+b.x)/2)/scale,
        (current.y-(a.y+b.y)/2)/scale, rotationRef.current);
      setView(panView(next,dx,dy));
      return;
    }
    if (current.kind !== "pan") return;
    const dx = event.clientX - current.x;
    const dy = event.clientY - current.y;
    if (!current.moved && Math.hypot(dx, dy) < DRAG_THRESHOLD) return;
    current.moved = true;
    onManual?.();
    const scale = Math.min(rect.width/current.view.width, rect.height/current.view.height);
    const [px, py] = unrotate(-dx/scale, -dy/scale, rotationRef.current);
    setView(panView(current.view, px, py));
  }

  function onPointerUp(event: PointerEvent<SVGSVGElement>) {
    pointers.current.delete(event.pointerId);
    if (gesture.current?.kind === "pan" && gesture.current.moved) dragged.current = true;
    if (pointers.current.size === 0) gesture.current = null;
    else if (pointers.current.size === 1) {
      const [rest] = [...pointers.current.values()];
      gesture.current = { kind: "pan", x: rest.x, y: rest.y, view: viewRef.current, moved: true };
    }
  }

  /** Phím điều hướng; trả true nếu đã xử lý (để cha không xử lý lại). */
  function navigate(event: KeyboardEvent<SVGSVGElement>): boolean {
    const step = view.width * 0.1;
    if (event.key === "ArrowLeft") setView(panView(view, -step, 0));
    else if (event.key === "ArrowRight") setView(panView(view, step, 0));
    else if (event.key === "ArrowUp") setView(panView(view, 0, -step));
    else if (event.key === "ArrowDown") setView(panView(view, 0, step));
    else if (event.key === "+" || event.key === "=") zoom(0.8);
    else if (event.key === "-" || event.key === "_") zoom(1 / 0.8);
    else if (event.key === "0") flyTo(home);
    else return false;
    event.preventDefault();
    return true;
  }

  /** Lần kéo vừa rồi có phải là kéo bản đồ (nên bỏ qua cú "click" đi kèm)? Không xoá cờ. */
  const wasDragged = () => dragged.current;
  /** Như `wasDragged` nhưng xoá cờ: dùng ở sự kiện click để mỗi lần kéo chỉ bỏ qua một click. */
  const takeDrag = () => {
    const was = dragged.current;
    dragged.current = false;
    return was;
  };

  /** Điểm của mặt bằng (mét, y hướng lên) ứng với vị trí con trỏ trên màn hình. */
  function toPlan(clientX: number, clientY: number): Point | null {
    const element = svg.current;
    const matrix = element?.getScreenCTM();
    if (!element || !matrix) return null;
    const point = element.createSVGPoint();
    point.x = clientX;
    point.y = clientY;
    const local = point.matrixTransform(matrix.inverse());
    return [local.x, -local.y];
  }

  /** Số pixel màn hình ứng với một mét ở mức phóng hiện tại. */
  const scale = size.width > 0 && size.height > 0 ? Math.min(size.width / view.width, size.height / view.height) : 0;
  const unit = scale > 0 ? .8 / scale : view.width / 1000;
  const barMetres = scale > 0 ? niceLength(120 / scale) : 0;

  return { home, view, rotation, setView, size, frame, svg, flyTo, zoom, stopFlight, wasDragged, takeDrag, onPointerDown, onPointerMove, onPointerUp, navigate, toPlan, unit, scale, barMetres };
}

