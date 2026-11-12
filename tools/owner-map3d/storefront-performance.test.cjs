const {test}=require('node:test');
const assert=require('node:assert/strict');
const {buildSync}=require('esbuild');
const THREE=require('three');
const {resolve}=require('node:path');
const code=buildSync({entryPoints:[resolve(__dirname,'storefront-doors.ts')],bundle:true,write:false,platform:'node',format:'cjs',external:['three']}).outputFiles[0].text;
const compiled={exports:{}};
new Function('require','module','exports',code)(require,compiled,compiled.exports);

test('prepared glass avoids transmission scene passes while preserving source asset and shape',()=>{
  const scene=new THREE.Group(),variant=new THREE.Group();variant.name='Glass_Door';scene.add(variant);
  const glass=new THREE.MeshPhysicalMaterial({color:'#bfe3f6',transmission:.767,transparent:true,opacity:.8});
  const mesh=new THREE.Mesh(new THREE.BoxGeometry(2,.05,3),glass);variant.add(mesh);
  const prepared=compiled.exports.prepareGlassDoorModel(scene),material=prepared.parts[0].material;
  assert.equal(material.transmission,0);
  assert.equal(material.transparent,true);assert.equal(material.depthWrite,false);
  assert.equal(material.forceSinglePass,true);assert.ok(material.opacity<=.38);
  assert.equal(material.color.getHex(),glass.color.getHex());
  assert.equal(glass.transmission,.767,'original asset is unchanged');
  assert.equal(prepared.parts[0].geometry.attributes.position.count,mesh.geometry.attributes.position.count);
  assert.ok(prepared.width>0&&prepared.height>0);
  prepared.parts.forEach(p=>{p.geometry.dispose();p.material.dispose()});
});
