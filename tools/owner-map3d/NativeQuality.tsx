import { useEffect, useRef } from 'react';
import { useThree } from '@react-three/fiber';
import { nativeQuality } from './native-quality.mjs';

export function NativeQuality() {
  const controls = useThree(state => state.controls) as any;
  const setDpr = useThree(state => state.setDpr);
  const invalidate = useThree(state => state.invalidate);
  const size = useThree(state => state.size);
  const dpr = useThree(state => state.viewport.dpr);
  const desired = useRef(1.75);
  const profile = nativeQuality(window.devicePixelRatio, size.width, size.height);

  useEffect(() => {
    let held = false;
    let timer: ReturnType<typeof setTimeout> | undefined;
    const apply = (value: number) => {
      desired.current = value;
      setDpr(value);
      invalidate();
    };
    const settle = () => {
      clearTimeout(timer);
      timer = setTimeout(() => apply(profile.restingDpr), profile.settleMs);
    };
    const change = () => {
      clearTimeout(timer);
      if (desired.current !== profile.movingDpr) apply(profile.movingDpr);
      if (!held) settle();
    };
    const start = () => { held = true; change(); };
    const end = () => { held = false; settle(); };
    controls?.addEventListener('start', start);
    controls?.addEventListener('change', change);
    controls?.addEventListener('end', end);
    settle();
    return () => {
      clearTimeout(timer);
      controls?.removeEventListener('start', start);
      controls?.removeEventListener('change', change);
      controls?.removeEventListener('end', end);
    };
  }, [controls, setDpr, invalidate, profile.restingDpr, profile.movingDpr, profile.settleMs]);

  // Canvas.configure can reapply its initial DPR after floor/logo updates.
  useEffect(() => {
    if (Math.abs(dpr - desired.current) > 0.01) {
      setDpr(desired.current);
      invalidate();
    }
  }, [dpr, setDpr, invalidate]);
  return null;
}
