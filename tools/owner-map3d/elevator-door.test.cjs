const {test}=require('node:test');
const assert=require('node:assert/strict');
const {buildSync}=require('esbuild');
const {resolve}=require('node:path');
const code=buildSync({entryPoints:[resolve(__dirname,'elevator-model.ts')],bundle:true,write:false,platform:'node',format:'cjs',external:['three']}).outputFiles[0].text;
const mod={exports:{}};
new Function('require','module','exports',code)(require,mod,mod.exports);
const {elevatorShafts,cabinFit}=mod.exports;

const ring=[[46.17,36.77],[49.42,36.77],[49.42,41.42],[46.17,41.42],[46.17,36.77]];
const lift=(id)=>({spaceId:id,spaceType:'lift_shaft',geometry:{type:'Polygon',coordinates:[ring]}});
const door={geometry:{type:'LineString',coordinates:[[47.1,36.775],[48.5,36.775]]},properties:{spaceAId:'lift-1',spaceBId:'hall'}};

test('a lift cabin faces the door drawn on its shaft, pressed to the door',()=>{
  const [shaft]=elevatorShafts([{floorId:'t1',elevation:0,spaces:[lift('lift-1')],structure:{openings:{features:[door]}}}],1,new Set(['t1']));
  assert.ok(Math.abs(shaft.angle+Math.PI/2)<1e-9,'door at -y: the cabin turns to -y');
  assert.ok(Math.abs(shaft.front-(shaft.y-36.775))<1e-9);
  const fit=cabinFit(shaft);
  assert.ok(fit.y<shaft.y&&Math.abs(fit.x-shaft.x)<1e-9,'the cabin moves toward the door');
});

test('a lift with no door drawn keeps the fixed heading',()=>{
  const [shaft]=elevatorShafts([{floorId:'t1',elevation:0,spaces:[lift('lift-1')]}],1,new Set(['t1']));
  assert.ok(Math.abs(shaft.angle-Math.PI/2)<1e-9);
  assert.equal(shaft.front,undefined);
  const fit=cabinFit(shaft);
  assert.equal(fit.x,shaft.x);assert.equal(fit.y,shaft.y);
});
