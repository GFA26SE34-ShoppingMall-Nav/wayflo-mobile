"use client";

import { Bvh } from "@react-three/drei";
import { useThree, type ThreeEvent } from "@react-three/fiber";
import { useEffect, useLayoutEffect, useMemo, useRef } from "react";
import * as THREE from "three";
import { mergeGeometries } from "three/examples/jsm/utils/BufferGeometryUtils.js";
import type { Space } from "@/lib/api/floor-maps";
import { FINISH_SIZE, floorTexture, type FloorFinish } from "./floor-textures";
import type { AoInfo } from "./wall-ao";

// Mọi phòng của một tầng gộp thành MỘT mesh (tô màu theo đỉnh) thay cho một mesh mỗi phòng: một toà vài tầng có hàng
// trăm phòng, vẽ riêng từng phòng tốn hàng trăm lệnh vẽ mỗi khung hình. Bấm / rê chuột vẫn nhận đúng phòng: mỗi phòng là
// một nhóm (group) của hình gộp, tam giác trúng chuột cho biết nhóm. Dò tia qua cây BVH nên rê chuột trên hình lớn vẫn nhẹ.

type Props = {
  spaces: Space[];
  geometries: Map<string, THREE.BufferGeometry | null>;
  /** Màu của từng phòng (đổi màu chỉ ghi lại thuộc tính màu, không dựng lại hình). */
  colorOf: (space: Space) => string;
  shadows: boolean;
  /** Độ nhám của mặt sàn: lối đi, sảnh dùng sàn bóng nhẹ (đá mài), gian hàng nhám. */
  roughness?: number;
  /** Keep the mobile circulation floor readable from every camera angle. */
  unlit?: boolean;
  /** Vân sàn (gạch / đá mài) nhân với màu của phòng. */
  finish?: FloorFinish | null;
  /** Gốc toạ độ vân (góc tầng, mét): toạ độ bản vẽ rất lớn, tính vân từ gốc gần để không mất chính xác. */
  uvOrigin?: [number, number];
  /** Đăng ký mesh với bộ điều khiển độ cao khối (xem gần thì khối gian hàng hạ phẳng). Trả về hàm huỷ đăng ký. */
  register?: (mesh: THREE.Mesh | null) => (() => void) | undefined;
  /** Bóng chân tường tính sẵn của tầng (wall-ao.ts), áp qua uv1. */
  ao?: AoInfo | null;
  onPick: (space: Space, event: ThreeEvent<MouseEvent>) => void;
  onHover: (space: Space | null) => void;
  hoverEnabled?: boolean;
};

