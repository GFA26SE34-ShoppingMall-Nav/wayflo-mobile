import { useEffect, useMemo } from 'react';
import { useFrame, useThree } from '@react-three/fiber';
import * as THREE from 'three';
import { msaaSamples } from './msaa-samples.mjs';
import { nativeBlitMaterial, renderNativeComposite } from './native-composite.mjs';

/** Two-sample MSAA, not 2x pixel dimensions. Fall back to context AA on WebGL1. */
export function NativeAntialias() {
  const { gl, size, viewport } = useThree();
  const resources = useMemo(() => {
    const context = gl.getContext();
    const supported = gl.capabilities.isWebGL2
      ? Array.from((context as WebGL2RenderingContext).getInternalformatParameter(
          context.RENDERBUFFER, context.RGBA8, (context as WebGL2RenderingContext).SAMPLES)) as number[]
      : [];
    const samples = msaaSamples(supported);
    const target = new THREE.WebGLRenderTarget(1, 1, { samples, depthBuffer: true });
    const scene = new THREE.Scene();
    const camera = new THREE.OrthographicCamera(-1,1,1,-1,0,1);
    const material = nativeBlitMaterial(target.texture);
    const geometry = new THREE.PlaneGeometry(2,2);
    scene.add(new THREE.Mesh(geometry, material));
    (window as any).WayFloNative?.postMessage(JSON.stringify({type:'trace',message:`MSAA requested=2 actual=${samples}`}));
    return {target, scene, camera, material, geometry, samples};
  }, [gl]);
  useEffect(() => {
    resources.target.setSize(Math.max(1, Math.round(size.width*viewport.dpr)), Math.max(1, Math.round(size.height*viewport.dpr)));
  }, [resources, size.width, size.height, viewport.dpr]);
  useEffect(() => () => {
    resources.target.dispose(); resources.material.dispose(); resources.geometry.dispose();
  }, [resources]);
  useFrame(({scene, camera}) => {
    renderNativeComposite(gl, resources, scene, camera);
  }, 1);
  return null;
}
