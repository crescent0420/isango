"""Draws the posters of the sample events in seed/sample-events.json.

Each poster is a 1200x630 JPEG in web/posters/, so Firebase Hosting serves
it from the app's own address (no other server, no CORS problem).
The colours match each category's colour in lib/widgets/category_style.dart.
Run from the repo root:  python3 tool/make_posters.py   (needs Pillow)
"""
import json
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

W, H = 1200, 630
CATEGORY_COLOURS = {  # same as CategoryStyle
    'academic': (0x1E, 0x3A, 0x8A),
    'career': (0x00, 0x69, 0x6B),
    'clubs': (0x6A, 0x3F, 0xA0),
    'culture': (0xA3, 0x3E, 0x00),
    'religious': (0x5C, 0x5F, 0x00),
    'sports': (0x1B, 0x6D, 0x24),
    'tech': (0x00, 0x46, 0x7F),
}
ORANGE = (253, 118, 26)
WHITE = (255, 255, 255)
FONTS = Path('assets/fonts')
ICON_FONT = Path('/opt/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')


def darker(colour, amount):
    return tuple(round(c * (1 - amount)) for c in colour)


def wrap(draw, text, font, width):
    """Splits [text] into lines that fit in [width] pixels."""
    lines, line = [], ''
    for word in text.split():
        trial = f'{line} {word}'.strip()
        if draw.textlength(trial, font=font) <= width:
            line = trial
        else:
            lines.append(line)
            line = word
    return lines + [line]


def poster(event, categories):
    base = CATEGORY_COLOURS[event['categoryId']]
    img = Image.new('RGB', (W, H))
    draw = ImageDraw.Draw(img)
    # Diagonal gradient from the category colour to a darker shade.
    top, bottom = base, darker(base, 0.55)
    for x in range(W + H):
        t = x / (W + H - 1)
        colour = tuple(round(a + (b - a) * t) for a, b in zip(top, bottom))
        draw.line([(x, 0), (x - H, H)], fill=colour)

    # The category icon, large and faint, on the right.
    layer = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    icon_font = ImageFont.truetype(str(ICON_FONT), 520)
    ImageDraw.Draw(layer).text((W - 560, 40), chr(int(event['icon'], 16)),
                               font=icon_font, fill=(255, 255, 255, 38))
    img.paste(layer, (0, 0), layer)
    draw = ImageDraw.Draw(img)

    left = 72
    label_font = ImageFont.truetype(str(FONTS / 'Poppins-SemiBold.ttf'), 30)
    title_font = ImageFont.truetype(str(FONTS / 'Poppins-Bold.ttf'), 68)
    small_font = ImageFont.truetype(str(FONTS / 'Poppins-Medium.ttf'), 30)

    # Category label in an orange pill.
    label = categories[event['categoryId']].upper()
    lw = draw.textlength(label, font=label_font)
    draw.rounded_rectangle([left, 72, left + lw + 40, 124], radius=26, fill=ORANGE)
    draw.text((left + 20, 77), label, font=label_font, fill=WHITE)

    # Title, up to 3 lines.
    y = 170
    for line in wrap(draw, event['title'], title_font, W - 2 * left - 80)[:3]:
        draw.text((left, y), line, font=title_font, fill=WHITE)
        y += 84

    # Organizer and venue at the bottom, with an orange rule above.
    draw.rectangle([left, H - 150, left + 90, H - 144], fill=ORANGE)
    draw.text((left, H - 125), event['organizerName'], font=small_font, fill=WHITE)
    draw.text((left, H - 82), event['venue'], font=small_font, fill=(230, 230, 240))
    return img


def main():
    events = json.loads(Path('seed/sample-events.json').read_text())
    categories = {c['id']: c['name'] for c in json.loads(Path('seed/categories.json').read_text())}
    out = Path('web/posters')
    out.mkdir(parents=True, exist_ok=True)
    for event in events:
        poster(event, categories).save(out / event['poster'], 'JPEG', quality=82, optimize=True, progressive=True)
        print('wrote', out / event['poster'])


if __name__ == '__main__':
    main()
