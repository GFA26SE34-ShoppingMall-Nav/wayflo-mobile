import { test } from 'node:test';
import assert from 'node:assert/strict';
import * as THREE from 'three';
import { nativeBlitMaterial, renderNativeComposite } from './native-composite.mjs';

test('MSAA blit preserves transparent pixels without blending coverage twice', () => {
  const texture = new THREE.Texture();
  const material = nativeBlitMaterial(texture);
  assert.equal(material.map, texture);
  assert.equal(material.transparent, true);
  assert.equal(material.blending, THREE.NoBlending);
  assert.equal(material.depthWrite, false);
  assert.equal(material.toneMapped, false);
  material.dispose(); texture.dispose();
});

for (const samples of [0, 2, 4]) {
  test(`render clears transparent and restores renderer state with samples=${samples}`, () => {
    let target = 'previous', alpha = 1;
    const frames = [];
    const gl = {
      getRenderTarget: () => target, getClearAlpha: () => alpha,
      setRenderTarget: (value) => { target = value; },
      setClearAlpha: (value) => { alpha = value; },
      clear: () => assert.equal(alpha, 0),
      render: (scene) => frames.push([target, alpha, scene]),
    };
    renderNativeComposite(gl, { samples, target: 'offscreen', scene: 'blit' }, 'model', {});
    assert.deepEqual(frames, samples === 0 ? [[null, 0, 'model']] : [['offscreen', 0, 'model'], [null, 0, 'blit']]);
    assert.equal(target, 'previous'); assert.equal(alpha, 1);
  });
}
