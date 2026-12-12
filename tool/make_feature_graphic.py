#!/usr/bin/env python3
"""Makes the Google Play feature graphic (1024 x 500) in English and Bangla.

The picture is the app icon on the same green as the icon, with the name and
two short lines beside it. It needs Pillow with raqm (for Bengali letters).
Run it again after changing a text:
    python3 -I tool/make_feature_graphic.py
Writes docs/play-store/assets/feature-graphic-1024x500.png (English, the
default listing) and feature-graphic-1024x500-bn.png (the Bangla listing).
"""
import os

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ASSETS = os.path.join(HERE, '..', 'docs', 'play-store', 'assets')
FONTS = os.path.join(HERE, '..', 'assets', 'fonts')
LATIN = '/usr/share/fonts/google-noto'

WIDTH, HEIGHT = 1024, 500
# The green of the icon, and the page behind it: dark at the bottom.
TOP, BOTTOM = (0, 137, 123), (0, 77, 64)
WHITE = (255, 255, 255)
SOFT = (224, 242, 241)

TILE = 230
TILE_X = 80
TEXT_X = 350
TEXT_WIDTH = WIDTH - TEXT_X - 50

LANGUAGES = {
    'en': {
        'file': 'feature-graphic-1024x500.png',
        'bold': os.path.join(LATIN, 'NotoSans-Bold.ttf'),
        'regular': os.path.join(LATIN, 'NotoSans-Regular.ttf'),
        'title': 'Taka Gelo Koi',
        'lines': ['Where did my money go?', 'Works without internet.'],
    },
    'bn': {
        'file': 'feature-graphic-1024x500-bn.png',
        'bold': os.path.join(FONTS, 'NotoSansBengali-Bold.ttf'),
        'regular': os.path.join(FONTS, 'NotoSansBengali-Regular.ttf'),
        'title': 'টাকা গেল কই',
        'lines': ['টাকা কোথায় গেল, এবার জানুন।', 'ইন্টারনেট ছাড়াই চলে।'],
    },
}


def background():
    image = Image.new('RGB', (WIDTH, HEIGHT))
    draw = ImageDraw.Draw(image)
    for y in range(HEIGHT):
        t = y / (HEIGHT - 1)
        color = tuple(round(a + (b - a) * t) for a, b in zip(TOP, BOTTOM))
        draw.line([(0, y), (WIDTH, y)], fill=color)
    return image


def icon_tile():
    """The icon, with rounded corners, as the launcher shows it."""
    icon = Image.open(os.path.join(ASSETS, 'icon-512.png')).convert('RGB')
    icon = icon.resize((TILE, TILE), Image.LANCZOS)
    # Drawn big and shrunk, so the corners are smooth.
    scale = 4
    mask = Image.new('L', (TILE * scale, TILE * scale), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, TILE * scale - 1, TILE * scale - 1],
        radius=int(TILE * scale * 0.22), fill=255)
    return icon, mask.resize((TILE, TILE), Image.LANCZOS)


def fitted(path, text, size, width):
    """The biggest font, from [size] down, with [text] no wider than [width]."""
    while size > 10:
        font = ImageFont.truetype(path, size, layout_engine=ImageFont.Layout.RAQM)
        if font.getlength(text) <= width:
            return font
        size -= 2
    return font


def make(code, spec):
    image = background()
    icon, mask = icon_tile()
    top = (HEIGHT - TILE) // 2
    image.paste(icon, (TILE_X, top), mask)

    draw = ImageDraw.Draw(image)
    title = fitted(spec['bold'], spec['title'], 110, TEXT_WIDTH)
    lines = [fitted(spec['regular'], t, 40, TEXT_WIDTH) for t in spec['lines']]
    # One size for both lines, the smaller of the two.
    size = min(f.size for f in lines)
    lines = [ImageFont.truetype(spec['regular'], size,
                                layout_engine=ImageFont.Layout.RAQM)
             for _ in spec['lines']]

    title_h = title.getbbox(spec['title'])[3]
    line_h = int(size * 1.45)
    gap = 18
    block = title_h + gap + line_h * len(lines)
    y = (HEIGHT - block) // 2 - title.getbbox(spec['title'])[1] // 2
    draw.text((TEXT_X, y), spec['title'], font=title, fill=WHITE)
    y += title_h + gap
    for font, text in zip(lines, spec['lines']):
        draw.text((TEXT_X, y), text, font=font, fill=SOFT)
        y += line_h

    out = os.path.join(ASSETS, spec['file'])
    image.save(out, optimize=True)
    print(code, out, image.size)


if __name__ == '__main__':
    for code, spec in LANGUAGES.items():
        make(code, spec)
