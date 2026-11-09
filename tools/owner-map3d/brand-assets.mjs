// Exact aliases only; never assign a chain's logo to a similarly named shop.
const aliases = Object.freeze({
  adidas: 'adidas', apple: 'apple', 'apple store': 'apple', coach: 'coach',
  'h&m': 'hm', hm: 'hm', "levi's": 'levis', levis: 'levis',
  'massimo dutti': 'massimodutti', nike: 'nike', 'the north face': 'northface',
  'pull&bear': 'pullbear', 'pull & bear': 'pullbear', sephora: 'sephora',
  uniqlo: 'uniqlo', zara: 'zara',
});
export function brandAssetKey(name) {
  return aliases[String(name ?? '').trim().toLowerCase().replace(/\s+/g, ' ')] ?? null;
}
export function brandAssetUrl(name) {
  const file = brandAssetKey(name);
  return file ? `../images/brands/${file}.png` : null;
}
