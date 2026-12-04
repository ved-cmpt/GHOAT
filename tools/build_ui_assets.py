"""
build_ui_assets.py - generates the Stage 4 UI art and registers it with
GameMaker (via gm_resources.py):

  sFontUI, sFontBody, sFontTitle   sprite fonts from Kenney's CC0 pixel
                                   fonts (tools/third_party/kenney-fonts)
  sTitleCity                       title-screen backdrop (night city and
                                   Bearington Central Bank)
  sStoryPanels                     six illustrated story-intro panels

Everything except the fonts is drawn procedurally here, plus the game's own
goat and bear sprites. Run from the project root:

    python tools/build_ui_assets.py [--only fonts|title|story] [--preview DIR]

Re-running replaces the generated sprites (and nothing else).
Requires Pillow.
"""

from __future__ import annotations

import argparse
import math
import random
import sys
from collections import deque
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gm_resources as gm  # noqa: E402

FONT_DIR = Path(__file__).resolve().parent / "third_party" / "kenney-fonts"

# --- Night Ledger palette (docs/ART_DIRECTION.md) ------------------------
INK = (20, 18, 24)
SOOT = (31, 27, 36)
ASH = (59, 52, 64)
SMOKE = (107, 97, 112)
DUST = (169, 157, 140)
BONE = (236, 227, 207)
RED = (200, 52, 58)
OXBLOOD = (122, 31, 38)
EMBER = (232, 168, 64)
MOSS = (141, 180, 110)

BAYER4 = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


