import * as THREE from 'three';
import { FXAAShader } from 'three/examples/jsm/shaders/FXAAShader.js';

export function createNativeFxaa() {
  const target = new THREE.WebGLRenderTarget(1,1,{samples:0,depthBuffer:true});
  const material = new THREE.ShaderMaterial({
    uniforms: THREE.UniformsUtils.clone(FXAAShader.uniforms),
    vertexShader: FXAAShader.vertexShader,
    fragmentShader: FXAAShader.fragmentShader.replace(
      'gl_FragColor = ApplyFXAA( tDiffuse, resolution.xy, vUv );',
      'gl_FragColor = ApplyFXAA( tDiffuse, resolution.xy, vUv );\n#include <colorspace_fragment>'),
    depthTest:false,depthWrite:false,blending:THREE.NoBlending,toneMapped:false,
  });
  material.uniforms.tDiffuse.value = target.texture;
  const scene = new THREE.Scene(),camera = new THREE.OrthographicCamera(-1,1,1,-1,0,1);
  const geometry = new THREE.PlaneGeometry(2,2);
  scene.add(new THREE.Mesh(geometry,material));
  return {target,material,scene,camera,geometry,clearColor:new THREE.Color()};
}

export function sizeNativeFxaa(resources,width,height) {
  const w=Math.max(1,Math.round(width)),h=Math.max(1,Math.round(height));
  resources.target.setSize(w,h);
  resources.material.uniforms.resolution.value.set(1/w,1/h);
}

// The positive-priority R3F callback owns rendering: one building render and
// one full-screen filter. No second default building pass or multisampling.
export function renderNativeFxaa(gl,resources,scene,camera) {
  const target=gl.getRenderTarget(),alpha=gl.getClearAlpha(),autoClear=gl.autoClear;
  gl.getClearColor(resources.clearColor);
  const infoAutoReset=gl.info.autoReset;
  if(infoAutoReset)gl.info.reset();
  gl.info.autoReset=false;
  try {
    gl.autoClear=false;
    gl.setRenderTarget(resources.target);gl.setClearColor('#f5f8fc',1);gl.clear();gl.render(scene,camera);
    gl.setRenderTarget(null);gl.setClearColor('#f5f8fc',1);gl.clear();gl.render(resources.scene,resources.camera);
  } finally {
    gl.setRenderTarget(target);gl.setClearColor(resources.clearColor,alpha);
    gl.autoClear=autoClear;gl.info.autoReset=infoAutoReset;
  }
}
