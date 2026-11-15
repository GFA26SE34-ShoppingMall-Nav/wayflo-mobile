import { test } from 'node:test';
import assert from 'node:assert/strict';
import { frameBatcher } from './frame-batcher.mjs';
test('pointer burst draws latest state once per frame; disposal cancels work', () => {
  let pending, draws = 0, latest = 0, painted;
  const batch = frameBatcher(() => { draws++; painted = latest; }, cb => {pending=cb; return 1;}, () => {pending=null;});
  for (let i=0;i<100;i++) {latest=i; batch.schedule();}
  pending();
  assert.equal(draws,1);
  assert.equal(painted,99);
  batch.schedule();
  batch.dispose();
  assert.equal(pending,null);
});
