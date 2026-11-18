"use client";

import { useFrame, useThree } from "@react-three/fiber";
import { useEffect, useRef } from "react";
import * as THREE from "three";

// "Độ thật" của cảnh theo khoảng cách camera: nhìn toàn toà thì tường cắt thấp (thấy bên trong, như bản đồ); phóng gần
// thì tường, vách kính, cột cao đủ như thật và khối gian hàng hạ phẳng xuống sàn. Chế độ nhìn từ ngoài luôn cao đủ.
// Mỗi khung chỉ đổi scale.z của vài mesh đã gộp (rất rẻ). Bóng đổ tính lại một lần khi người xem thả tay.

export type RealismRole = { role: "wall" } | { role: "block"; base: number };
export type RealismRegistry = Map<THREE.Object3D, RealismRole>;

/** Hàm ref (React 19 có hàm huỷ) để đăng ký một mesh với bộ điều khiển. */
export function registerIn(registry: RealismRegistry, role: RealismRole) {
  return (node: THREE.Object3D | null) => {
    if (!node) return;
    registry.set(node, role);
    return () => {
      registry.delete(node);
    };
  };
}

/** Gán độ cao theo độ thật t (0: kiểu bản đồ, 1: như thật) cho mọi mesh đã đăng ký. */
function applyHeights(registry: RealismRegistry, t: number, wallScale: number, guiding: boolean) {
  for (const [node, role] of registry) {
    node.scale.z = role.role === "wall"
      ? guiding ? 1 : wallScale + (1 - wallScale) * t
      : guiding ? role.base : role.base * (1 - 0.96 * t);
  }
}

const smoothstep = (edge0: number, edge1: number, x: number) => {
  const t = Math.min(Math.max((x - edge0) / (edge1 - edge0), 0), 1);
  return t * t * (3 - 2 * t);
};

export default function RealismRig({ registry, reach, wallScale, exterior, guiding = false }: { registry: RealismRegistry; reach: number; wallScale: number; exterior: boolean; guiding?: boolean }) {
  const get = useThree((state) => state.get);
  const controls = useThree((state) => state.controls) as (THREE.EventDispatcher<{ end: object }> & { target: THREE.Vector3 }) | null;
  const applied = useRef(-1);
  const baked = useRef(-1);

  // Thả tay sau khi độ cao tường đổi: tính lại bóng một lần (bóng không tự cập nhật mỗi khung, xem SceneEffects).
  useEffect(() => {
    if (!controls) return;
    const end = () => {
      if (Math.abs(applied.current - baked.current) < 0.02) return;
      baked.current = applied.current;
      const { gl, invalidate } = get();
      gl.shadowMap.needsUpdate = true;
      invalidate();
    };
    controls.addEventListener("end", end);
    return () => controls.removeEventListener("end", end);
  }, [controls, get]);

  // Bật / tắt nhìn từ ngoài: vẽ lại và tính lại bóng ngay.
  useEffect(() => {
    const { gl, invalidate } = get();
    gl.shadowMap.needsUpdate = true;
    invalidate();
  }, [exterior, guiding, get]);

  useFrame(({ camera }) => {
    const target = controls?.target;
    const distance = target ? camera.position.distanceTo(target) : Infinity;
    // gần hơn 30% cỡ toà: thật hoàn toàn; xa hơn 62%: kiểu bản đồ cắt thấp
    const t = exterior ? 1 : smoothstep(reach * 0.62, reach * 0.3, distance);
    applied.current = t;
    // Gán mỗi khung vẽ (cảnh chỉ vẽ khi có thao tác; vài chục mesh): mesh mới gắn vào (đổi phòng đang chọn…) cũng đúng độ cao.
    // Guidance keeps the active floor volumetric at every camera distance.
    applyHeights(registry, t, wallScale, guiding);
  });

  return null;
}

