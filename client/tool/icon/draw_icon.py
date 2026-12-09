"""Draws the app icon: a cream clapperboard with an ochre location pin, on the
theme's brown (AppTheme.seed). Everything is drawn at 2048 px with Pillow and
scaled down, so there is no source image to keep in sync.

    pip install pillow
    python3 tool/icon/draw_icon.py /tmp/icon     # writes full.png, square.png, foreground.png

full.png      rounded square: Android's legacy launcher icon, the web icons, the favicon
square.png    edge to edge, mark in the 80% safe zone: the web's maskable icons
foreground.png transparent, mark in the 66/108 safe zone: Android's adaptive icon

The sized copies in android/app/src/main/res/mipmap-*/ and web/ were cut from
these with Image.resize(..., LANCZOS); ic_launcher_monochrome.png keeps only the
cream parts, in white, for Android 13's themed icons.
"""
import math, sys
from PIL import Image, ImageDraw, ImageFilter

BG = (74, 43, 24)        # #4A2B18, the theme's seed brown
BG_DEEP = (54, 31, 17)
CREAM = (251, 246, 238)  # #FBF6EE, the light surface
OCHRE = (235, 192, 122)  # #EBC07A, the accent on dark
S = 2048                 # drawn big, scaled down at the end

def rot(points, cx, cy, deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return [(cx + (x-cx)*c - (y-cy)*s, cy + (x-cx)*s + (y-cy)*c) for x, y in points]

def striped_bar(d, x0, y0, x1, y1, angle_deg, hinge, stripe_w, base, stripe):
    """A bar from (x0,y0) to (x1,y1), rotated about hinge, with slanted stripes."""
    # stripes drawn as parallelograms inside the bar, clipped by drawing on a mask
    from PIL import ImageChops
    bar = Image.new('L', (S, S), 0)
    ImageDraw.Draw(bar).polygon(rot([(x0,y0),(x1,y0),(x1,y1),(x0,y1)], *hinge, angle_deg), fill=255)
    # stripes only inside an inset, so the cream frame reads as one bar
    inset = (y1 - y0) * 0.16
    inner = Image.new('L', (S, S), 0)
    ImageDraw.Draw(inner).polygon(rot([(x0+inset,y0+inset),(x1-inset,y0+inset),(x1-inset,y1-inset),(x0+inset,y1-inset)], *hinge, angle_deg), fill=255)
    stripes = Image.new('L', (S, S), 0)
    sd = ImageDraw.Draw(stripes)
    h = y1 - y0
    x = x0 - h
    i = 0
    while x < x1 + h:
        if i % 2 == 1:
            poly = [(x, y1), (x + stripe_w, y1), (x + stripe_w + h*0.75, y0), (x + h*0.75, y0)]
            sd.polygon(rot(poly, *hinge, angle_deg), fill=255)
        x += stripe_w; i += 1
    layer = Image.new('RGBA', (S, S), base + (255,))
    layer.paste(Image.new('RGBA', (S, S), stripe + (255,)), (0, 0), ImageChops.multiply(stripes, inner))
    return layer, bar

def mark(img, scale=1.0, mono=None):
    """The clapperboard with a pin, centred, drawn into img (RGBA, size S)."""
    d = ImageDraw.Draw(img)
    cx, cy = S/2, S/2
    k = scale
    W = 1000*k; H = 640*k          # board body
    left = cx - W/2; right = cx + W/2
    top = cy - H/2 + 150*k; bottom = top + H
    cream = mono or CREAM
    ochre = mono or OCHRE
    dark = (0,0,0,0) if mono else BG
    r = 70*k
    # body
    d.rounded_rectangle([left, top, right, bottom], radius=r, fill=cream)
    # the striped strip along the top of the body
    strip_h = 120*k
    layer, mask = striped_bar(d, left, top - strip_h - 18*k, right, top - 18*k, 0, (left, top), 150*k, cream, BG if not mono else (0,0,0))
    if mono:
        # monochrome: stripes become gaps
        m2 = Image.new('L', (S,S), 0); ImageDraw.Draw(m2).rectangle([0,0,S,S], fill=0)
    img.paste(layer, (0,0), mask_round(mask, k)) if not mono else stripe_mono(img, left, top - strip_h - 18*k, right, top - 18*k, 0, (left, top), 150*k, cream)
    # the clapper arm, opened up from the left hinge
    hinge = (left, top - strip_h - 36*k)
    if not mono:
        layer2, mask2 = striped_bar(d, left, top - 2*strip_h - 54*k, right, top - strip_h - 54*k, -13, hinge, 150*k, cream, BG)
        img.paste(layer2, (0,0), mask_round(mask2, k))
    else:
        stripe_mono(img, left, top - 2*strip_h - 54*k, right, top - strip_h - 54*k, -13, hinge, 150*k, cream)
    # the pin in the body: where the day is shot
    pin_cx, pin_cy = cx, top + H*0.50
    pr = 150*k
    pin = Image.new('L', (S, S), 0)
    pd = ImageDraw.Draw(pin)
    pd.ellipse([pin_cx-pr, pin_cy-pr-60*k, pin_cx+pr, pin_cy+pr-60*k], fill=255)
    pd.polygon([(pin_cx - pr*0.86, pin_cy + pr*0.45 - 60*k), (pin_cx + pr*0.86, pin_cy + pr*0.45 - 60*k), (pin_cx, pin_cy + pr*1.75 - 60*k)], fill=255)
    pd.ellipse([pin_cx-pr*0.42, pin_cy-pr*0.42-60*k, pin_cx+pr*0.42, pin_cy+pr*0.42-60*k], fill=0)
    if mono:
        # cut the pin out of the body
        hole = Image.new('RGBA', (S,S), (0,0,0,0))
        img.paste(hole, (0,0), pin)
    else:
        img.paste(Image.new('RGBA', (S,S), BG + (255,)), (0,0), pin.filter(ImageFilter.MaxFilter(1)))
        inner = pin.resize((S, S))
        img.paste(Image.new('RGBA', (S,S), OCHRE + (255,)), (0,0), inner)
    return img

def mask_round(mask, k):
    return mask

def stripe_mono(img, x0, y0, x1, y1, ang, hinge, sw, color):
    bar = Image.new('L', (S,S), 0)
    bd = ImageDraw.Draw(bar)
    h = y1 - y0; x = x0 - h; i = 0
    while x < x1 + h:
        if i % 2 == 0:
            poly = [(x, y1), (x + sw, y1), (x + sw + h*0.75, y0), (x + h*0.75, y0)]
            bd.polygon(rot(poly, *hinge, ang), fill=255)
        x += sw; i += 1
    clip = Image.new('L', (S,S), 0)
    ImageDraw.Draw(clip).polygon(rot([(x0,y0),(x1,y0),(x1,y1),(x0,y1)], *hinge, ang), fill=255)
    from PIL import ImageChops
    m = ImageChops.multiply(bar, clip)
    img.paste(Image.new('RGBA', (S,S), color if len(color)==4 else color+(255,)), (0,0), m)

def background(img, rounded=None):
    d = ImageDraw.Draw(img)
    if rounded is None:
        d.rectangle([0,0,S,S], fill=BG)
    else:
        d.rounded_rectangle([0,0,S-1,S-1], radius=rounded, fill=BG)
    return img

def save(img, path, size):
    img.resize((size, size), Image.LANCZOS).save(path)

if __name__ == '__main__':
    out = sys.argv[1]
    # full icon on a rounded square (legacy launchers, web)
    full = background(Image.new('RGBA', (S,S), (0,0,0,0)), rounded=int(S*0.22))
    mark(full, scale=0.95)
    full.save(f'{out}/full.png')
    # square, for maskable web icons: the mark inside the 80% safe zone
    sq = background(Image.new('RGBA', (S,S), (0,0,0,0)))
    mark(sq, scale=0.72)
    sq.save(f'{out}/square.png')
    # adaptive foreground: transparent, mark inside the 66/108 safe zone
    fg = Image.new('RGBA', (S,S), (0,0,0,0))
    mark(fg, scale=0.64)
    fg.save(f'{out}/foreground.png')
    print('ok')
