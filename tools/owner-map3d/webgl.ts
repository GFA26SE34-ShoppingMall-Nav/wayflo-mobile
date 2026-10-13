let cached: boolean | null = null;

/**
 * Trình duyệt có bật được WebGL không. Chỉ thử MỘT lần rồi nhớ kết quả, và trả lại context thử ngay: mỗi lần
 * `getContext("webgl")` trên một canvas mới là một WebGL context, mà trình duyệt chỉ cho khoảng 16 context cùng lúc. Gọi
 * hàm thử này ở mỗi lần render (như bản cũ) làm đầy giới hạn đó sau vài chục lần bấm, và trình duyệt huỷ context cũ nhất,
 * tức là chính cảnh 3D đang hiện: cảnh thành một ô trắng.
 */
export function supportsWebGL() {
  if (cached !== null) return cached;
  try {
    const canvas = document.createElement("canvas");
    const context = canvas.getContext("webgl2") ?? canvas.getContext("webgl");
    cached = Boolean(context);
    context?.getExtension("WEBGL_lose_context")?.loseContext();
  } catch {
    cached = false;
  }
  return cached;
}