export default function FloorRooms({ spaces, geometries, colorOf, shadows, roughness = 0.85, unlit = false, finish = "terrazzo", uvOrigin = [0, 0], register, ao, onPick, onHover, hoverEnabled = true }: Props) {
  const mesh = useRef<THREE.Mesh | null>(null);
  const texture = finish ? floorTexture(finish) : null;
  const invalidate = useThree((state) => state.invalidate);

  const merged = useMemo(() => {
    const parts: THREE.BufferGeometry[] = [];
    const owners: Space[] = [];
    for (const space of spaces) {
      const geometry = geometries.get(space.spaceId);
      if (!geometry) continue;
      // Hình phẳng (ShapeGeometry) có chỉ mục, khối đùn thì không: đưa hết về không chỉ mục để gộp được.
      const part = geometry.index ? geometry.toNonIndexed() : geometry.clone();
      for (const name of Object.keys(part.attributes)) if (name !== "position" && name !== "normal") part.deleteAttribute(name);
      parts.push(part);
      owners.push(space);
    }
    if (parts.length === 0) return null;
    const geometry = mergeGeometries(parts, true);
    parts.forEach((part) => part.dispose());
    if (!geometry) return null;
    geometry.setAttribute("color", new THREE.BufferAttribute(new Float32Array(geometry.attributes.position.count * 3), 3));
    // Toạ độ vân theo mét: mặt sàn lấy x, y; mặt đứng (cạnh khối) lấy theo cạnh và chiều cao để vân không bị kéo dài.
    const size = finish ? FINISH_SIZE[finish] : 1;
    const position = geometry.attributes.position;
    const normal = geometry.attributes.normal;
    const uv = new Float32Array(position.count * 2);
    for (let i = 0; i < position.count; i++) {
      const x = position.getX(i) - uvOrigin[0];
      const y = position.getY(i) - uvOrigin[1];
      const flat = Math.abs(normal.getZ(i)) > 0.5;
      uv[i * 2] = (flat ? x : x + y) / size;
      uv[i * 2 + 1] = (flat ? y : position.getZ(i)) / size;
    }
    geometry.setAttribute("uv", new THREE.BufferAttribute(uv, 2));
    // uv1: vị trí trong khung ảnh bóng chân tường của tầng
    if (ao) {
      const uv1 = new Float32Array(position.count * 2);
      for (let i = 0; i < position.count; i++) {
        uv1[i * 2] = (position.getX(i) - ao.origin[0]) / ao.size[0];
        uv1[i * 2 + 1] = (position.getY(i) - ao.origin[1]) / ao.size[1];
      }
      geometry.setAttribute("uv1", new THREE.BufferAttribute(uv1, 2));
    }
    // Nhóm i ↔ phòng owners[i]; một vật liệu cho cả hình nên bỏ chỉ số vật liệu của nhóm (giữ khoảng đỉnh để tra phòng).
    const ranges = geometry.groups.map((group) => ({ start: group.start, end: group.start + group.count }));
    geometry.clearGroups();
    return { geometry, owners, ranges };
    // eslint-disable-next-line react-hooks/exhaustive-deps -- gốc vân là mảng mới mỗi lần vẽ; chỉ đổi theo toạ độ
  }, [spaces, geometries, finish, uvOrigin[0], uvOrigin[1], ao]);

  useEffect(() => () => merged?.geometry.dispose(), [merged]);

  // Ghi màu từng phòng vào thuộc tính màu của đỉnh (qua ref: hình gộp đã gắn vào mesh).
  const colors = merged ? merged.owners.map(colorOf) : [];
  const colorKey = colors.join(",");
  useLayoutEffect(() => {
    const attribute = mesh.current?.geometry.getAttribute("color") as THREE.BufferAttribute | undefined;
    if (!merged || !attribute) return;
    const color = new THREE.Color();
    const array = attribute.array as Float32Array;
    merged.ranges.forEach((range, index) => {
      color.set(colorKey.split(",")[index]);
      for (let v = range.start; v < range.end; v++) array.set([color.r, color.g, color.b], v * 3);
    });
    attribute.needsUpdate = true;
    invalidate();
  }, [merged, colorKey, invalidate]);

  if (!merged) return null;

  /** Phòng sở hữu tam giác `face` (đỉnh đầu = face * 3), tra theo khoảng đỉnh của từng phòng. */
  const ownerOf = (face: number | null | undefined) => {
    if (face === null || face === undefined) return null;
    const vertex = face * 3;
    let low = 0;
    let high = merged.ranges.length - 1;
    while (low <= high) {
      const mid = (low + high) >> 1;
      const range = merged.ranges[mid];
      if (vertex < range.start) high = mid - 1;
      else if (vertex >= range.end) low = mid + 1;
      else return merged.owners[mid];
    }
    return null;
  };

  return (
    <Bvh firstHitOnly>
      <mesh
        ref={(node: THREE.Mesh | null) => {
          mesh.current = node;
          return node && register ? register(node) : undefined;
        }}
        geometry={merged.geometry}
        position={[0, 0, -0.02]}
        castShadow={shadows}
        receiveShadow={shadows}
        onClick={(event) => {
          const space = ownerOf(event.faceIndex);
          if (!space) return;
          event.stopPropagation();
          onPick(space, event);
        }}
        onPointerMove={hoverEnabled ? (event) => {
          event.stopPropagation();
          onHover(ownerOf(event.faceIndex));
        } : undefined}
        onPointerOut={hoverEnabled ? () => onHover(null) : undefined}
      >
        {unlit
          ? <meshBasicMaterial vertexColors map={texture} side={THREE.DoubleSide} />
          : <meshStandardMaterial vertexColors map={texture} aoMap={ao?.texture ?? null} aoMapIntensity={1} side={THREE.DoubleSide} roughness={roughness} metalness={0} />}
      </mesh>
    </Bvh>
  );
}

