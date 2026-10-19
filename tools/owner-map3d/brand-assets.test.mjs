import test from 'node:test';
import assert from 'node:assert/strict';
import { existsSync } from 'node:fs';
import { brandAssetUrl } from './brand-assets.mjs';
test('map brands use bundled assets and exact aliases', () => {
  for (const brand of ['Nike', 'ADIDAS', ' H&M ', 'Uniqlo', 'Zara', 'Apple Store']) {
    const path = brandAssetUrl(brand);
    assert.ok(path);
    assert.ok(existsSync(new URL(`../../assets/owner_map3d/${path}`, import.meta.url)));
  }
  assert.equal(brandAssetUrl('Nike Coffee'), null);
  assert.equal(brandAssetUrl('Unknown'), null);
});
