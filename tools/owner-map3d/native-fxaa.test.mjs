import {test} from 'node:test';
import assert from 'node:assert/strict';
import {Color} from 'three';
import {createNativeFxaa,sizeNativeFxaa,renderNativeFxaa} from './native-fxaa.mjs';

function renderer(failOn){
  let colorTarget,target='previous',alpha=.25,color=new Color('#123456');
  const calls=[],clears=[];
  return {calls,clears,autoClear:true,info:{autoReset:true,render:{calls:0},reset(){this.render.calls=0;}},
    getRenderTarget:()=>target,setRenderTarget:value=>{target=value},
    getClearAlpha:()=>alpha,getClearColor:value=>value.copy(color),
    setClearColor:(value,a)=>{color=new Color(value);alpha=a;colorTarget=target},clear(){clears.push([target,colorTarget])},
    render(scene,camera){calls.push([target,scene,camera]);this.info.render.calls+=scene==='building'?5:1;if(scene===failOn)throw new Error('render failed');},
    state:()=>({target,alpha,color:color.getHexString()}),
  };
}
test('FXAA uses one building render plus one filter and preserves renderer state/counters',()=>{
  const r=createNativeFxaa(),gl=renderer();
  sizeNativeFxaa(r,490,938);
  assert.equal(r.target.width,490);assert.equal(r.target.height,938);
  assert.equal(r.target.samples,0);
  assert.equal(r.material.uniforms.resolution.value.x,1/490);
  renderNativeFxaa(gl,r,'building','camera');
  assert.deepEqual(gl.calls.map(c=>c[1]),['building',r.scene]);
  assert.deepEqual(gl.calls.map(c=>c[0]),[r.target,null]);
  assert.ok(gl.clears.every(([target,colorTarget])=>target===colorTarget),'clear color encoding is selected after binding each framebuffer');
  assert.equal(gl.info.render.calls,6,'both passes are counted, not a second building render');
  assert.deepEqual(gl.state(),{target:'previous',alpha:.25,color:'123456'});
  assert.equal(gl.autoClear,true);assert.equal(gl.info.autoReset,true);
  r.target.dispose();r.material.dispose();r.geometry.dispose();
});
test('failed rendering still restores the caller framebuffer, clear state and counters policy',()=>{
  const r=createNativeFxaa(),gl=renderer('building');
  assert.throws(()=>renderNativeFxaa(gl,r,'building','camera'),/render failed/);
  assert.deepEqual(gl.state(),{target:'previous',alpha:.25,color:'123456'});
  assert.equal(gl.autoClear,true);assert.equal(gl.info.autoReset,true);
  r.target.dispose();r.material.dispose();r.geometry.dispose();
});

test('stationary MSAA bypasses softening and sample changes reallocate framebuffer',()=>{
  const r=createNativeFxaa();let disposals=0;
  r.target.addEventListener('dispose',()=>disposals++);
  sizeNativeFxaa(r,1078,2065,4);
  assert.equal(r.target.samples,4);
  assert.equal(r.material.uniforms.useFxaa.value,false);
  const before=disposals;
  sizeNativeFxaa(r,1078,2065,0);
  assert.equal(disposals,before+1);
  assert.equal(r.material.uniforms.useFxaa.value,true);
  r.target.dispose();r.material.dispose();r.geometry.dispose();
});
