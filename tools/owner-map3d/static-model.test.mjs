import { test } from 'node:test';
import assert from 'node:assert/strict';
import { BoxGeometry, Box3, Group, Mesh, MeshStandardMaterial, Vector3 } from 'three';
import { batchStaticModel } from './static-model.mjs';

test('static batching reduces submissions without changing visible geometry or bounds', () => {
  const material = new MeshStandardMaterial();
  const source = new Group();
  source.rotation.x = Math.PI / 2;
  source.position.set(4,5,6);
  for (let i=0;i<12;i++) {
    const mesh = new Mesh(new BoxGeometry(1,2,3), material);
    mesh.position.set(i*2,1,2); source.add(mesh);
  }
  source.updateMatrixWorld(true);
  const expected = new Box3().setFromObject(source);
  const batched = batchStaticModel(source);
  assert.equal(batched.object.children.length,1);
  assert.equal(batched.object.children[0].material,material);
  assert.equal(batched.geometries[0].attributes.position.count,12*36);
  const actual = new Box3().setFromObject(batched.object);
  assert.ok(actual.min.distanceTo(expected.min)<1e-5);
  assert.ok(actual.max.distanceTo(expected.max)<1e-5);
  assert.equal(source.children.length,12,'shared animated source stays intact');
  batched.geometries.forEach(g=>g.dispose());
});

test('hidden demonstration meshes stay excluded and materials remain separate', () => {
  const source = new Group();
  const steel = new MeshStandardMaterial(), glass = new MeshStandardMaterial({transparent:true});
  for (const material of [steel,steel,glass]) source.add(new Mesh(new BoxGeometry(),material));
  const hidden = new Group(); hidden.visible=false;
  const demo = new Mesh(new BoxGeometry(100,100,100),steel);hidden.add(demo);source.add(hidden);
  const batched = batchStaticModel(source);
  assert.equal(batched.object.children.length,2);
  assert.equal(batched.geometries.reduce((n,g)=>n+g.attributes.position.count,0),3*36);
  assert.ok(new Box3().setFromObject(batched.object).getSize(new Vector3()).length()<2);
  assert.equal(glass.transparent,true);
  batched.geometries.forEach(g=>g.dispose());
});

test('incompatible UV layouts never lose attributes to fit a batch', () => {
  const source = new Group(),material = new MeshStandardMaterial();
  const a = new BoxGeometry(),b = new BoxGeometry(); b.deleteAttribute('uv');
  source.add(new Mesh(a,material),new Mesh(b,material));
  const batched = batchStaticModel(source);
  assert.equal(batched.object.children.length,2);
  assert.equal(batched.geometries.filter(g=>g.hasAttribute('uv')).length,1);
  batched.geometries.forEach(g=>g.dispose());
});
