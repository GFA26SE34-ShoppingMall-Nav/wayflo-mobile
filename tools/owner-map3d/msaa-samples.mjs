export function msaaSamples(supported) {
  if (supported.includes(2)) return 2;
  return supported.filter(n => Number.isInteger(n) && n > 0).sort((a,b) => a-b)[0] ?? 0;
}
