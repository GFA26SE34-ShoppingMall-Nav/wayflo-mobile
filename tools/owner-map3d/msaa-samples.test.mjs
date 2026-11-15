import {test} from 'node:test';
import assert from 'node:assert/strict';
import {msaaSamples} from './msaa-samples.mjs';
test('requests exact 2 samples when supported, otherwise smallest hardware mode', () => {
  assert.equal(msaaSamples([8,4,2]),2);
  assert.equal(msaaSamples([8,4]),4);
  assert.equal(msaaSamples([]),0);
});
