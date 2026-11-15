// Keep the existing fixture until a detailed model can actually replace it.
export function canRenderEscalator(item, rises) {
  return item.kind === 'escalator' && Number.isFinite(rises[item.id]) && rises[item.id] > 0;
}

export function fallbackFixtures(items, rises, hasElevators, hasEscalatorModel, landings = []) {
  return items.filter((item) => !(hasElevators && item.kind === 'lift') &&
    !(hasEscalatorModel && (canRenderEscalator(item, rises) || (item.kind === 'escalator' && landings.includes(item.id)))));
}
