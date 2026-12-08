const { test } = require('node:test');
const assert = require('node:assert/strict');
const { buildSync } = require('esbuild');
const compiled = buildSync({
  stdin: { contents: 'export { fixturesOf } from "./fixtures"; export { escalatorConnections, escalatorOriginsBelow, escalatorLaneLayout } from "./escalator-layout";', resolveDir: __dirname },
  bundle: true, write: false, platform: 'node', format: 'cjs',
}).outputFiles[0].text;
const subject = { exports: {} };
new Function('require', 'module', 'exports', compiled)(require, subject, subject.exports);
const { fixturesOf, escalatorConnections, escalatorOriginsBelow, escalatorLaneLayout } = subject.exports;

test('escalator lanes fill the CAD width without overlapping', () => {
  for (const width of [2.175, 4.35]) {
    const lanes = escalatorLaneLayout(width);
    const left = lanes[0].offset - lanes[0].width / 2;
    const right = lanes.at(-1).offset + lanes.at(-1).width / 2;
    assert.ok(Math.abs(right - left - (width - 0.08)) < 1e-9);
    if (lanes.length === 2) assert.ok(lanes[0].offset + lanes[0].width / 2 < lanes[1].offset - lanes[1].width / 2);
  }
});
const room = (id, x, y0, y1, type = 'escalator') => ({
  spaceId: id, spaceType: type,
  geometry: { type: 'Polygon', coordinates: [[[x,y0],[x+2.175,y0],[x+2.175,y1],[x,y1],[x,y0]]] },
});

test('published CAD split at the middle floor produces four continuous lanes per level', () => {
  const xs = [33.875, 36.05, 61.775, 63.95];
  const original = xs.flatMap((x, i) => [room(`mid-${i}-a`,x,17.375,25),room(`mid-${i}-b`,x,25,32.625)]);
  const before = JSON.stringify(original);
  const middle = fixturesOf(original);
  assert.equal(middle.length, 4);
  assert.equal(JSON.stringify(original), before, 'backend geometry is unchanged');
  for (const lane of middle) {
    assert.ok(Math.abs(lane.length - 15.25) < 0.001);
    assert.ok(Math.abs(lane.y - 25) < 0.001);
  }
  const bottom = fixturesOf(xs.map((x,i) => room(`bottom-${i}`,x,17.375,32.5)));
  const top = fixturesOf(xs.map((x,i) => room(`top-${i}`,x,17.375,32.625)));
  const links = escalatorConnections([
    { elevation:10,items:top }, { elevation:0,items:bottom }, { elevation:5,items:middle },
  ], 2.2);
  assert.equal(Object.keys(links.rises).length, 8);
  for (const item of [...bottom,...middle]) assert.equal(links.rises[item.id],11);
  assert.deepEqual(new Set(links.landings),new Set(top.map(item=>item.id)));
});

test('parallel lanes, separated pieces and different fixture kinds never merge', () => {
  assert.equal(fixturesOf([room('a',0,0,8),room('b',2.175,0,8)]).length,2);
  assert.equal(fixturesOf([room('a',0,0,8),room('b',0,9,17)]).length,2);
  assert.equal(fixturesOf([room('a',0,0,8),room('b',0,8,16,'lift_shaft')]).length,2);
  assert.equal(fixturesOf([room('a',0,0,8),room('b',0,0,8)]).length,2);
});

test('missing upper floors and invalid elevations do not invent a connection', () => {
  const items = fixturesOf([room('a',0,0,8)]);
  assert.deepEqual(escalatorConnections([{ elevation:0,items }],2.2),{ rises:{},landings:[] });
  assert.deepEqual(escalatorConnections([{ elevation:0,items },{ elevation:0,items }],2.2),{ rises:{},landings:[] });
  assert.deepEqual(escalatorConnections([{ elevation:0,items },{ elevation:5,items:fixturesOf([room('b',20,0,8)]) }],2.2),{ rises:{},landings:[] });
});

test('terminal landings disappear only after the detailed model is available', async () => {
  const { fallbackFixtures } = await import('./escalator-visibility.mjs');
  const items = [{id:'landing',kind:'escalator'},{id:'unlinked',kind:'escalator'}];
  assert.deepEqual(fallbackFixtures(items,{},false,false,['landing']),items);
  assert.deepEqual(fallbackFixtures(items,{},false,true,['landing']),[items[1]]);
});

test('upper-only guidance retains the actual escalator from the hidden lower floor', () => {
 const levels = [
  {floorId:'lower',elevation:0,items:fixturesOf([room('lower-lane',0,0,12)])},
  {floorId:'upper',elevation:5,items:fixturesOf([room('upper-lane',0,0,12)])},
 ];
 const before = JSON.stringify(levels);
 const origins = escalatorOriginsBelow(levels,new Set(['upper']),2.8);
 assert.equal(origins.length,1);
 assert.equal(origins[0].floorId,'lower');
 assert.equal(origins[0].z,0);
 assert.equal(origins[0].item.id,'lower-lane');
 assert.equal(JSON.stringify(levels),before);
 assert.deepEqual(escalatorOriginsBelow(levels,new Set(['lower','upper']),2.8),[]);
 assert.deepEqual(escalatorOriginsBelow(levels,new Set(['lower']),2.8),[]);
 assert.deepEqual(escalatorOriginsBelow([levels[1]],new Set(['upper']),2.8),[]);
});

test('an escalator rises away from its landing on this floor', () => {
  const landed = (id, x, at) => ({ ...room(id, x, 0, 12), landing: { at: [x + 1, at], role: 'board' } });
  const [south, north, plain] = fixturesOf([landed('south', 0, 0), landed('north', 4, 12), room('plain', 8, 0, 12)]);
  assert.ok(Math.sin(south.angle) > 0.99);
  assert.ok(Math.sin(north.angle) < -0.99);
  assert.ok(Math.sin(plain.angle) > 0.99);
  const [merged] = fixturesOf([room('a', 0, 0, 6), { ...room('b', 0, 6, 12), landing: { at: [1, 12], role: 'board' } }]);
  assert.equal(merged.length, 12);
  assert.ok(Math.sin(merged.angle) < -0.99);
});

test('a stacked lane on the middle floor rises from the foot of its own escalator, whatever the piece order', () => {
  const foot = { ...room('L2:space:obstacle:11', 63.95, 17.375, 25), landing: { at: [65.066, 17.375], role: 'arrive' } };
  const top = { ...room('L2:space:obstacle:10', 63.95, 25, 32.625), landing: { at: [65.066, 32.625], role: 'board' }, landingAtTop: true };
  for (const order of [[top, foot], [foot, top]]) {
    const [lane] = fixturesOf(order);
    assert.ok(Math.abs(lane.length - 15.25) < 0.001);
    assert.ok(Math.sin(lane.angle) > 0.99);
  }
  const [alone] = fixturesOf([top]);
  assert.ok(Math.sin(alone.angle) > 0.99);
});
