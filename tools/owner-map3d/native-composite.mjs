import * as THREE from 'three';

// Copy resolved RGBA verbatim. Normal alpha blending would apply coverage
// twice to MSAA edge pixels; an opaque material would discard canvas alpha.
export function nativeBlitMaterial(texture) {
  return new THREE.MeshBasicMaterial({
    map: texture,
    transparent: true,
    blending: THREE.NoBlending,
    depthTest: false,
    depthWrite: false,
    toneMapped: false,
  });
}

export function renderNativeComposite(gl, resources, scene, camera) {
  const previousTarget = gl.getRenderTarget();
  const previousAlpha = gl.getClearAlpha();
  try {
    gl.setClearAlpha(0);
    if (resources.samples === 0) {
      gl.setRenderTarget(null);
      gl.clear();
      gl.render(scene, camera);
      return;
    }
    gl.setRenderTarget(resources.target);
    gl.clear();
    gl.render(scene, camera);
    gl.setRenderTarget(null);
    gl.clear();
    gl.render(resources.scene, resources.camera);
  } finally {
    gl.setRenderTarget(previousTarget);
    gl.setClearAlpha(previousAlpha);
  }
}
