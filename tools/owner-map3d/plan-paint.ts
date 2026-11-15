import { floorColors } from "./category-colors";
import { kindFill, kindStroke, type SpaceKind } from "./space-kinds";

/**
 * Màu tô và viền của một phòng trên mặt bằng 2D, dùng chung cho màn xem và màn sửa để hai màn trông giống nhau:
 * phòng có gian hàng tô theo danh mục của gian (`poiColor`), phòng trống màu xám nhạt, lối đi / vệ sinh / thang theo loại.
 */
export function planPaint(kind: SpaceKind, hasPoi: boolean, poiColor?: string | null) {
  const fill =
    kind === "room"
      ? hasPoi
        ? (poiColor ?? floorColors.room)
        : floorColors.vacant
      : floorColors[kind];
  const stroke = kind === "room" ? (hasPoi ? "#475569" : "#94a3b8") : "#aab6c6";
  return { fill, stroke };
}

