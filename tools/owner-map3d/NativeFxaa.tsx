import { useEffect, useLayoutEffect, useMemo } from 'react';
import { useFrame, useThree } from '@react-three/fiber';
import { createNativeFxaa, sizeNativeFxaa, renderNativeFxaa } from './native-fxaa.mjs';

export function NativeFxaa() {
  const {gl,size,viewport,invalidate}=useThree();
  const resources=useMemo(createNativeFxaa,[]);
  useLayoutEffect(()=>{
    sizeNativeFxaa(resources,size.width*viewport.dpr,size.height*viewport.dpr);
    invalidate();
  },[resources,size.width,size.height,viewport.dpr,invalidate]);
  useEffect(()=>()=>{
    resources.target.dispose();resources.material.dispose();resources.geometry.dispose();
  },[resources]);
  useFrame(({scene,camera})=>renderNativeFxaa(gl,resources,scene,camera),1);
  return null;
}
