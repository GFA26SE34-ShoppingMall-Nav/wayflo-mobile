import { useEffect, useMemo } from 'react';
import { Html, Line } from '@react-three/drei';
import * as THREE from 'three';
import { blockOverlays } from './block-overlays.mjs';

export function BlockOverlays({ models, blocks, spread, selectedFloorId }: { models: any[]; blocks: any[]; spread: number; selectedFloorId: string | null }) {
  const overlays = useMemo(() => blockOverlays(models, blocks, spread, selectedFloorId).map((b: any) => ({ ...b,
    shapes: b.polygons.map((rings: number[][][]) => {
      const shape = new THREE.Shape(rings[0].map(([x,y]) => new THREE.Vector2(x,y)));
      shape.holes = rings.slice(1).map((ring) => new THREE.Path(ring.map(([x,y]) => new THREE.Vector2(x,y))));
      return new THREE.ShapeGeometry(shape);
    }),
  })), [models, blocks, spread, selectedFloorId]);
  useEffect(() => () => overlays.forEach((b: any) => b.shapes.forEach((g: THREE.ShapeGeometry) => g.dispose())), [overlays]);
  return <group>{overlays.map((b: any, index: number) => <group key={`${b.id}-${index}`}>
    {b.shapes.map((g: THREE.ShapeGeometry, i: number) => <mesh key={i} geometry={g} position={[0, b.elevation, 0]} rotation={[-Math.PI / 2, 0, 0]} renderOrder={800}>
      <meshBasicMaterial color="#ef4444" transparent opacity={0.22} side={THREE.DoubleSide} depthTest={false} depthWrite={false} />
    </mesh>)}
    {b.lines.filter((line: number[][]) => line.length > 1).map((line: number[][], i: number) => <Line key={i} points={line as [number,number,number][]} color="#dc2626" lineWidth={3} depthTest={false} renderOrder={801} />)}
    {b.points.map((point: [number,number,number], i: number) => <mesh key={i} position={point} renderOrder={801}>
      <sphereGeometry args={[0.8, 12, 12]} /><meshBasicMaterial color="#dc2626" depthTest={false} />
    </mesh>)}
    {index < 4 && <Html position={b.points[0] ?? b.lines[0]?.[0]} center style={{pointerEvents: 'none'}}>
      <span style={{whiteSpace: 'nowrap', background: '#fff1f2', color: '#b91c1c', border: '1px solid #fecdd3', borderRadius: 8, padding: '3px 6px', fontSize: 10}}>⚠ {b.label || 'Lối bị chặn'}</span>
    </Html>}
  </group>)}</group>;
}
