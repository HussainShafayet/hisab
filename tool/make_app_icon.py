#!/usr/bin/env python3
"""Makes the app icon and the logo of Taka Gelo Koi: a question mark whose dot
is a taka coin ("where did the money go?").

Writes
  docs/play-store/assets/icon-512.png          the Google Play icon
  android/app/src/main/res/mipmap-*/ic_launcher.png             phones before
                                               Android 8 (rounded square)
  .../ic_launcher_foreground.png               the adaptive icon (Android 8+)
  .../ic_launcher_monochrome.png               the themed icon (Android 13+)
  android/app/src/main/res/drawable-*/ic_stat_notify.png   the small icon of a
                                               notification (white, 24 dp)
  docs/play-store/assets/logo-*.png            the mark alone, with the name,
                                               on a colour or see-through

The adaptive icon is cut by the phone's own shape (a circle, a squircle...),
and only the middle 66 of its 108 units are always seen, so the mark is drawn
smaller there. The background of the adaptive icon is the colour
`ic_launcher_background` in values/colors.xml (#00796B).

Needs Pillow with raqm (for the taka sign). Run it again after changing the
mark:  python3 -I tool/make_app_icon.py
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, '..')
RES = os.path.join(ROOT, 'android', 'app', 'src', 'main', 'res')
ASSETS = os.path.join(ROOT, 'docs', 'play-store', 'assets')
BN_BOLD = os.path.join(ROOT, 'assets', 'fonts', 'NotoSansBengali-Bold.ttf')
BN_SEMI = os.path.join(ROOT, 'assets', 'fonts', 'NotoSansBengali-SemiBold.ttf')
EN_BOLD = '/usr/share/fonts/google-noto/NotoSans-Bold.ttf'

S = 4  # drawn four times as big, then shrunk
TEAL = (0, 121, 107)  # the same as ic_launcher_background
DEEP = (0, 77, 64)
GOLD = (255, 193, 7)
GOLD_DARK = (240, 150, 0)
GOLD_LIGHT = (255, 214, 79)
WHITE = (255, 255, 255)

# The mark, in a 512 square.
HOOK_C = (256, 176)    # centre of the curve of the question mark
HOOK_R = 72            # radius of the line it is drawn along
STROKE = 44            # how thick the line is
STEM_END = (256, 280)  # where the stem stops
COIN_C = (256, 376)    # the dot
COIN_R = 48
# What the mark covers, from the top of the hook to the bottom of the coin.
TOP = HOOK_C[1] - HOOK_R - STROKE / 2
BOTTOM = COIN_C[1] + COIN_R
HEIGHT = BOTTOM - TOP
MIDDLE_Y = (TOP + BOTTOM) / 2

# How tall the mark is, as a part of the picture it sits in.
FULL = 0.67       # the Play icon, the old launcher icon, the logo
ADAPTIVE = 0.53   # inside the 66 of 108 units that are never cut off


def hook_points():
    """Along the question mark: over the top, down the right, then a smooth
    bend into a straight stem."""
    pts = []
    a0, a1 = 190, 395  # degrees, clockwise from 3 o'clock
    n = 500
    for i in range(n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n)
        pts.append((HOOK_C[0] + HOOK_R * math.cos(a),
                    HOOK_C[1] + HOOK_R * math.sin(a)))
    a = math.radians(a1)
    p0 = pts[-1]
    tangent = (-math.sin(a), math.cos(a))
    p1 = (p0[0] + tangent[0] * 40, p0[1] + tangent[1] * 40)
    p3 = STEM_END
    p2 = (p3[0], p3[1] - 34)
    steps = 200
    for i in range(1, steps + 1):
        t = i / steps
        u = 1 - t
        pts.append((
            u**3 * p0[0] + 3 * u * u * t * p1[0] + 3 * u * t * t * p2[0]
            + t**3 * p3[0],
            u**3 * p0[1] + 3 * u * u * t * p1[1] + 3 * u * t * t * p2[1]
            + t**3 * p3[1]))
    return pts


def stamp(draw, radius, fill):
    for x, y in hook_points():
        draw.ellipse([(x - radius) * S, (y - radius) * S,
                      (x + radius) * S, (y + radius) * S], fill=fill)


def taka_sign(draw, size, fill, dy=1):
    f = ImageFont.truetype(BN_BOLD, int(size * S),
                           layout_engine=ImageFont.Layout.RAQM)
    cx, cy = COIN_C
    l, t, r, b = draw.textbbox((0, 0), '৳', font=f, anchor='la')
    draw.text((cx * S - (l + r) / 2, (cy + dy) * S - (t + b) / 2), '৳',
              font=f, fill=fill, anchor='la')


def disc(draw, radius, fill):
    cx, cy = COIN_C
    draw.ellipse([(cx - radius) * S, (cy - radius) * S,
                  (cx + radius) * S, (cy + radius) * S], fill=fill)


def mark_colour(hook):
    """The mark on a see-through 512 x S square: [hook] and a gold coin."""
    n = 512 * S
    img = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    stamp(ImageDraw.Draw(img), STROKE / 2, hook)
    # A soft shadow under the coin.
    shade = Image.new('RGBA', (n, n), (0, 0, 0, 0))
    ImageDraw.Draw(shade).ellipse(
        [(COIN_C[0] - COIN_R) * S, (COIN_C[1] - COIN_R + 8) * S,
         (COIN_C[0] + COIN_R) * S, (COIN_C[1] + COIN_R + 8) * S],
        fill=(0, 30, 26, 80))
    img.alpha_composite(shade.filter(ImageFilter.GaussianBlur(9 * S)))
    d = ImageDraw.Draw(img)
    disc(d, COIN_R, GOLD_DARK)
    disc(d, COIN_R * 0.86, GOLD)
    g = COIN_R * 0.7
    cx, cy = COIN_C
    d.ellipse([(cx - g) * S, (cy - g) * S, (cx + g) * S, (cy + g) * S],
              outline=GOLD_LIGHT, width=int(2 * S))
    taka_sign(d, 58, DEEP)
    return img


def mark_mono(cut_sign=True):
    """A white silhouette: the phone colours it (the themed icon, the small
    icon of a notification). The taka sign is cut out of the coin, unless
    [cut_sign] is False (too small to read in the status bar)."""
    n = 512 * S
    mask = Image.new('L', (n, n), 0)
    d = ImageDraw.Draw(mask)
    stamp(d, STROKE / 2, 255)
    disc(d, COIN_R, 255)
    if cut_sign:
        taka_sign(d, 58, 0)
    img = Image.new('RGBA', (n, n), WHITE + (0,))
    img.putalpha(mask)
    return img


def placed(mark, size, fraction, background=None):
    """[mark] at [fraction] of [size] tall, centred, on [background]."""
    f = fraction * size / (HEIGHT * S)
    small = mark.resize((round(512 * S * f), round(512 * S * f)),
                        Image.LANCZOS)
    out = Image.new('RGBA', (size, size),
                    (background + (255,)) if background else (0, 0, 0, 0))
    x = round(size / 2 - 256 * S * f)
    y = round(size / 2 - MIDDLE_Y * S * f)
    out.alpha_composite(small, (x, y))
    return out


def rounded(img, radius=0.22):
    """The icon with rounded corners, the old launcher shape."""
    size = img.width
    k = 4
    mask = Image.new('L', (size * k, size * k), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        [0, 0, size * k - 1, size * k - 1], radius=int(size * k * radius),
        fill=255)
    out = Image.new('RGBA', img.size, (0, 0, 0, 0))
    out.paste(img, (0, 0), mask.resize((size, size), Image.LANCZOS))
    return out


def lockup(color, name, second, background=None):
    """The mark and the name. [background] None leaves it see-through."""
    width, height = 1000, 300
    sheet = Image.new('RGBA', (width, height),
                      (background + (255,)) if background else (0, 0, 0, 0))
    m = placed(color, 250, FULL)
    sheet.alpha_composite(m, (30, (height - 250) // 2))
    d = ImageDraw.Draw(sheet)
    en = ImageFont.truetype(EN_BOLD, 88, layout_engine=ImageFont.Layout.RAQM)
    bn = ImageFont.truetype(BN_SEMI, 60, layout_engine=ImageFont.Layout.RAQM)
    d.text((290, 60), 'Taka Gelo Koi', font=en, fill=name)
    d.text((292, 178), 'টাকা গেল কই', font=bn, fill=second)
    return sheet


def main():
    teal_mark = mark_colour(TEAL)
    white_mark = mark_colour(WHITE)
    mono = mark_mono()

    # Google Play: 512 x 512, with an alpha channel, square (Play rounds it).
    placed(white_mark, 512, FULL, TEAL).save(
        os.path.join(ASSETS, 'icon-512.png'), optimize=True)

    for density, legacy, adaptive in (('mdpi', 48, 108), ('hdpi', 72, 162),
                                      ('xhdpi', 96, 216),
                                      ('xxhdpi', 144, 324),
                                      ('xxxhdpi', 192, 432)):
        folder = os.path.join(RES, 'mipmap-' + density)
        rounded(placed(white_mark, legacy, FULL, TEAL)).save(
            os.path.join(folder, 'ic_launcher.png'), optimize=True)
        placed(white_mark, adaptive, ADAPTIVE).save(
            os.path.join(folder, 'ic_launcher_foreground.png'), optimize=True)
        placed(mono, adaptive, ADAPTIVE).save(
            os.path.join(folder, 'ic_launcher_monochrome.png'), optimize=True)

    # The small icon of a notification: 24 dp, white on see-through. The status
    # bar shows only its shape, so the coin is a plain disc.
    status = mark_mono(cut_sign=False)
    for density, px in (('mdpi', 24), ('hdpi', 36), ('xhdpi', 48),
                        ('xxhdpi', 72), ('xxxhdpi', 96)):
        folder = os.path.join(RES, 'drawable-' + density)
        os.makedirs(folder, exist_ok=True)
        placed(status, px, 0.88).save(
            os.path.join(folder, 'ic_stat_notify.png'), optimize=True)

    # The logo, for the listing, a web page or a post.
    placed(teal_mark, 1024, 0.8).save(os.path.join(ASSETS, 'logo-mark-teal.png'))
    placed(white_mark, 1024, 0.8).save(
        os.path.join(ASSETS, 'logo-mark-white.png'))
    light = (178, 223, 219)
    # With a background: ready to use.
    lockup(teal_mark, DEEP, TEAL, WHITE).save(
        os.path.join(ASSETS, 'logo-name-on-white.png'), optimize=True)
    lockup(white_mark, WHITE, light, TEAL).save(
        os.path.join(ASSETS, 'logo-name-on-green.png'), optimize=True)
    # See-through: to put on any picture or colour.
    lockup(teal_mark, DEEP, TEAL).save(
        os.path.join(ASSETS, 'logo-name-transparent-dark.png'), optimize=True)
    lockup(white_mark, WHITE, light).save(
        os.path.join(ASSETS, 'logo-name-transparent-white.png'), optimize=True)
    # The icon with rounded corners and see-through outside them, for a
    # profile picture or a web page (the Play icon above is square).
    rounded(placed(white_mark, 512, FULL, TEAL)).save(
        os.path.join(ASSETS, 'logo-icon-rounded.png'), optimize=True)
    print('done')


if __name__ == '__main__':
    main()
