// Preserve depth precision in overview, without clipping details when inside
// the building. Bounds are expressed in Three's Y-up world coordinates.
export function cameraDepthRange(position, distance, frame) {
  const dx = Math.max(frame.minX-position.x, 0, position.x-frame.maxX);
  const dy = Math.max(frame.bottom-position.y, 0, position.y-frame.topY);
  const dz = Math.max(-frame.maxY-position.z, 0, position.z+frame.minY);
  const outside = Math.hypot(dx,dy,dz);
  return {
    near: Math.max(0.015, Math.min(distance*0.01, 2, outside*0.25)),
    far: Math.max(20, distance + frame.reach*2 + frame.topY-frame.bottom + 10),
  };
}
