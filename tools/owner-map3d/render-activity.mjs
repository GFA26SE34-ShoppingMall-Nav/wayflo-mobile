// Canvas props may reset a paused renderer during asynchronous scene updates.
export function renderLoopForVisibility(enabled, current) {
  if (!enabled) return 'never';
  return current === 'never' ? 'demand' : current;
}
