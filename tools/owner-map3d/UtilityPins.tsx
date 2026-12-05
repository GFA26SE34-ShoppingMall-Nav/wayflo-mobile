import { useEffect, useMemo } from 'react';
import * as THREE from 'three';
import { useThree } from '@react-three/fiber';

function UtilityPin({ pin, elevation, selected, onPick, color, activeColor, iconUrl }: any) {
  const invalidate = useThree(state => state.invalidate);
  const surface = useMemo(() => {
    const canvas = document.createElement('canvas');
    canvas.width = canvas.height = 128;
    const c = canvas.getContext('2d')!;
    c.fillStyle = selected ? activeColor : color;
    c.beginPath(); c.moveTo(47, 84); c.lineTo(64, 110); c.lineTo(81, 84); c.fill();
    c.fillStyle = '#ffffff'; c.strokeStyle = selected ? activeColor : color;
    c.lineWidth = selected ? 6 : 3;
    c.beginPath(); c.arc(64, 51, 42, 0, Math.PI * 2); c.fill(); c.stroke();
    const texture = new THREE.CanvasTexture(canvas); texture.colorSpace = THREE.SRGBColorSpace;
    return {c, texture};
  }, [selected, color, activeColor]);
  useEffect(() => {
    if (!iconUrl) return;
    const icon = new Image();
    icon.onload = () => {
      surface.c.drawImage(icon, 30, 17, 68, 68);
      surface.texture.needsUpdate = true;
      invalidate();
    };
    icon.src = iconUrl;
    return () => { icon.onload = null; };
  }, [iconUrl, surface, invalidate]);
  useEffect(() => () => surface.texture.dispose(), [surface]);
  return <sprite position={[pin.x, elevation + 3, -pin.y]} scale={[selected ? .075 : .065, selected ? .075 : .065, 1]}
    renderOrder={1200} onClick={e => { e.stopPropagation(); onPick(pin.id); }}>
    <spriteMaterial map={surface.texture} sizeAttenuation={false} transparent depthTest={false} depthWrite={false} toneMapped={false} />
  </sprite>;
}

export default function UtilityPins({ data, models, spread, onPick }: any) {
  return <>{(data.utilityPins ?? []).map((pin: any) => {
    if (data.selectedFloorId && pin.floorId !== data.selectedFloorId) return null;
    const model = models.find((m: any) => m.floorId === pin.floorId);
    if (!model || !Number.isFinite(pin.x) || !Number.isFinite(pin.y)) return null;
    return <UtilityPin key={pin.id} pin={pin} elevation={model.elevation * spread}
      selected={pin.id === data.selectedUtilityId} onPick={onPick} iconUrl={data.utilityIcons?.[pin.kind]}
      color={data.utilityColor} activeColor={data.utilityActiveColor} />;
  })}</>;
}
