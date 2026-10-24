// Coalesce pointer bursts into one DOM update per display frame.
export function frameBatcher(draw, request = cb => requestAnimationFrame(cb), cancel = id => cancelAnimationFrame(id)) {
  let frame = null;
  return {
    schedule() {
      if (frame !== null) return;
      frame = request(() => { frame = null; draw(); });
    },
    dispose() { if (frame !== null) cancel(frame); frame = null; },
  };
}
