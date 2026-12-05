import { useEffect, useState } from "react";

// Chữ vẽ bằng canvas (nhãn và huy hiệu trong cảnh 3D) không đọc được biến CSS nên ghi thẳng tên họ font mà next/font nạp
// trong app/layout.tsx (token --wf-font-sans). Đổi font của hệ thống thì đổi cả ở đây.
const FAMILY = `"Geist", system-ui, sans-serif`;
const FALLBACK = "system-ui, sans-serif";

/** Chuỗi `font` của canvas; `ready` = false (font chưa tải xong) thì vẽ bằng font dự phòng. */
export const canvasFont = (weight: number, px: number, ready = true) => `${weight} ${px}px ${ready ? FAMILY : FALLBACK}`;

/**
 * true khi font của canvas đã tải xong. Nhãn vẽ trước lúc đó dùng font dự phòng và được lưu cache, nên component vẽ nhãn
 * đưa giá trị này vào khoá cache / phụ thuộc để vẽ lại một lần khi font về.
 */
export function useCanvasFontReady(): boolean {
  const [ready, setReady] = useState(() => typeof document !== "undefined" && document.fonts.check(canvasFont(600, 12)));
  useEffect(() => {
    if (ready) return;
    let alive = true;
    Promise.all([600, 700].map((weight) => document.fonts.load(canvasFont(weight, 12))))
      .then(() => alive && setReady(true))
      .catch(() => {}); // không tải được font thì giữ font dự phòng
    return () => {
      alive = false;
    };
  }, [ready]);
  return ready;
}
