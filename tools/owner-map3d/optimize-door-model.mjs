import { readFileSync, writeFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { resolve } from 'node:path';
import { MeshoptSimplifier } from 'three/examples/jsm/libs/meshopt_simplifier.module.js';

// Offline only: preserve the original catalog/materials/UVs and simplify only
// the repeated closed-door metal mesh with a bounded geometric error.
export async function optimizeDoorBuffer(buffer) {
  await MeshoptSimplifier.ready;
  const jsonLength = buffer.readUInt32LE(12);
  const model = JSON.parse(buffer.subarray(20,20+jsonLength));
  const binary = buffer.subarray(28+jsonLength);
  const chunks = [binary];
  let length = binary.length;
  const readAccessor = index => {
    const attr=model.accessors[index],view=model.bufferViews[attr.bufferView];
    const size=attr.type==='VEC3'?3:1;
    const bytes=attr.componentType===5123?2:4;
    const result=attr.componentType===5126?new Float32Array(attr.count*size):new Uint32Array(attr.count*size);
    const data=new DataView(binary.buffer,binary.byteOffset,binary.length);
    for(let i=0;i<attr.count;i++)for(let axis=0;axis<size;axis++){
      const offset=(view.byteOffset??0)+(attr.byteOffset??0)+i*(view.byteStride??size*bytes)+axis*bytes;
      result[i*size+axis]=attr.componentType===5126?data.getFloat32(offset,true):bytes===2?data.getUint16(offset,true):data.getUint32(offset,true);
    }
    return result;
  };
  const root=model.nodes.findIndex(node=>['Glass Door','Glass_Door'].includes(node.name));
  if(root<0)throw new Error('Closed glass door is missing');
  const stats=[];
  const visited=new Set();
  const visit=index=>{
    if(visited.has(index))return;visited.add(index);
    const node=model.nodes[index];
    if(node.mesh!=null)for(const primitive of model.meshes[node.mesh].primitives){
      if(primitive.indices==null)continue;
      const original=readAccessor(primitive.indices);
      if(original.length<3000)continue; // retain thin glass and small details
      const [indices,error]=MeshoptSimplifier.simplify(original,readAccessor(primitive.attributes.POSITION),3,3600,0.001,['LockBorder']);
      if(error>0.001||indices.length>=original.length)continue;
      const padding=(4-length%4)%4;
      const bytes=Buffer.from(indices.buffer,indices.byteOffset,indices.byteLength);
      const viewIndex=model.bufferViews.length;
      model.bufferViews.push({buffer:0,byteOffset:length+padding,byteLength:bytes.length,target:34963});
      primitive.indices=model.accessors.length;
      model.accessors.push({bufferView:viewIndex,componentType:5125,count:indices.length,type:'SCALAR'});
      chunks.push(Buffer.alloc(padding),bytes);length+=padding+bytes.length;
      stats.push({before:original.length/3,after:indices.length/3,error});
    }
    for(const child of node.children??[])visit(child);
  };
  visit(root);
  model.buffers=[{byteLength:length}];
  const json=Buffer.from(JSON.stringify(model));
  const paddedJson=Buffer.concat([json,Buffer.alloc((4-json.length%4)%4,0x20)]);
  const paddedBin=Buffer.concat([...chunks,Buffer.alloc((4-length%4)%4)]);
  const header=Buffer.alloc(20),binHeader=Buffer.alloc(8);
  header.write('glTF');header.writeUInt32LE(2,4);header.writeUInt32LE(28+paddedJson.length+paddedBin.length,8);
  header.writeUInt32LE(paddedJson.length,12);header.write('JSON',16);
  binHeader.writeUInt32LE(paddedBin.length,0);binHeader.write('BIN',4);
  return {buffer:Buffer.concat([header,paddedJson,binHeader,paddedBin]),stats};
}

if(process.argv[1]&&resolve(process.argv[1])===fileURLToPath(import.meta.url)){
  const source=new URL('../../assets/owner_map3d/models/glass-doors.js',import.meta.url);
  const target=new URL('../../assets/owner_map3d/models/glass-doors-mobile.js',import.meta.url);
  const bytes=Buffer.from(readFileSync(source,'utf8').match(/= "([^"]+)/)[1],'base64');
  const result=await optimizeDoorBuffer(bytes);
  writeFileSync(target,`// Derived from Glass Doors by carlcapu9; see glass-doors.LICENSE.txt.\n(window.WayFloFixtureBytes ??= {})["glass-doors"] = "${result.buffer.toString('base64')}";\n`);
  console.log(JSON.stringify(result.stats));
}
