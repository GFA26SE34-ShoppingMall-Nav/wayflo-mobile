// Màu của gian hàng theo danh mục trong cảnh 3D: mỗi danh mục một màu, cố định theo thứ tự danh mục (không theo số
// gian hàng đang hiện), để cùng một danh mục luôn cùng màu ở mọi tầng.
// Tông pastel: vẫn phân biệt rõ từng danh mục nhưng dịu, không gắt trên nền sáng.
const palette = ["#fdba8c", "#93b8f8", "#9bd8a9", "#f6a5b8", "#8fd3e4", "#f5d97a", "#c9a8f2", "#8fd6c8"];

export function categoryColors(categoryIds: string[]): Record<string, string> {
  return Object.fromEntries([...new Set(categoryIds)].sort().map((id, index) => [id, palette[index % palette.length]]));
}

/**
 * Màu sàn của bản đồ, dùng chung cho mặt bằng 2D và cảnh 3D để hai chế độ xem trông như một: gian hàng tô theo danh mục
 * (bảng màu ở trên), còn lại theo loại phòng. `room` là gian hàng không rõ danh mục, `vacant` là phòng chưa có gian hàng.
 */
export const floorColors = { room: "#93b8f8", vacant: "#dbe1ea", circulation: "#f6f2e9", restroom: "#c4b5fd", core: "#f7cdd6", fixture: "#9aa3af", other: "#c4cbd6" } as const;