def lerp(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def gradient(img, box, stops, steps=10):
    """Vertical gradient through `stops` [(t, rgb)], quantised into `steps`
    bands and Bayer-dithered so it reads as pixel art, not a smooth blend."""
    x1, y1, x2, y2 = box
    px = img.load()
    h = max(1, y2 - y1)
    for y in range(y1, y2):
        t = (y - y1) / h
        for x in range(x1, x2):
            tt = t * steps + (BAYER4[y % 4][x % 4] / 16.0 - 0.5)
            tt = min(max(round(tt) / steps, 0), 1)
            for i in range(len(stops) - 1):
                t0, c0 = stops[i]
                t1, c1 = stops[i + 1]
                if t0 <= tt <= t1:
                    px[x, y] = lerp(c0, c1, (tt - t0) / max(1e-6, t1 - t0)) + (255,)
                    break


def scale(im, k):
    return im.resize((im.width * k, im.height * k), Image.NEAREST)


def key_paper(im):
    """Clears the photographed paper around sBearOffice (flood fill from the
    border over light, low-saturation pixels, then drop small specks)."""
    im = im.copy()
    w, h = im.size
    px = im.load()

    def paper(c):
        r, g, b, a = c
        if a == 0:
            return True
        lo, hi = min(r, g, b), max(r, g, b)
        return (lo > 150 and hi - lo < 40) or (hi - lo < 18 and lo > 70)

    seen = set()
    q = deque((x, y) for x in range(w) for y in (0, h - 1))
    q.extend((x, y) for y in range(h) for x in (0, w - 1))
    while q:
        x, y = q.popleft()
        if (x, y) in seen or not (0 <= x < w and 0 <= y < h):
            continue
        seen.add((x, y))
        if not paper(px[x, y]):
            continue
        px[x, y] = (0, 0, 0, 0)
        q.extend(((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)))

    seen = set()
    for sy in range(h):
        for sx in range(w):
            if (sx, sy) in seen or px[sx, sy][3] == 0:
                continue
            comp, q = [], deque([(sx, sy)])
            seen.add((sx, sy))
            while q:
                x, y = q.popleft()
                comp.append((x, y))
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < w and 0 <= ny < h and (nx, ny) not in seen and px[nx, ny][3] > 0:
                        seen.add((nx, ny))
                        q.append((nx, ny))
            ys = [p[1] for p in comp]
            # Drop specks and the thin underline from the photographed sheet.
            if len(comp) < 200 or max(ys) - min(ys) < 8:
                for x, y in comp:
                    px[x, y] = (0, 0, 0, 0)
    return im.crop(im.getchannel("A").getbbox())


def silhouette(im, rgb):
    """Same shape as `im`, flat colour."""
    out = Image.new("RGBA", im.size, rgb + (0,))
    out.putalpha(im.getchannel("A").point(lambda a: 255 if a > 40 else 0))
    return out


# =====================================================================
#  Fonts
# =====================================================================
CHARS = "".join(chr(c) for c in range(32, 127))


def build_font(sprite_name, ttf, size):
    ft = ImageFont.truetype(str(FONT_DIR / ttf), size)
    ascent, descent = ft.getmetrics()
    h = ascent + descent
    w = max(math.ceil(ft.getlength(c)) for c in CHARS) + 2
    frames = []
    for c in CHARS:
        im = Image.new("RGBA", (w, h), (255, 255, 255, 0))
        d = ImageDraw.Draw(im)
        d.fontmode = "1"
        if c == " ":
            # An empty frame has no width in a proportional sprite font, so
            # the space carries two nearly invisible pixels at its edges.
            adv = max(2, round(ft.getlength(" ")))
            im.putpixel((0, h - 1), (255, 255, 255, 6))
            im.putpixel((adv - 1, h - 1), (255, 255, 255, 6))
        else:
            d.text((0, 0), c, font=ft, fill=(255, 255, 255, 255))
        frames.append(im)
    gm.sprite(sprite_name, frames, 0, 0, fps=0, replace=True)
    return frames


# =====================================================================
#  Title backdrop
# =====================================================================
def building(d, x1, x2, top, base, col, rng, lit=0.0, lit_col=EMBER, win=(3, 4), gap=(3, 4)):
    d.rectangle((x1, top, x2, base), fill=col)
    if lit <= 0:
        return
    ww, wh = win
    gx, gy = gap
    for wy in range(top + 6, base - 4, wh + gy):
        for wx in range(x1 + 3, x2 - ww - 1, ww + gx):
            if rng.random() < lit:
                c = lerp(lit_col, col, rng.random() * 0.45)
                d.rectangle((wx, wy, wx + ww - 1, wy + wh - 1), fill=c)


def build_title(preview: Path | None):
    W, H = 683, 384
    rng = random.Random(23)
    img = Image.new("RGBA", (W, H), INK + (255,))
    gradient(img, (0, 0, W, H), [(0.0, (14, 12, 18)), (0.45, (34, 22, 38)),
                                (0.75, (72, 30, 42)), (1.0, (120, 44, 46))], steps=14)
    d = ImageDraw.Draw(img)

    # Stars, densest at the top.
    for _ in range(140):
        x, y = rng.randrange(W), int(rng.random() ** 2 * 220)
        c = lerp(DUST, BONE, rng.random()) if rng.random() < 0.2 else lerp(SMOKE, DUST, rng.random())
        d.point((x, y), fill=c)

    # Moon with a halo, behind the bank's spire.
    mx, my, mr = 556, 92, 30
    for r, a in ((mr + 14, 18), (mr + 8, 30), (mr + 4, 45)):
        halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(halo).ellipse((mx - r, my - r, mx + r, my + r), fill=BONE + (a,))
        img.alpha_composite(halo)
    d.ellipse((mx - mr, my - mr, mx + mr, my + mr), fill=(232, 222, 200))
    for cx, cy, cr in ((-10, -6, 6), (8, 10, 4), (12, -12, 3), (-4, 14, 3)):
        d.ellipse((mx + cx - cr, my + cy - cr, mx + cx + cr, my + cy + cr), fill=(214, 202, 178))

    horizon = 318
    # Far skyline.
    x = -10
    while x < W:
        bw = rng.randint(18, 44)
        top = horizon - rng.randint(40, 120)
        building(d, x, x + bw, top, horizon + 10, (44, 30, 46), rng, lit=0.05, lit_col=(150, 90, 70))
        x += bw + rng.randint(0, 3)

    # Bearington Central Bank: a stepped art-deco tower.
    tx, tw = 470, 92
    tc = (30, 22, 34)
    rim = (96, 50, 62)
    tiers = [(tx, tx + tw, 120), (tx + 10, tx + tw - 10, 84), (tx + 22, tx + tw - 22, 56), (tx + 34, tx + tw - 34, 34)]
    for x1, x2, top in tiers:
        building(d, x1, x2, top, horizon + 20, tc, rng, lit=0.32, lit_col=EMBER, win=(2, 3), gap=(4, 4))
        d.line((x1, top, x1, horizon + 20), fill=rim)          # moonlight rim
        d.line((x1, top, x2, top), fill=rim)
    d.line((tx + tw // 2, 6, tx + tw // 2, 34), fill=tc, width=3)  # spire
    d.line((tx + tw // 2 - 1, 6, tx + tw // 2 - 1, 34), fill=rim)
    # Vertical neon BANK sign.
    sign = ImageFont.truetype(str(FONT_DIR / "Kenney Mini Square.ttf"), 8)
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    sx, sy = tx + tw + 6, 150
    gd.rectangle((sx - 3, sy - 4, sx + 9, sy + 48), fill=RED + (60,))
    img.alpha_composite(glow)
    d.rectangle((sx - 2, sy - 3, sx + 8, sy + 47), fill=(26, 18, 26), outline=OXBLOOD)
    d.fontmode = "1"
    for i, ch in enumerate("BANK"):
        d.text((sx, sy + i * 11), ch, font=sign, fill=(240, 90, 90))
    # Crest on the crown.
    d.rectangle((tx + 40, 64, tx + tw - 40, 76), fill=OXBLOOD)
    d.text((tx + 41, 64), "B", font=sign, fill=(240, 120, 110))

    # Mid skyline, closer and darker, with water towers.
    x = -6
    while x < W:
        bw = rng.randint(30, 70)
        if tx - 20 < x < tx + tw:
            x = tx + tw + 14
            continue
        top = horizon - rng.randint(10, 70)
        building(d, x, x + bw, top, H, (26, 20, 30), rng, lit=0.12, win=(3, 3), gap=(5, 5))
        if rng.random() < 0.35:
            wx = x + bw // 2
            d.rectangle((wx - 7, top - 14, wx + 7, top - 5), fill=(26, 20, 30))
            d.polygon([(wx - 8, top - 14), (wx, top - 20), (wx + 8, top - 14)], fill=(26, 20, 30))
            d.line((wx - 5, top - 5, wx - 5, top), fill=(26, 20, 30))
            d.line((wx + 5, top - 5, wx + 5, top), fill=(26, 20, 30))
        x += bw + rng.randint(2, 10)

    # Low fog along the street line.
    fog = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fog)
    for i in range(18):
        y = horizon - 10 + i * 2
        fd.line((0, y, W, y), fill=(150, 70, 72, max(0, 34 - i * 2)))
    img.alpha_composite(fog)

    # Foreground rooftop (the goat stands on its ledge in-game).
    roof_y = 336
    d.rectangle((0, roof_y, W, H), fill=(14, 12, 17))
    d.line((0, roof_y, W, roof_y), fill=ASH)
    d.line((0, roof_y + 1, W, roof_y + 1), fill=(36, 31, 40))
    for vx in (40, 120, 610):  # vents and a chimney
        d.rectangle((vx, roof_y - 14, vx + 16, roof_y), fill=(14, 12, 17))
        d.line((vx, roof_y - 14, vx + 16, roof_y - 14), fill=ASH)
    d.rectangle((300, roof_y - 34, 312, roof_y), fill=(14, 12, 17))
    d.line((300, roof_y - 34, 312, roof_y - 34), fill=ASH)
    # Antenna with a red aircraft light.
    d.line((640, roof_y - 60, 640, roof_y), fill=(30, 26, 34))
    d.point((640, roof_y - 61), fill=RED)

    out = scale(img, 2)
    gm.sprite("sTitleCity", [out], 0, 0, fps=0, replace=True)
    if preview:
        out.save(preview / "title.png")


# =====================================================================
#  Story panels
# =====================================================================
PW, PH = 640, 320


def panel_base(top, bottom, steps=10):
    img = Image.new("RGBA", (PW, PH), INK + (255,))
    gradient(img, (0, 0, PW, PH), [(0.0, top), (1.0, bottom)], steps=steps)
    return img


def paste_feet(img, spr, x, feet_y):
    """Pastes a sprite so its lowest opaque row lands on feet_y."""
    bb = spr.getchannel("A").getbbox()
    spr = spr.crop(bb)
    img.alpha_composite(spr, (int(x - spr.width / 2), int(feet_y - spr.height)))


def hills(d, base_y, amp, col, seed, step=4):
    rng = random.Random(seed)
    pts = [(0, PH)]
    ph = rng.random() * 6
    for x in range(0, PW + step, step):
        y = base_y + math.sin(x / 90 + ph) * amp + math.sin(x / 33 + ph * 2) * amp * 0.3
        pts.append((x, round(y)))
    pts.append((PW, PH))
    d.polygon(pts, fill=col)


def barn(d, x, ground, col, roof, trim):
    d.rectangle((x, ground - 70, x + 110, ground), fill=col)
    d.polygon([(x - 8, ground - 70), (x + 55, ground - 112), (x + 118, ground - 70)], fill=roof)
    d.rectangle((x + 40, ground - 44, x + 70, ground), fill=(30, 18, 16))
    d.line((x + 40, ground - 44, x + 70, ground), fill=trim, width=2)
    d.line((x + 70, ground - 44, x + 40, ground), fill=trim, width=2)
    d.rectangle((x + 46, ground - 92, x + 64, ground - 78), fill=(255, 196, 110))


def fence(d, y, x1, x2, col):
    for fx in range(x1, x2, 18):
        d.rectangle((fx, y - 16, fx + 2, y), fill=col)
    d.line((x1, y - 12, x2, y - 12), fill=col, width=2)
    d.line((x1, y - 6, x2, y - 6), fill=col, width=2)


def build_story(preview: Path | None):
    goat = gm.sprite_frames("sGoatIdle")[0]
    goat2 = scale(goat, 2)
    goat_run = scale(gm.sprite_frames("sGoatRun")[2], 2)
    family = scale(gm.sprite_frames("sPlayer")[0], 1)
    bear = key_paper(gm.sprite_frames("sBearOffice")[0])
    bear_small = bear.resize((round(bear.width * 0.62), round(bear.height * 0.62)), Image.NEAREST)
    wolf = scale(gm.sprite_frames("sWolfCop")[0], 2)
    cash = scale(gm.sprite_frames("sCash")[0], 2)
    gold = scale(gm.sprite_frames("sGoldBar")[0], 2)
    sack = scale(gm.sprite_frames("sVaultLoot")[0], 2)
    rng = random.Random(7)
    frames = []
    small = ImageFont.truetype(str(FONT_DIR / "Kenney Mini Square.ttf"), 8)
    title = ImageFont.truetype(str(FONT_DIR / "Kenney High Square.ttf"), 16)

    # 1 - The farm at dusk: five generations on the same land.
    img = panel_base((44, 30, 52), (226, 128, 84), steps=12)
    d = ImageDraw.Draw(img)
    d.ellipse((470, 150, 540, 220), fill=(250, 196, 120))
    hills(d, 214, 14, (96, 60, 70), 1)
    hills(d, 236, 10, (66, 44, 54), 2)
    barn(d, 400, 268, (122, 44, 42), (58, 34, 40), (210, 170, 140))
    d.rectangle((0, 268, PW, PH), fill=(52, 36, 34))
    fence(d, 268, 0, 380, (40, 26, 26))
    paste_feet(img, goat2, 210, 274)
    fam = family.copy()
    paste_feet(img, fam, 290, 274)
    paste_feet(img, fam.resize((44, 44), Image.NEAREST), 330, 274)
    frames.append(img)

    # 2 - Bearington City: one bear owns the bank, the land and the council.
    img = panel_base((14, 12, 20), (70, 28, 40), steps=12)
    d = ImageDraw.Draw(img)
    for _ in range(80):
        d.point((rng.randrange(PW), rng.randrange(150)), fill=DUST)
    x = 0
    while x < PW:
        bw = rng.randint(24, 60)
        top = 300 - rng.randint(60, 170)
        building(d, x, x + bw, top, PH, (34, 26, 40), rng, lit=0.1, win=(3, 3), gap=(4, 5))
        x += bw + 2
    tx = 250
    for x1, x2, top in ((tx, tx + 140, 70), (tx + 16, tx + 124, 40), (tx + 34, tx + 106, 18)):
        building(d, x1, x2, top, PH, (24, 18, 28), rng, lit=0.35, win=(3, 4), gap=(4, 4))
        d.line((x1, top, x1, PH), fill=(110, 52, 62))
    d.rectangle((tx + 20, 96, tx + 120, 116), fill=OXBLOOD)
    d.fontmode = "1"
    d.text((tx + 26, 100), "BEARINGTON", font=small, fill=(250, 150, 140))
    for a in (-0.5, 0.35):  # searchlights
        beam = Image.new("RGBA", (PW, PH), (0, 0, 0, 0))
        bd = ImageDraw.Draw(beam)
        bx, by = tx + 70, 40
        ex = bx + math.sin(a) * 400
        ey = by - math.cos(a) * 400
        bd.polygon([(bx, by), (ex - 30, ey), (ex + 30, ey)], fill=(255, 220, 180, 26))
        img.alpha_composite(beam)
    paste_feet(img, bear_small, 520, PH - 6)
    frames.append(img)

    # 3 - The rent: tripled, with a paw-print seal.
    img = panel_base((40, 28, 30), (24, 18, 22), steps=8)
    d = ImageDraw.Draw(img)
    d.rectangle((0, 230, PW, PH), fill=(58, 38, 30))        # table
    d.line((0, 230, PW, 230), fill=(92, 62, 44), width=2)
    note = Image.new("RGBA", (220, 170), (236, 227, 207, 255))
    nd = ImageDraw.Draw(note)
    nd.fontmode = "1"
    nd.rectangle((0, 0, 219, 169), outline=(170, 150, 120))
    nd.text((14, 10), "BEARINGTON CENTRAL BANK", font=small, fill=(60, 40, 40))
    nd.line((14, 24, 206, 24), fill=(170, 150, 120))
    nd.text((14, 34), "FINAL NOTICE", font=title, fill=OXBLOOD)
    for i, line in enumerate(("Rent for the Goat farm is", "hereby raised by 300%.", "Pay by the end of the season",
                              "or the land reverts to", "the bank.")):
        nd.text((14, 60 + i * 12), line, font=small, fill=(60, 44, 40))
    nd.ellipse((150, 118, 196, 164), outline=RED, width=3)
    nd.text((158, 134), "PAID?", font=small, fill=RED)
    note = note.rotate(-6, resample=Image.NEAREST, expand=True)
    img.alpha_composite(note, (110, 70))
    paste_feet(img, bear_small, 500, 300)
    frames.append(img)

    # 4 - The grass dies: he dammed the creek for a golf course.
    img = panel_base((150, 120, 96), (196, 150, 104), steps=8)
    d = ImageDraw.Draw(img)
    d.ellipse((60, 40, 110, 90), fill=(250, 226, 170))
    hills(d, 190, 8, (150, 118, 76), 4)
    d.rectangle((0, 250, PW, PH), fill=(122, 92, 58))
    for _ in range(140):  # dead grass tufts
        gx, gy = rng.randrange(PW), rng.randrange(250, PH)
        d.line((gx, gy, gx + rng.choice((-2, 2)), gy - 4), fill=(168, 134, 82))
    for cx in range(0, PW, 46):  # cracked earth
        d.line((cx, 270 + (cx % 3) * 6, cx + 30, 286), fill=(94, 70, 44))
    fence(d, 250, 300, PW, (92, 66, 46))
    d.rectangle((120, 214, 150, 250), fill=(108, 100, 96))   # dry well
    d.rectangle((116, 210, 154, 216), fill=(80, 74, 72))
    paste_feet(img, goat2, 250, 262)
    frames.append(img)

    # 5 - The plan: a blueprint of the bank pinned up in the barn.
    img = panel_base((44, 30, 28), (30, 20, 20), steps=8)
    d = ImageDraw.Draw(img)
    for bx in range(0, PW, 28):  # barn boards
        d.line((bx, 0, bx, 260), fill=(54, 36, 32))
    d.rectangle((0, 260, PW, PH), fill=(40, 26, 22))
    glow = Image.new("RGBA", (PW, PH), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((250, 10, 390, 150), fill=(255, 190, 110, 34))
    img.alpha_composite(glow)
    d.line((320, 0, 320, 52), fill=(20, 14, 14))           # lantern cord
    d.rectangle((312, 52, 328, 56), fill=(30, 22, 20))
    d.rectangle((313, 57, 327, 75), fill=(255, 206, 130))
    d.rectangle((312, 76, 328, 79), fill=(30, 22, 20))
    bp = Image.new("RGBA", (250, 170), (32, 46, 56, 255))
    bd = ImageDraw.Draw(bp)
    bd.fontmode = "1"
    for gx in range(0, 250, 10):
        bd.line((gx, 0, gx, 170), fill=(44, 60, 72))
    for gy in range(0, 170, 10):
        bd.line((0, gy, 250, gy), fill=(44, 60, 72))
    for fy in (30, 70, 110, 150):  # floors and zig-zag stairs
        bd.line((20, fy, 230, fy), fill=(200, 210, 210), width=2)
    bd.line((70, 30, 180, 70), fill=(200, 210, 210))
    bd.line((180, 70, 70, 110), fill=(200, 210, 210))
    bd.line((70, 110, 180, 150), fill=(200, 210, 210))
    bd.rectangle((196, 128, 226, 150), outline=RED, width=2)
    bd.text((190, 116), "VAULT", font=small, fill=RED)
    bd.line((40, 8, 40, 30), fill=RED)
    bd.text((46, 10), "IN", font=small, fill=RED)
    img.alpha_composite(bp, (60, 50))
    for px_, py_ in ((60, 50), (306, 50), (60, 216), (306, 216)):
        d.ellipse((px_ - 3, py_ - 3, px_ + 3, py_ + 3), fill=RED)
    paste_feet(img, goat2, 470, 278)
    frames.append(img)

    # 6 - Every stolen dollar: gear for the goat, life for the farm.
    img = panel_base((18, 14, 22), (60, 24, 34), steps=10)
    d = ImageDraw.Draw(img)
    for _ in range(60):
        d.point((rng.randrange(PW), rng.randrange(PH)), fill=ASH)
    d.rectangle((0, 262, PW, PH), fill=(14, 12, 17))
    d.line((0, 262, PW, 262), fill=ASH)
    paste_feet(img, goat_run, 150, 268)
    paste_feet(img, wolf, 540, 268)
    paste_feet(img, sack, 360, 266)
    for i in range(7):
        it = cash if i % 2 == 0 else gold
        ax = 250 + i * 36
        ay = 150 - int(math.sin(i / 6 * math.pi) * 70)
        img.alpha_composite(it, (ax - it.width // 2, ay - it.height // 2))
    frames.append(img)

    # Frame every panel: thin bone rule with notched corners.
    out = []
    for img in frames:
        d = ImageDraw.Draw(img)
        d.rectangle((0, 0, PW - 1, PH - 1), outline=INK, width=3)
        d.rectangle((3, 3, PW - 4, PH - 4), outline=(80, 72, 70))
        out.append(scale(img, 2))
    gm.sprite("sStoryPanels", out, 0, 0, fps=0, replace=True)
    if preview:
        sheet = Image.new("RGBA", (PW * 2, PH * 3), INK + (255,))
        for i, f in enumerate(frames):
            sheet.alpha_composite(f, ((i % 2) * PW, (i // 2) * PH))
        sheet.save(preview / "story.png")


# =====================================================================
#  Upgrade icons (32 x 32, drawn 3x in the shop)
# =====================================================================
def icon_canvas():
    return Image.new("RGBA", (32, 32), (0, 0, 0, 0))


def outline(im, col=INK):
    """Adds a 1 px outline around every opaque pixel, for readability."""
    src = im.copy()
    px = src.load()
    out = im.load()
    for y in range(32):
        for x in range(32):
            if px[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < 32 and 0 <= ny < 32 and px[nx, ny][3] > 0:
                        out[x, y] = col + (255,)
                        break
    return im


def build_icons(preview):
    icons = {}

    im = icon_canvas(); d = ImageDraw.Draw(im)          # dash: hoof print + speed lines
    for i, y in enumerate((9, 15, 21)):
        d.rectangle((3 + i * 2, y, 12, y + 2), fill=RED)
    d.polygon([(14, 7), (25, 7), (28, 14), (28, 25), (14, 25)], fill=BONE)
    d.rectangle((14, 21, 28, 25), fill=DUST)
    d.line((21, 9, 21, 25), fill=DUST)
    icons["sIconDash"] = im

    im = icon_canvas(); d = ImageDraw.Draw(im)          # horn: thick base curling to a point
    import math as _m
    steps = 26
    for k in range(steps):
        f = k / (steps - 1)
        ang = _m.radians(200 + f * 250)
        rad = 11 - f * 5
        x = 17 + _m.cos(ang) * rad
        y = 15 + _m.sin(ang) * rad
        w = 5.5 - f * 4.5
        col = DUST if k % 5 == 0 else BONE
        d.ellipse((x - w, y - w, x + w, y + w), fill=col)
    d.rectangle((3, 22, 10, 28), fill=RED)
    icons["sIconHorn"] = im

    im = icon_canvas(); d = ImageDraw.Draw(im)          # double jump: two chevrons
    for off, col in ((0, BONE), (10, RED)):
        d.polygon([(4, 16 + off - 6), (16, 4 + off - 6), (28, 16 + off - 6),
                   (28, 22 + off - 6), (16, 10 + off - 6), (4, 22 + off - 6)], fill=col)
    icons["sIconDoubleJump"] = im

    im = icon_canvas(); d = ImageDraw.Draw(im)          # charge: horn with a burst
    for a in range(0, 360, 45):
        import math as _m
        d.line((16, 16, 16 + _m.cos(_m.radians(a)) * 14, 16 + _m.sin(_m.radians(a)) * 14), fill=EMBER, width=2)
    d.ellipse((9, 9, 23, 23), fill=RED)
    d.ellipse((13, 13, 19, 19), fill=BONE)
    icons["sIconCharge"] = im

    im = icon_canvas(); d = ImageDraw.Draw(im)          # spirit: a faded goat-head ghost
    d.ellipse((7, 6, 25, 22), fill=(169, 157, 140, 200))
    d.polygon([(7, 14), (25, 14), (25, 28), (21, 25), (16, 28), (11, 25), (7, 28)], fill=(169, 157, 140, 200))
    d.polygon([(8, 7), (4, 2), (11, 6)], fill=BONE)
    d.polygon([(24, 7), (28, 2), (21, 6)], fill=BONE)
    d.rectangle((11, 13, 13, 15), fill=INK)
    d.rectangle((19, 13, 21, 15), fill=INK)
    icons["sIconSpirit"] = im

    im = icon_canvas(); d = ImageDraw.Draw(im)          # grass
    d.rectangle((3, 24, 28, 28), fill=(96, 70, 48))
    for x, h in ((6, 12), (10, 18), (14, 14), (18, 20), (22, 13), (26, 16)):
        d.line((x, 24, x + (1 if x % 4 else -1), 24 - h), fill=MOSS, width=2)
    d.rectangle((13, 8, 15, 10), fill=RED)
    icons["sIconGrass"] = im

    im = icon_canvas(); d = ImageDraw.Draw(im)          # fence
    for x in (5, 14, 23):
        d.polygon([(x, 9), (x + 2, 6), (x + 4, 9), (x + 4, 28), (x, 28)], fill=(176, 128, 80))
    d.rectangle((3, 12, 29, 15), fill=(140, 98, 60))
    d.rectangle((3, 20, 29, 23), fill=(140, 98, 60))
    icons["sIconFence"] = im

    im = icon_canvas(); d = ImageDraw.Draw(im)          # sprinkler
    d.rectangle((14, 16, 17, 28), fill=SMOKE)
    d.rectangle((10, 26, 21, 28), fill=ASH)
    d.rectangle((11, 13, 20, 16), fill=DUST)
    for x, y in ((6, 10), (9, 5), (16, 3), (23, 5), (26, 10), (4, 16), (28, 16)):
        d.rectangle((x, y, x + 1, y + 2), fill=(150, 200, 220))
    icons["sIconSprinkler"] = im

    im = icon_canvas(); d = ImageDraw.Draw(im)          # coop: a small hen house
    d.polygon([(3, 15), (16, 5), (29, 15)], fill=RED)
    d.rectangle((6, 15, 26, 28), fill=(176, 128, 80))
    d.rectangle((13, 20, 19, 28), fill=INK)
    d.ellipse((20, 22, 26, 28), fill=BONE)
    d.rectangle((22, 21, 23, 22), fill=RED)
    icons["sIconCoop"] = im

    im = icon_canvas(); d = ImageDraw.Draw(im)          # paint: bucket and brush
    d.polygon([(6, 14), (22, 14), (20, 28), (8, 28)], fill=SMOKE)
    d.rectangle((6, 13, 22, 17), fill=RED)
    d.rectangle((9, 17, 11, 21), fill=RED)
    d.line((24, 3, 17, 12), fill=(176, 128, 80), width=3)
    d.rectangle((15, 11, 20, 14), fill=RED)
    icons["sIconPaint"] = im

    for name, im in icons.items():
        gm.sprite(name, [outline(im)], 16, 16, fps=0, replace=True)
    if preview:
        sheet = Image.new("RGBA", (len(icons) * 100, 100), SOOT + (255,))
        for i, im in enumerate(icons.values()):
            sheet.alpha_composite(scale(im, 3), (i * 100 + 2, 2))
        sheet.save(preview / "icons.png")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--only", choices=["fonts", "title", "story", "icons"])
    ap.add_argument("--preview", type=Path)
    a = ap.parse_args()
    if a.preview:
        a.preview.mkdir(parents=True, exist_ok=True)
    if a.only in (None, "fonts"):
        build_font("sFontUI", "Kenney Mini Square.ttf", 8)
        build_font("sFontBody", "Kenney Pixel.ttf", 16)
        build_font("sFontTitle", "Kenney High Square.ttf", 16)
    if a.only in (None, "title"):
        build_title(a.preview)
    if a.only in (None, "story"):
        build_story(a.preview)
    if a.only in (None, "icons"):
        build_icons(a.preview)


if __name__ == "__main__":
    main()
