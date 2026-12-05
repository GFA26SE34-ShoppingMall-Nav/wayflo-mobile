import { routePersonAngle } from './route-person.mjs';
import test from 'node:test';
import assert from 'node:assert/strict';
import { eventPlacements } from './event-placements.ts';
import { eventModel, eventFit, eventStand } from './event-models.ts';
import { personModel } from './person-model.ts';
const now = Date.parse('2026-12-04T12:00:00Z');
const event = { id: 'real-event', title: 'From API', endTime: '2026-12-05T12:00:00Z', status: 'APPROVED', poiIds: ['shop'] };
const room = { spaceId: 'room', floorId: 'floor', poiId: 'shop', anchorX: 3, anchorY: 3, geometry: { type: 'Polygon', coordinates: [[[0,0],[8,0],[8,6],[0,6],[0,0]]] } };
test('a positioned hall event matches its published space, never an unrelated POI', () => {
 const hall = { ...room, spaceId: 'hall', poiId: null, spaceType: 'lobby' };
 const placed = eventPlacements([{ ...event, place: { spaceId: 'hall', floorId: 'floor' } }], [room, hall], now);
 assert.deepEqual(placed.map(p => p.spaceId), ['hall']);
 assert.equal(eventStand(placed[0], [hall], []).venue, 'hall');
 assert.equal(eventStand(eventPlacements([event], [room], now)[0], [room], []).venue, 'store');
});
test('events group by venue and exclude missing, expired, invalid or cancelled placements', () => {
 assert.equal(eventPlacements([event, { ...event, id:'other' }], [room], now)[0].events.length, 2);
 assert.deepEqual(eventPlacements([{ ...event, place: { spaceId:'missing' } }], [room], now), []);
 for (const change of [{status:'CANCELLED'}, {endTime:'bad'}, {endTime:'2020-01-01'}, {endTime:null}])
   assert.deepEqual(eventPlacements([{...event,...change}], [room], now), []);
 assert.deepEqual(eventPlacements([{...event,place:{spaceId:'room',floorId:'other'}}],[room],now),[]);
});
test('kiosk models are cached merged finite geometry and fit actual room dimensions', () => {
 for (const venue of ['store','hall']) {
  const model = eventModel(venue);
  assert.equal(eventModel(venue),model);
  assert.ok(model.solid.attributes.position.count > 0);
  assert.ok(Array.from(model.solid.attributes.position.array).every(Number.isFinite));
  const fit = eventFit(room.geometry,3,3,model,venue,{x:3,y:0});
  assert.ok(fit.scale > 0 && Number.isFinite(fit.angle));
 }
 assert.ok(personModel().attributes.position.count > 0);
});

test('person faces the next distinct API coordinate without a fabricated heading', () => {
 assert.equal(routePersonAngle([[0,0],[0,0],[0,-4]]), 0);
 assert.equal(routePersonAngle([[0,0],[4,0]]), Math.PI/2);
 assert.equal(routePersonAngle([[0,0],[0,4]]), Math.PI);
 assert.equal(routePersonAngle([]),0);
});
