"use client";

import type { MultiPolygon } from "polygon-clipping";
import { useEffect, useMemo } from "react";
import * as THREE from "three";
import { facadeOf, roofOf } from "./building-shell";

// Vỏ của một tầng khi nhìn từ ngoài: kính mặt đứng cao bằng khoảng cách tới tầng trên, dải ốp ở mép sàn, đố kính; tầng
// trên cùng thêm mái liền (khoét lỗ ở giếng trời). Hình dựng một lần cho mỗi đường bao / độ cao, 3 lệnh vẽ mỗi tầng.

const noRaycast = () => null;

export default function ShellMeshes({ footprint, height, roofAt, roofDepth, colors, shadows }: { footprint: MultiPolygon; height: number; roofAt: number | null; roofDepth: number; colors: { glass: string; frame: string; roof: string }; shadows: boolean }) {
  const facade = useMemo(() => facadeOf(footprint, height), [footprint, height]);
  const roof = useMemo(() => (roofAt === null ? null : roofOf(footprint, roofAt, roofDepth)), [footprint, roofAt, roofDepth]);
  useEffect(
    () => () => {
      facade.glass?.dispose();
      facade.frame?.dispose();
      roof?.dispose();
    },
    [facade, roof],
  );
  return (
    <>
      {facade.glass && (
        <mesh geometry={facade.glass} raycast={noRaycast} renderOrder={2}>
          <meshStandardMaterial color={colors.glass} roughness={0.06} metalness={0.35} transparent opacity={0.42} depthWrite={false} side={THREE.DoubleSide} />
        </mesh>
      )}
      {facade.frame && (
        <mesh geometry={facade.frame} raycast={noRaycast} castShadow={shadows}>
          <meshStandardMaterial color={colors.frame} roughness={0.45} metalness={0.4} side={THREE.DoubleSide} />
        </mesh>
      )}
      {roof && (
        <mesh geometry={roof} raycast={noRaycast} castShadow={shadows} receiveShadow={shadows}>
          <meshStandardMaterial color={colors.roof} roughness={0.85} />
        </mesh>
      )}
    </>
  );
}

