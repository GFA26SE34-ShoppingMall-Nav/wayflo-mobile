import type { Space } from "@/lib/api/floor-maps";

export type MapEvent = { id: string; title: string; endTime: string | null; poiIds: string[] };
export type EventPlacement = { space: Space; events: MapEvent[] };

export function eventPlacements(events: MapEvent[], spaces: Space[], now = Date.now()): EventPlacement[] {
  const byPoi = new Map<string, MapEvent[]>();
  for (const event of events) {
    if (event.endTime && Date.parse(event.endTime) <= now) continue;
    for (const id of new Set(event.poiIds)) {
      const existing = byPoi.get(id);
      if (existing) existing.push(event);
      else byPoi.set(id, [event]);
    }
  }
  return spaces.flatMap((space) => {
    if (!space.poiId || !Number.isFinite(space.anchorX) || !Number.isFinite(space.anchorY)) return [];
    const events = byPoi.get(space.poiId);
    return events?.length ? [{ space, events }] : [];
  });
}
