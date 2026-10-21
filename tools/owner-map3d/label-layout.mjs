export function fitLabelText(text, measure, maxWidth) {
  const characters = Array.from(String(text).trim());
  if (measure(characters.join('')) <= maxWidth) return characters.join('');
  while (characters.length && measure(characters.join('') + '…') > maxWidth) characters.pop();
  return characters.join('') + '…';
}

export function labelBudget(width, height) {
  return Math.max(3, Math.min(10, Math.floor(width * height / 42000)));
}

export function canShowLabel(box, kept, width, height, limit, selected) {
  if (box[2] < 0 || box[0] > width || box[3] < 0 || box[1] > height) return false;
  if (selected) return true;
  if (box[0] < 10 || box[2] > width - 10 || box[1] < 16 || box[3] > height - 16) return false;
  return kept.length < limit && !kept.some((other) =>
    box[0] < other[2] && box[2] > other[0] && box[1] < other[3] && box[3] > other[1]);
}
