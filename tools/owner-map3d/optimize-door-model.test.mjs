import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { optimizeDoorBuffer } from './optimize-door-model.mjs';

test('mobile door preserves materials, transforms and vertex data while reducing repeated metal triangles', async () => {
  const script=readFileSync(new URL('../../assets/owner_map3d/models/glass-doors.js',import.meta.url),'utf8');
  const original=Buffer.from(script.match(/= "([^"]+)/)[1],'base64');
  const unpack=b=>{const n=b.readUInt32LE(12);return {json:JSON.parse(b.subarray(20,20+n)),bin:b.subarray(28+n)};};
  const before=unpack(original),result=await optimizeDoorBuffer(original),after=unpack(result.buffer);
  assert.equal(result.buffer.readUInt32LE(8),result.buffer.length,'valid GLB size');
  assert.deepEqual(after.json.materials,before.json.materials);
  assert.deepEqual(after.json.nodes,before.json.nodes);
  assert.deepEqual(after.json.scenes,before.json.scenes);
  assert.deepEqual(after.json.images,before.json.images);
  assert.deepEqual(after.bin.subarray(0,before.bin.length),before.bin,'vertices/normals/UVs/textures stay byte-identical');
  assert.ok(result.stats.length>0);
  for(const stat of result.stats){
    assert.ok(stat.after>0&&stat.after<stat.before*.6);
    assert.ok(stat.error<=.001);
  }
  for(let i=0;i<after.json.meshes.length;i++)for(let p=0;p<after.json.meshes[i].primitives.length;p++){
    const primitive=after.json.meshes[i].primitives[p],old=before.json.meshes[i].primitives[p];
    assert.deepEqual(primitive.attributes,old.attributes);
    assert.equal(primitive.material,old.material);
    if(primitive.indices===old.indices)continue;
    const a=after.json.accessors[primitive.indices],v=after.json.bufferViews[a.bufferView];
    assert.equal(a.componentType,5125);assert.equal(a.count%3,0);
    const vertices=after.json.accessors[primitive.attributes.POSITION].count;
    for(let k=0;k<a.count;k++)assert.ok(after.bin.readUInt32LE(v.byteOffset+k*4)<vertices);
  }
});
