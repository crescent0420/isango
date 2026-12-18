"""Draws the Isango app icon and writes every size the platforms need.

Isango means "gate" or "doorway" in Kinyarwanda: the icon is an open
doorway (orange) on a navy tile, with a dot for "something happening".
Run from the repo root:  python3 tool/make_icons.py   (needs Pillow)
"""
import json
from pathlib import Path

from PIL import Image, ImageDraw

NAVY_TOP = (0, 35, 111)      # AppColors.logisticsNavy
NAVY_BOTTOM = (30, 58, 138)  # AppColors.commandBlue
ORANGE = (253, 118, 26)      # AppColors.safetyOrange
WHITE = (255, 255, 255)
SIZE = 1024


def tile(rounded: bool) -> Image.Image:
    """The navy background: a vertical gradient, rounded or full-bleed."""
    gradient = Image.new('RGB', (SIZE, SIZE))
    draw = ImageDraw.Draw(gradient)
    for y in range(SIZE):
        t = y / (SIZE - 1)
        color = tuple(round(a + (b - a) * t) for a, b in zip(NAVY_TOP, NAVY_BOTTOM))
        draw.line([(0, y), (SIZE, y)], fill=color)
    mask = Image.new('L', (SIZE, SIZE), 0)
    m = ImageDraw.Draw(mask)
    if rounded:
        m.rounded_rectangle([0, 0, SIZE - 1, SIZE - 1], radius=224, fill=255)
    else:
        m.rectangle([0, 0, SIZE, SIZE], fill=255)
    out = Image.new('RGBA', (SIZE, SIZE), (0, 0, 0, 0))
    out.paste(gradient, (0, 0), mask)
    return out


def doorway(img: Image.Image, scale: float) -> None:
    """An arched doorway with an open door, centred, [scale] of full size."""
    d = ImageDraw.Draw(img)
    c = SIZE / 2
    w, h = 440 * scale, 560 * scale
    left, right = c - w / 2, c + w / 2
    top, bottom = c - h / 2 + 30 * scale, c + h / 2 + 30 * scale
    stroke = 64 * scale
    # Frame: two posts and a round arch on top.
    for x in (left, right - stroke):
        # Square top (joins the arch), round foot.
        d.rectangle([x, top + w / 2 - 4, x + stroke, bottom - stroke / 2], fill=ORANGE)
        d.ellipse([x, bottom - stroke, x + stroke, bottom], fill=ORANGE)
    d.arc([left, top, right, top + w], start=180, end=360, fill=ORANGE, width=round(stroke))
    # The open door: a white panel swung inwards (a trapezoid).
    inner = left + stroke + 18 * scale
    d.polygon([
        (inner, top + w / 2 - 10 * scale),
        (inner + 150 * scale, top + w / 2 + 50 * scale),
        (inner + 150 * scale, bottom - 50 * scale),
        (inner, bottom),
    ], fill=WHITE)
    # The event: a dot in the doorway.
    r = 52 * scale
    dx, dy = c + 70 * scale, c + 90 * scale
    d.ellipse([dx - r, dy - r, dx + r, dy + r], fill=ORANGE)


def make(rounded: bool, scale: float) -> Image.Image:
    img = tile(rounded)
    doorway(img, scale)
    return img


def save(img: Image.Image, path: str, px: int, flatten: bool = False) -> None:
    out = img.resize((px, px), Image.LANCZOS)
    if flatten:  # iOS icons must not be transparent
        out = out.convert('RGB')
    Path(path).parent.mkdir(parents=True, exist_ok=True)
    out.save(path, optimize=True)


def main() -> None:
    rounded = make(rounded=True, scale=1.0)
    square = make(rounded=False, scale=1.0)
    # Maskable/adaptive icons get cropped to a circle: keep the drawing
    # inside the middle 80% "safe zone".
    maskable = make(rounded=False, scale=0.78)

    for folder, px in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
        save(rounded, f'android/app/src/main/res/mipmap-{folder}/ic_launcher.png', px)
    save(rounded, 'web/icons/Icon-192.png', 192)
    save(rounded, 'web/icons/Icon-512.png', 512)
    save(maskable, 'web/icons/Icon-maskable-192.png', 192)
    save(maskable, 'web/icons/Icon-maskable-512.png', 512)
    save(rounded, 'web/favicon.png', 32)
    # In-app brand mark (app bar, splash on the web).
    save(rounded, 'assets/brand/mark.png', 192)

    ios = Path('ios/Runner/Assets.xcassets/AppIcon.appiconset')
    for entry in json.loads((ios / 'Contents.json').read_text())['images']:
        points = float(entry['size'].split('x')[0])
        px = round(points * int(entry['scale'][0]))
        save(square, str(ios / entry['filename']), px, flatten=True)


if __name__ == '__main__':
    main()
