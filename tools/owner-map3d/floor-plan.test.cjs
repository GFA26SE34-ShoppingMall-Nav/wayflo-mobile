const { test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const React = require('react');
const { renderToStaticMarkup } = require('react-dom/server');
const { buildSync } = require('esbuild');

test('web SVG plan renders POI images at full view and preserves route vertices', () => {
  const compiled = buildSync({
    entryPoints: [path.join(__dirname, 'FloorPlanView.tsx')], bundle: true,
    write: false, platform: 'node', format: 'cjs', jsx: 'automatic',
    external: ['react', 'react-dom', 'react/jsx-runtime'],
  }).outputFiles[0].text;
  const module = { exports: {} };
  new Function('require', 'module', 'exports', compiled)(require, module, module.exports);
  const empty = { type: 'FeatureCollection', features: [] };
  const html = renderToStaticMarkup(React.createElement(module.exports.default, {
    bounds: [0,0,100,80], label: 'Test floor',
    spaces: [{ spaceId: 'room', poiId: 'store', poiName: 'Store', anchorX: 50, anchorY: 40,
      geometry: { type: 'Polygon', coordinates: [[[45,35],[55,35],[55,45],[45,35]]] } },
      { spaceId: 'kiosk-space', kioskId: 'k1', kioskName: 'Kiosk sảnh chính',
        anchorX: 20, anchorY: 20,
        geometry: { type: 'Point', coordinates: [20,20] } }],
    poiImages: { store: 'data:image/png;base64,AA==' },
    structure: { solids: empty, columns: empty, openings: empty },
    route: [[[1,2],[4,2],[4,9]]],
    pins: [{ x:1,y:2,color:'#16a34a',text:'A' }],
  }));
  assert.match(html, /<svg/);
  assert.match(html, /M1 -2L4 -2L4 -9/);
  assert.match(html, /#1664FF/);
  assert.match(html, />A<\/text>/);
  assert.match(html, /<img src="data:image\/png;base64,AA=="/);
  assert.match(html, /class="wayflo-poi-name">Store<\/span>/);
  assert.match(html, /data-poi-of="kiosk-space"/);
  assert.match(html, /class="wayflo-poi-name">Kiosk sảnh chính<\/span>/);
  assert.match(html, /data:image\/svg\+xml/);
  assert.doesNotMatch(html, /NaN|undefined|#f97316/);
});
