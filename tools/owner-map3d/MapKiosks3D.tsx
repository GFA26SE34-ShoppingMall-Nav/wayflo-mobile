import { RoundedBox, useTexture } from '@react-three/drei';
import { useThree } from '@react-three/fiber';
import { Suspense, useEffect } from 'react';
import * as THREE from 'three';
import screenImage from './assets/kiosk-screen.webp';
import { isMapKiosk, type MapKioskSpace } from './map-kiosks';

// Same bundled screen as FE develop, shared across consoles without network requests.
function KioskScreen() {
  const texture = useTexture(screenImage);
  const gl = useThree(state => state.gl);
  useEffect(() => {
    texture.colorSpace = THREE.SRGBColorSpace;
    texture.anisotropy = Math.min(16, gl.capabilities.getMaxAnisotropy());
    texture.needsUpdate = true;
  }, [texture, gl]);
  return <meshBasicMaterial map={texture} toneMapped={false} />;
}

// Floor-local coordinates: the parent floor group supplies elevation and rotation.
export default function MapKiosks3D({ spaces, onSelect }: {
  spaces: MapKioskSpace[];
  onSelect: (id: string) => void;
}) {
  return <>{spaces.filter(isMapKiosk).map(space => (
    <group key={`kiosk-${space.spaceId}`} position={[space.anchorX, space.anchorY, .05]}
      onClick={event => {
        if (event.delta > 5) return;
        event.stopPropagation();
        onSelect(space.spaceId);
      }}>
      <RoundedBox position={[0, 0, .05]} args={[2.6, 1.7, .1]} radius={.049} smoothness={2} castShadow receiveShadow>
        <meshStandardMaterial color="#0f172a" metalness={.6} roughness={.3} />
      </RoundedBox>
      <RoundedBox position={[0, 0, .11]} args={[2.4, 1.5, .02]} radius={.009} smoothness={2}>
        <meshStandardMaterial color="#334155" metalness={.6} roughness={.3} />
      </RoundedBox>
      <mesh position={[0, -.84, .05]}>
        <boxGeometry args={[2.4, .02, .03]} />
        <meshBasicMaterial color="#38bdf8" toneMapped={false} />
      </mesh>
      <RoundedBox position={[0, .1, .8]} rotation={[.22, 0, 0]} args={[1.6, .5, 1.4]} radius={.08} smoothness={2} castShadow>
        <meshStandardMaterial color="#1e293b" metalness={.5} roughness={.35} />
      </RoundedBox>
      {[-.82, .82].map(x => <RoundedBox key={x} position={[x, .1, .8]} rotation={[.22, 0, 0]}
        args={[.08, .4, 1.35]} radius={.03} smoothness={2}>
        <meshBasicMaterial color="#38bdf8" toneMapped={false} />
      </RoundedBox>)}
      <group position={[0, -.15, 1.62]} rotation={[-.52, 0, 0]}>
        <RoundedBox args={[2.55, 1.65, .1]} radius={.049} smoothness={2} castShadow>
          <meshStandardMaterial color="#020617" metalness={.5} roughness={.2} />
        </RoundedBox>
        <RoundedBox position={[0, 0, .045]} args={[2.46, 1.56, .015]} radius={.007} smoothness={2}>
          <meshStandardMaterial color="#475569" metalness={.6} roughness={.2} />
        </RoundedBox>
        <mesh position={[0, 0, .058]}>
          <planeGeometry args={[2.4, 1.5]} />
          <Suspense fallback={<meshBasicMaterial color="#dbeafe" toneMapped={false} />}>
            <KioskScreen />
          </Suspense>
        </mesh>
        <mesh position={[0, -.8, .07]}>
          <boxGeometry args={[.6, .06, .02]} />
          <meshStandardMaterial color="#1e293b" />
        </mesh>
        <mesh position={[0, -.8, .082]}>
          <boxGeometry args={[.4, .01, .004]} />
          <meshBasicMaterial color="#22c55e" toneMapped={false} />
        </mesh>
      </group>
    </group>
  ))}</>;
}
