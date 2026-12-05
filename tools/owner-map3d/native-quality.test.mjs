import { test } from 'node:test';
import assert from 'node:assert/strict';
import { nativeQuality, nativeSamples } from './native-quality.mjs';

test('Redmi renders at screen resolution when still and bounded resolution while moving', () => {
  const p=nativeQuality(2.75,392,751);
  assert.equal(p.restingDpr,2.75);
  assert.equal(p.movingDpr,1.75);
  assert.equal(nativeSamples(p.restingDpr,p.restingDpr,4),4);
  assert.equal(nativeSamples(p.movingDpr,p.restingDpr,4),0);
});
test('framebuffer budget and multisampling respect large screens and GPU limits', () => {
  for(const [dpr,w,h] of [[4,1200,1800],[2,800,600],[1,392,751]]){
    const p=nativeQuality(dpr,w,h);
    assert.ok(p.restingDpr<=dpr);
    assert.ok(p.restingDpr*p.restingDpr*w*h<=2400001);
    assert.ok(p.movingDpr<=p.restingDpr);
    assert.equal(nativeSamples(p.restingDpr,p.restingDpr,2),2);
    assert.equal(nativeSamples(p.restingDpr,p.restingDpr,0),0);
  }
});

test('motion restores original clarity and settles promptly to full idle detail', () => {
 const p=nativeQuality(2.75,392,751);
 assert.equal(p.restingDpr,2.75);
 assert.equal(p.movingDpr,1.75);
 assert.equal(p.settleMs,240);
 assert.equal(nativeSamples(p.movingDpr,p.restingDpr,4),0);
 assert.equal(nativeSamples(p.restingDpr,p.restingDpr,4),4);
 const low=nativeQuality(1,392,751);
 assert.equal(low.movingDpr,1);
});
