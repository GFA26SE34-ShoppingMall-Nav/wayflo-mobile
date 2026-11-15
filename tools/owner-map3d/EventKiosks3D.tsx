import { Line } from "@react-three/drei";
import type { EventPlacement } from "./event-placements";
import Label3D from "./Label3D";

const colors = ["#db4a68", "#7a68d7", "#edbd4a", "#40b8c4", "#78ad6b"];

export default function EventKiosks3D({ placements, showLabels, onSelect }: {
  placements: EventPlacement[];
  showLabels: boolean;
  onSelect: (ids: string[]) => void;
}) {
  return <>{placements.map(({ space, events }) => <group key={space.spaceId} position={[space.anchorX, space.anchorY, 0.02]} onClick={(event) => {
    if (event.delta > 5) return;
    event.stopPropagation();
    onSelect(events.map(({ id }) => id));
  }}>
    <mesh position={[0, 0, .08]} receiveShadow><boxGeometry args={[3.8, 2.7, .16]} /><meshStandardMaterial color="#eaf5f3" /></mesh>
    {[-1.3, 1.3].map((a) => <group key={a} position={[a, 0, 0]}>
      <mesh position={[0, 0, .48]} castShadow><boxGeometry args={[1, 2.25, .8]} /><meshStandardMaterial color="#59c5c3" roughness={.65} /></mesh>
      <mesh position={[0, 0, 1.15]}><boxGeometry args={[1, 2.25, .55]} /><meshStandardMaterial color="#b9f1ed" transparent opacity={.35} depthWrite={false} /></mesh>
      <mesh position={[0, 0, 1.46]} castShadow><boxGeometry args={[1.1, 2.35, .1]} /><meshStandardMaterial color="#f6f8f9" /></mesh>
      {[-.65,0,.65].map((b,i) => <group key={b} position={[0,b,1.65]}>
        <mesh castShadow><boxGeometry args={[.38,.4,.3]} /><meshStandardMaterial color={colors[i]} /></mesh>
        <mesh><boxGeometry args={[.07,.415,.315]} /><meshStandardMaterial color="#f4dfa0" /></mesh>
      </group>)}
    </group>)}
    <mesh position={[0,.94,.75]} castShadow><boxGeometry args={[1.7,.35,1.3]} /><meshStandardMaterial color="#48b8b6" /></mesh>
    {[0,1,2,3,4].map((i) => <group key={i}>
      <Line points={[[-1.3,.8,1.5],[-1.5+(i%3)*.38,.65+(i%2)*.4,2.7+i*.12]]} color="#b9b4a7" lineWidth={1} />
      <mesh position={[-1.5+(i%3)*.38,.65+(i%2)*.4,2.95+i*.12]} scale={[.28,.28,.38]}><sphereGeometry args={[1,12,8]} /><meshStandardMaterial color={colors[i]} metalness={.35} roughness={.3} /></mesh>
    </group>)}
    {showLabels && <Label3D text={events.length > 1 ? `${events.length} sự kiện` : events[0].title}
      position={[0, 0, 3.8]} height={.5} background="#087f80" color="#ffffff" />}
  </group>)}</>;
}
