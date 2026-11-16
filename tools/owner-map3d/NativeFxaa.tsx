import { useEffect, useLayoutEffect, useMemo } from 'react';
import { useFrame, useThree } from '@react-three/fiber';
import { createNativeFxaa, sizeNativeFxaa, renderNativeFxaa } from './native-fxaa.mjs';
import { nativeQuality, nativeSamples } from './native-quality.mjs';

export function NativeFxaa() {
  const {gl,size,viewport,invalidate}=useThree();
  const resources=useMemo(createNativeFxaa,[]);
  const profile=nativeQuality(window.devicePixelRatio,size.width,size.height);
  const samples=nativeSamples(viewport.dpr,profile.restingDpr,gl.capabilities.maxSamples);
  useLayoutEffect(()=>{
    sizeNativeFxaa(resources,size.width*viewport.dpr,size.height*viewport.dpr,samples);
    invalidate();
  },[resources,size.width,size.height,viewport.dpr,samples,invalidate]);
  useEffect(()=>()=>{
    resources.target.dispose();resources.material.dispose();resources.geometry.dispose();
  },[resources]);
  useFrame(({scene,camera})=>renderNativeFxaa(gl,resources,scene,camera),1);
  return null;
}
