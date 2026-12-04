import type { Space } from "@/lib/api/floor-maps";

export type MapEvent = {
  id: string; title: string; endTime: string | null; poiIds: string[];
  startTime?: string | null; phase?: string; status?: string;
  place?: { floorId?: string | null; spaceId: string } | null;
};
export type EventPlacement = { space: Space; spaceId: string; x: number; y: number; key: string; events: MapEvent[] };

/** Match API venue IDs to published spaces; never invent an event position. */
export function eventPlacements(events: MapEvent[], spaces: Space[], now = Date.now()): EventPlacement[] {
  const grouped = new Map<string, EventPlacement>();
  for (const event of events) {
    if (event.status && event.status !== "APPROVED") continue;
    if (!event.endTime || !Number.isFinite(Date.parse(event.endTime)) || Date.parse(event.endTime) <= now) continue;
    for (const space of spaces) {
      const matches = event.place
        ? event.place.spaceId === space.spaceId && (!event.place.floorId || event.place.floorId === space.floorId)
        : Boolean(space.poiId && event.poiIds.includes(space.poiId));
      if (!matches || !Number.isFinite(space.anchorX) || !Number.isFinite(space.anchorY)) continue;
      const key = `space:${space.spaceId}`;
      const existing = grouped.get(key);
      if (existing) { if (!existing.events.some(item => item.id === event.id)) existing.events.push(event); }
      else grouped.set(key, { key, space, spaceId: space.spaceId, x: space.anchorX, y: space.anchorY, events: [event] });
    }
  }
  return [...grouped.values()];
}
