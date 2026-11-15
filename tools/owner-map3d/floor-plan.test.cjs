const { test } = require('node:test');
const assert = require('node:assert/strict');
const path = require('node:path');
const React = require('react');
const { renderToStaticMarkup } = require('react-dom/server');
const { buildSync } = require('esbuild');

test('web SVG plan renders visitor data without optional walls and preserves route vertices', () => {
  const compiled = buildSync({
    entryPoints: [path.join(__dirname, 'FloorPlanView.tsx')], bundle: true,
    write: false, platform: 'node', format: 'cjs', jsx: 'automatic',
    external: ['react', 'react-dom', 'react/jsx-runtime'],
  }).outputFiles[0].text;
  const module = { exports: {} };
  new Function('require', 'module', 'exports', compiled)(require, module, module.exports);
  const empty = { type: 'FeatureCollection', features: [] };
  const html = renderToStaticMarkup(React.createElement(module.exports.default, {
    bounds: [0,0,100,80], spaces: [], label: 'Test floor',
    structure: { solids: empty, columns: empty, openings: empty },
    route: [[[1,2],[4,2],[4,9]]],
    pins: [{ x:1,y:2,color:'#16a34a',text:'A' }],
  }));
  assert.match(html, /<svg/);
  assert.match(html, /M1 -2L4 -2L4 -9/);
  assert.match(html, /#1664FF/);
  assert.match(html, />A<\/text>/);
  assert.doesNotMatch(html, /NaN|undefined|#f97316/);
});
