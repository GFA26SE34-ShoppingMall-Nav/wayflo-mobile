const {test}=require('node:test');
const assert=require('node:assert/strict');
const {buildSync}=require('esbuild');
const {resolve}=require('node:path');
const THREE=require('three');
const code=buildSync({entryPoints:[resolve(__dirname,'static-elevator-model.ts')],bundle:true,write:false,platform:'node',format:'cjs',external:['three']}).outputFiles[0].text;
const moduleUnderTest={exports:{}};
new Function('require','module','exports',code)(require,moduleUnderTest,moduleUnderTest.exports);

test('whole-stack batching preserves all floor landings and different shaft transforms',()=>{
  const scene=new THREE.Group(),root=new THREE.Group();root.name='GLTF_SceneRootNode';scene.add(root);
  const steel=new THREE.MeshStandardMaterial();steel.name='Metal';
  for(const name of ['ElevatorCage_11','ElevatorOutsideArmature_3']){
    const group=new THREE.Group();group.name=name;
    for(let i=0;i<8;i++)group.add(new THREE.Mesh(new THREE.BoxGeometry(2,3,1),steel));
    root.add(group);
  }
  const demo=new THREE.Mesh(new THREE.BoxGeometry(1000,1000,1000),steel);demo.name='Wall_2';root.add(demo);
  const shafts=[
    {id:'a',kind:'lift',x:0,y:0,angle:0,length:4,width:4,landings:[{floorId:'g',z:0},{floorId:'1',z:11},{floorId:'2',z:22}]},
    {id:'b',kind:'lift',x:15,y:10,angle:Math.PI/2,length:4,width:3,landings:[{floorId:'x',z:5},{floorId:'y',z:16}]},
  ];
  const moving=moduleUnderTest.exports.prepareStaticElevatorStack(scene,shafts,true);
  assert.equal(moving.cars.length,2,'moving cabins remain separate from fixed landings');
  assert.deepEqual(moving.cars.map(car=>car.object.position.z),[0,5]);
  assert.equal(moving.geometries.reduce((n,g)=>n+g.attributes.position.count/3,0),792);
  moving.geometries.forEach(g=>g.dispose());moving.materials.forEach(m=>m.dispose());
  const baked=moduleUnderTest.exports.prepareStaticElevatorStack(scene,shafts);
  assert.equal(baked.object.children.length,3,'one batch each for steel, rails and glass');
  const triangles=baked.geometries.reduce((n,g)=>n+g.attributes.position.count/3,0);
  assert.equal(triangles,792,'all 7 cabin/landing models and 10 shaft/rail boxes are retained');
  const bounds=new THREE.Box3().setFromObject(baked.object);
  assert.ok(Math.abs(bounds.max.z-25.55)<1e-4);
  assert.ok(Math.abs(bounds.min.z)<1e-4);
  assert.ok(bounds.max.x>16&&bounds.max.x<17);
  assert.ok(bounds.max.y>11&&bounds.max.y<12);
  assert.equal(root.children.length,3,'shared source scene remains untouched');
  assert.equal(steel.name,'Metal');
  baked.geometries.forEach(g=>g.dispose());baked.materials.forEach(m=>m.dispose());
});
