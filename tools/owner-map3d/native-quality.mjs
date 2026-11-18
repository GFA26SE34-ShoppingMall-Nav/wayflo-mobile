// Match the screen at rest, bounded by a phone-sized framebuffer budget.
export function nativeQuality(deviceDpr, width, height) {
  const pixels = Math.max(1, width * height);
  const restingDpr = Math.max(1, Math.min(deviceDpr || 1, 3, Math.sqrt(2400000 / pixels)));
  return { restingDpr, movingDpr: Math.min(restingDpr, 1.75), settleMs: 240 };
}

export function nativeSamples(dpr, restingDpr, maxSamples) {
  return dpr >= restingDpr - 0.01 ? Math.min(4, maxSamples || 0) : 0;
}
