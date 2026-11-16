// Keep the current level between thresholds to avoid flicker while pinching.
export function detailedDoors(distance, threshold, current) {
  if (threshold == null) return true;
  return current ? distance < threshold * 1.15 : distance < threshold * 0.85;
}
