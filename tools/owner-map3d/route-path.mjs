// Display only: preserve backend leg vertices and traversal order. The straight
// segment between floors represents a transfer, not invented stair geometry.
export function routePath(models, legs, spread = 1) {
  const path = [];
  for (const leg of legs) {
    const model = models.find((m) => m.floorId === leg.floorId);
    if (!model) continue;
    for (const [x, y] of leg.points) {
      const point = [x, model.elevation * Math.max(1, spread) + 0.9, -y];
      const previous = path.at(-1);
      if (!previous || Math.hypot(...point.map((v, i) => v - previous[i])) > 1e-6) path.push(point);
    }
  }
  return path;
}
