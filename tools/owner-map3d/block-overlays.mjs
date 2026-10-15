// Geometry is local to the published floor. Respect its offsets and display
// elevation; never place a closure on an invented floor or coordinate.
export function blockOverlays(models, blocks, spread = 1, selectedFloorId = null) {
  const result = [];
  for (const block of blocks) {
    const model = models.find((m) => m.floorId === block.floorId);
    if (!model || (selectedFloorId && model.floorId !== selectedFloorId)) continue;
    const [dx, dy] = model.offset ?? [0, 0];
    const elevation = model.elevation * Math.max(1, spread) + 1.05;
    const point = (p) => [p[0] + dx, elevation, -(p[1] + dy)];
    const g = block.geometry;
    const valid = (p) => Array.isArray(p) && p.length >= 2 && Number.isFinite(p[0]) && Number.isFinite(p[1]);
    const raw = g?.type === 'Polygon' ? [g.coordinates] : g?.type === 'MultiPolygon' && Array.isArray(g.coordinates) ? g.coordinates : [];
    const polygons = raw.filter((rings) => Array.isArray(rings) && rings.length && rings.every((ring) => Array.isArray(ring) && ring.length >= 4 && ring.every(valid)));
    const lines = g?.type === 'LineString' && Array.isArray(g.coordinates) && g.coordinates.length > 1 && g.coordinates.every(valid) ? [g.coordinates.map(point)] : polygons.flatMap((rings) => rings.map((ring) => ring.map(point)));
    const points = g?.type === 'Point' && valid(g.coordinates) ? [point(g.coordinates)] : [];
    if (!polygons.length && !lines.length && !points.length) continue;
    result.push({ id: block.id, label: block.label, elevation,
      polygons: polygons.map((rings) => rings.map((ring) => ring.map(([x, y]) => [x + dx, y + dy]))),
      lines, points,
    });
  }
  return result;
}
