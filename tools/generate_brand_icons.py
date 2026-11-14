"""Resize the approved WayFlo mark for launchers. Run with Python + Pillow."""
import json
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
MARK = Image.open(ROOT / 'assets/images/wayflo_mark.png').convert('RGBA')


def icon(size, fraction=.8, transparent=False):
    canvas = Image.new('RGBA', (size, size), (255, 255, 255, 0 if transparent else 255))
    side = round(size * fraction)
    mark = MARK.resize((side, side), Image.Resampling.LANCZOS)
    canvas.alpha_composite(mark, ((size - side) // 2, (size - side) // 2))
    return canvas if transparent else canvas.convert('RGB')


res = ROOT / 'android/app/src/main/res'
for density, size in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
    icon(size).save(res / f'mipmap-{density}/ic_launcher.png')
    # Adaptive foreground is 108dp; keep the mark inside the central safe area.
    icon(round(size * 108 / 48), .60, True).save(res / f'mipmap-{density}/ic_launcher_foreground.png')
adaptive = res / 'mipmap-anydpi-v26'
adaptive.mkdir(exist_ok=True)
(adaptive / 'ic_launcher.xml').write_text('''<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@android:color/white" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
</adaptive-icon>
''', encoding='utf-8')

ios = ROOT / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for item in json.loads((ios / 'Contents.json').read_text())['images']:
    if 'filename' in item:
        size = round(float(item['size'].split('x')[0]) * float(item['scale'].rstrip('x')))
        icon(size).save(ios / item['filename'])

for size in [192, 512]:
    for name in [f'Icon-{size}.png', f'Icon-maskable-{size}.png']:
        icon(size, .72).save(ROOT / 'web/icons' / name)
icon(32).save(ROOT / 'web/favicon.png')
icon(1024).save(ROOT / 'assets/images/wayflo_app_icon.png')
