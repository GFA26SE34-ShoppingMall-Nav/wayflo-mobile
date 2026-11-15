import type { View } from "./geometry";

// Lưới theo mét của bản vẽ 2D, vẽ trong SVG nên đi theo bản vẽ khi kéo / phóng to. Bước lưới tự chọn theo khung đang nhìn
// (khoảng 40 ô trên chiều ngang), đường chính đậm hơn ở mỗi 5 ô. Nét không co giãn theo phóng to (non-scaling-stroke).

const STEPS = [0.5, 1, 2, 5, 10, 20, 50, 100, 200];
const CELLS_ACROSS = 40;
const MAJOR_EVERY = 5;

function lines(view: View, step: number) {
  // Phủ rộng ra mỗi phía một khung nhìn: khung SVG thường có tỉ lệ khác bản vẽ (preserveAspectRatio "meet") nên phần thừa
  // trên / dưới hoặc hai bên vẫn được vẽ, lưới phải phủ cả phần đó.
  const pad = Math.max(view.width, view.height);
  const x0 = Math.floor((view.x - pad) / step) * step;
  const y0 = Math.floor((view.y - pad) / step) * step;
  const x1 = view.x + view.width + pad;
  const y1 = view.y + view.height + pad;
  const minor: string[] = [];
  const major: string[] = [];
  // làm tròn để đường chính rơi đúng bội số (tránh sai số dấu phẩy động)
  const isMajor = (value: number) => Math.abs(Math.round(value / step) % MAJOR_EVERY) === 0;
  for (let x = x0; x <= x1; x += step) (isMajor(x) ? major : minor).push(`M${x} ${y0}V${y1 + step}`);
  for (let y = y0; y <= y1; y += step) (isMajor(y) ? major : minor).push(`M${x0} ${y}H${x1 + step}`);
  return { minor: minor.join(""), major: major.join("") };
}

export default function PlanGrid({ view }: { view: View }) {
  const step = STEPS.find((value) => view.width / value <= CELLS_ACROSS) ?? STEPS[STEPS.length - 1];
  const { minor, major } = lines(view, step);
  return (
    <g aria-hidden className="pointer-events-none" fill="none">
      <path d={minor} stroke="var(--plan-grid-minor)" strokeWidth={1} vectorEffect="non-scaling-stroke" />
      <path d={major} stroke="var(--plan-grid-major)" strokeWidth={1} vectorEffect="non-scaling-stroke" />
    </g>
  );
}

