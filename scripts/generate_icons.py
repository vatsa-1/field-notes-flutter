"""Render the simple Field Notes geometric mark at platform icon sizes.

Optional maintainer tool: python3 -m pip install Pillow
The checked-in output requires no runtime image-generation dependency.
"""
import json
from pathlib import Path
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parent.parent
canvas = Image.new('RGB', (1024, 1024), '#172c29')
draw = ImageDraw.Draw(canvas)
color = '#d5ee89'
draw.rounded_rectangle((280, 220, 744, 804), radius=64, outline=color, width=48)
for points in [[(408, 392), (616, 392)], [(408, 500), (536, 500)], [(410, 642), (478, 710), (624, 564)]]:
    draw.line(points, fill=color, width=46, joint='curve')
    for x, y in points:
        draw.ellipse((x - 23, y - 23, x + 23, y + 23), fill=color)

def save(path, size):
    canvas.resize((size, size), Image.Resampling.LANCZOS).save(root / path)

for density, size in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    save(f'android/app/src/main/res/mipmap-{density}/ic_launcher.png', size)
icons = root / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
for item in json.loads((icons / 'Contents.json').read_text())['images']:
    save(icons.relative_to(root) / item['filename'], round(float(item['size'].split('x')[0]) * int(item['scale'][0])))
for size in (192, 512):
    for name in ('Icon', 'Icon-maskable'):
        save(f'web/icons/{name}-{size}.png', size)
save('web/favicon.png', 64)
save('assets/branding/mark.png', 512)
