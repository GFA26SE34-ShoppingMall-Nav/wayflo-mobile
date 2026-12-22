import { useEffect, useMemo } from "react";
import * as THREE from "three";

const paths: Record<string, string> = {
  wrench: "M14.7 6.3l3 3 3.4-3.4a6 6 0 0 1-7.9 7.9l-6.6 6.6a2 2 0 0 1-3-3l6.6-6.6a6 6 0 0 1 7.9-7.9z",
  sparkles: "M12 3l1.9 5.1L19 10l-5.1 1.9L12 17l-1.9-5.1L5 10l5.1-1.9zM5 15v6m-3-3h6m12-3v6m-3-3h6",
  building: "M3 21h18M5 21V5l9-2v18m5 0V9l-5-2M8 8h3m-3 4h3m-3 4h3",
  alert: "M12 3L2 20h20zM12 9v4m0 3v.1",
  calendar: "M4 5h16v16H4zM8 3v4m8-4v4M4 10h16m-12 5h2m4 0h2",
  info: "M22 12a10 10 0 1 1-20 0 10 10 0 0 1 20 0zM12 11v6m0-10v.1",
};

/** Round warning sign, with the same reason, colors and dimensions as FE. */
export function useReasonSign(icon: string, color: string, invalidate: () => void) {
  const texture = useMemo(() => {
    const canvas = document.createElement("canvas");
    canvas.width = canvas.height = 256;
    const ctx = canvas.getContext("2d");
    if (ctx) {
      for (const [radius, fill] of [[124, "#ffffff"], [108, color]] as const) {
        ctx.beginPath();
        ctx.arc(128, 128, radius, 0, Math.PI * 2);
        ctx.fillStyle = fill;
        ctx.fill();
      }
      ctx.translate(56, 56);
      ctx.scale(6, 6);
      ctx.strokeStyle = "#ffffff";
      ctx.lineWidth = 2;
      ctx.lineCap = ctx.lineJoin = "round";
      ctx.stroke(new Path2D(paths[icon] ?? paths.info));
    }
    const value = new THREE.CanvasTexture(canvas);
    value.colorSpace = THREE.SRGBColorSpace;
    value.anisotropy = 4;
    return value;
  }, [icon, color]);
  useEffect(() => {
    invalidate();
    return () => texture.dispose();
  }, [texture, invalidate]);
  return texture;
}
