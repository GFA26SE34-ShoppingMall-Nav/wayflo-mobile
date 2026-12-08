import type { EndedFixture, Fixture } from "./fixtures";

// Fill the measured CAD width while keeping a small seam between independent lanes.
export function escalatorLaneLayout(footprintWidth: number) {
  const count = footprintWidth >= 3.2 ? 2 : 1;
  const pitch = footprintWidth / count;
  const width = pitch - 0.08;
  return Array.from({ length: count }, (_, index) => ({
    width, offset: (index - (count - 1) / 2) * pitch,
  }));
}

/** CAD may split a single lane at its midpoint. Join only contiguous,
 * collinear pieces of the same width; parallel neighbouring lanes stay separate.
 * These are display footprints, never navigation spaces or backend edits. */
export function mergeEscalatorFixtures<T extends EndedFixture>(items: T[]): T[] {
  const result: T[] = [];
  for (const item of items) {
    if (item.kind !== "escalator") { result.push(item); continue; }
    let combined = { ...item };
    let changed = true;
    while (changed) {
      changed = false;
      for (let index = 0; index < result.length; index++) {
        const other = result[index];
        if (other.kind !== "escalator" || Math.abs(Math.sin(combined.angle - other.angle)) > 0.02) continue;
        if (Math.abs(combined.width - other.width) > Math.max(0.12, Math.min(combined.width, other.width) * 0.08)) continue;
        const cos = Math.cos(other.angle), sin = Math.sin(other.angle);
        const dx = combined.x - other.x, dy = combined.y - other.y;
        if (Math.abs(-dx * sin + dy * cos) > Math.min(combined.width, other.width) * 0.15) continue;
        const along = dx * cos + dy * sin;
        const a0 = -other.length / 2, a1 = other.length / 2;
        const b0 = along - combined.length / 2, b1 = along + combined.length / 2;
        const gap = Math.max(a0, b0) - Math.min(a1, b1);
        // Touching endpoints are split pieces; overlapping footprints are not.
        if (gap < -0.15 || gap > 0.25) continue;
        const low = Math.min(a0, b0), high = Math.max(a1, b1);
        const center = (low + high) / 2;
        const kept = footRank(combined) > footRank(other) ? combined : other;
        combined = { ...combined, ...kept, x: other.x + cos * center, y: other.y + sin * center,
          length: high - low, width: Math.max(other.width, combined.width) };
        result.splice(index, 1);
        changed = true;
        break;
      }
    }
    result.push(combined);
  }
  return result;
}

const footRank = (item: EndedFixture) => (item.end ? (item.atTop ? 1 : 2) : 0);

/** Pair the normalized lanes on adjacent floors, closest first, like the web.
 * The upper-only footprints are landings, not additional two-metre ramps. */
export function escalatorConnections(levels: { elevation: number; items: Fixture[] }[], spread: number, onPair?: (lower: Fixture, upper: Fixture, lowerElevation: number, upperElevation: number) => void) {
  const ordered = [...levels].sort((a, b) => a.elevation - b.elevation);
  const rises: Record<string, number> = {};
  const landings = new Set<string>();
  for (let floor = 0; floor + 1 < ordered.length; floor++) {
    const lower = ordered[floor], upper = ordered[floor + 1];
    const rise = (upper.elevation - lower.elevation) * spread;
    if (!Number.isFinite(rise) || rise <= 0) continue;
    const candidates = lower.items.filter(item => item.kind === "escalator").flatMap(a =>
      upper.items.filter(item => item.kind === "escalator").map(b => ({ a, b, gap: Math.hypot(a.x - b.x, a.y - b.y) }))
    ).filter(({ a, b, gap }) => gap <= 3 && Math.abs(Math.sin(a.angle - b.angle)) < 0.02);
    candidates.sort((a, b) => a.gap - b.gap);
    const used = new Set<string>();
    for (const { a, b } of candidates) {
      if (used.has(a.id) || used.has(b.id)) continue;
      used.add(a.id); used.add(b.id);
      onPair?.(a, b, lower.elevation, upper.elevation);
      rises[a.id] = rise;
      landings.add(b.id);
    }
  }
  return { rises, landings: [...landings].filter(id => !(id in rises)) };
}

/** Like kiosk: the upper landing remains open, but its ramp belongs to the hidden floor below. */
export function escalatorOriginsBelow(
  levels: { floorId: string; elevation: number; items: Fixture[] }[],
  shownIds: ReadonlySet<string>, spread: number,
) {
  const origins: { floorId: string; z: number; item: Fixture }[] = [];
  escalatorConnections(levels, spread, (item, _upper, low, high) => {
    const lower = levels.find(level => level.elevation === low);
    const upper = levels.find(level => level.elevation === high);
    if (lower && upper && !shownIds.has(lower.floorId) && shownIds.has(upper.floorId)) {
      origins.push({ floorId: lower.floorId, z: low * spread, item });
    }
  });
  return origins;
}
