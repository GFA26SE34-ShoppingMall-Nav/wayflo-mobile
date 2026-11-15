import {test} from 'node:test';
import assert from 'node:assert/strict';
import {cameraDepthRange} from './camera-depth.mjs';

const frame={minX:0,maxX:100,minY:0,maxY:50,bottom:-1,topY:25,reach:100};
test('overview depth range improves precision while keeping every building corner visible',()=>{
  const p={x:160,y:150,z:200},target={x:50,y:12,z:-25};
  const distance=Math.hypot(p.x-target.x,p.y-target.y,p.z-target.z);
  const range=cameraDepthRange(p,distance,frame);
  assert.ok(range.near>=1,'overview no longer uses the 0.1m near plane');
  assert.ok(range.far/range.near<500,'far/near ratio is bounded for precision');
  for(const x of [0,100])for(const y of [-1,25])for(const z of [-50,0]){
    const corner=Math.hypot(p.x-x,p.y-y,p.z-z);
    assert.ok(corner>range.near&&corner<range.far);
  }
});
test('inside and facade-close cameras retain a near plane suitable for details',()=>{
  const inside=cameraDepthRange({x:50,y:10,z:-25},100,frame);
  assert.equal(inside.near,.015);
  const facade=cameraDepthRange({x:100.1,y:10,z:-25},100,frame);
  assert.ok(facade.near<=.02500001);
  const close=cameraDepthRange({x:50,y:10,z:-25},.3,frame);
  assert.ok(close.near<.3/10);
  assert.ok(close.far>frame.reach);
});
