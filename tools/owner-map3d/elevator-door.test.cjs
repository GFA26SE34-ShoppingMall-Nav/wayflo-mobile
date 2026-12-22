const {test}=require('node:test');
const assert=require('node:assert/strict');
const {buildSync}=require('esbuild');
const {resolve}=require('node:path');
const code=buildSync({stdin:{contents:`export * from './elevator-model';
  export * from './elevator-route'; export {roundFloorRoute} from './rounded-route.mjs';`,resolveDir:resolve(__dirname)},bundle:true,write:false,platform:'node',format:'cjs',external:['three']}).outputFiles[0].text;
const mod={exports:{}};
new Function('require','module','exports',code)(require,mod,mod.exports);
const {elevatorShafts,cabinFit,elevatorApproaches,withElevatorApproach,roundFloorRoute}=mod.exports;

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

test('the approach rounds the turn and ends on the corridor side of the published door',()=>{
  const levels = ['low','high'].map((floorId,i)=>({floorId,elevation:4*i,
    spaces:[{...lift(`lift-${i}`),anchorX:47.8,anchorY:39.1}],structure:{solids:{features:[]},columns:{features:[]},openings:{features:[
      {...door,properties:{spaceAId:`lift-${i}`,spaceBId:`hall-${i}`}},
    ]}}}));
  const wait = [47.5,36.15];
  const legs=[{floorId:'high',points:[[52,36.15],wait]},{floorId:'low',points:[wait,[40,36.15]]}];
  const transitions=[{type:'elevator',afterLeg:0,fromFloorId:'high',toFloorId:'low'}];
  const stops=levels.map(({floorId},i)=>({connectorId:'main',floorId,spaceId:`hall-${i}`,point:wait}));
  const approaches=elevatorApproaches(levels,legs,transitions,stops);
  const target=[(47.1+48.5)/2,36.775-0.12];
  assert.deepEqual(approaches,[{floorId:'high',stop:wait,door:target}]);
  const path=withElevatorApproach(legs[0].points,'high',approaches);
  const curve=roundFloorRoute(path,levels[1]);
  assert.deepEqual(curve.at(-1),target);
  assert.ok(curve.length>path.length);
  assert.ok(curve.every(([,y])=>y<36.775));
  assert.equal(withElevatorApproach(legs[1].points,'low',approaches),legs[1].points);
  assert.equal(elevatorApproaches(levels,legs,transitions,[stops[0],{...stops[1],connectorId:'other'}]).length,0);
  assert.equal(elevatorApproaches(levels.map(level=>({...level,structure:{}})),legs,transitions,stops).length,0);
});
