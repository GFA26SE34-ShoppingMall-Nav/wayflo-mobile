export const connectorTypes = ["stair", "lift_shaft", "escalator"] as const;
export const isConnector = (space: Pick<Space, "spaceType">) => connectorTypes.some((type) => type === space.spaceType);

export type ConnectorLink = { type: string; lower: number; upper: number; /** Phòng thang ở tầng dưới và tầng trên. */ lowerId: string; upperId: string; x: number; y: number; x2: number; y2: number; gap: number };

/** Khoảng lệch tối đa (mét) giữa hai tâm thang coi là cùng một thang đi xuyên tầng. */
export const LINK_MAX_M = 3;

/** Ghép thang của từng cặp tầng liền kề, mỗi thang chỉ ghép một lần, gần nhất trước. */
export function connectorLinks(levels: Pick<StackLevel, "spaces">[]): ConnectorLink[] {
  const links: ConnectorLink[] = [];
  for (let index = 0; index + 1 < levels.length; index++) {
    const lower = levels[index].spaces.filter(isConnector);
    const upper = levels[index + 1].spaces.filter(isConnector);
    const candidates: { a: Space; b: Space; gap: number }[] = [];
    for (const a of lower) {
      for (const b of upper) {
        if (a.spaceType !== b.spaceType) continue;
        const gap = Math.hypot(a.anchorX - b.anchorX, a.anchorY - b.anchorY);
        if (gap <= LINK_MAX_M) candidates.push({ a, b, gap });
      }
    }
    candidates.sort((x, y) => x.gap - y.gap);
    const usedLower = new Set<string>();
    const usedUpper = new Set<string>();
    for (const { a, b, gap } of candidates) {
      if (usedLower.has(a.spaceId) || usedUpper.has(b.spaceId)) continue;
      usedLower.add(a.spaceId);
      usedUpper.add(b.spaceId);
      links.push({ type: a.spaceType ?? "", lower: index, upper: index + 1, lowerId: a.spaceId, upperId: b.spaceId, x: a.anchorX, y: a.anchorY, x2: b.anchorX, y2: b.anchorY, gap });
    }
  }
  return links;
}
