"""
build_farm_assets.py - the redesigned Goat farm (polish pass).

A dusk scene in the same pixel style and palette family as the title screen
(sTitleCity): Bayer-dithered gradients, silhouettes with warm rim light,
and Bearington City glowing on the horizon. Drawn at a native 960 x 384 and
scaled 2x, like the title.

Sprites (all registered via gm_resources.py, drawn by oSceneDecor):

  sFarmSky       screen-locked sky (683 x 384 native)
  sFarmFar       distant hills and the Bearington skyline (parallax 0.15)
  sFarmMid       rolling hills, tree line, windmill, crop rows (parallax 0.45)
  sFarmMain      farmhouse, old oak, silo, back yard (world-locked)
  sFarmGroundV   ground: frame 0 dead and cracked, frame 1 lush (Greener Grass)
  sFarmFenceV    fence: frame 0 broken, frame 1 new (New Fence)
  sFarmCoopV     coop: frame 0 shack, frame 1 proper coop (Chicken Coop)
  sFarmBarnV     barn: frame 0 faded and peeling, frame 1 fresh paint and sign (Fresh Paint)
  sFarmProps     mailbox, pump, wheelbarrow, hay, barrels, lantern, tire swing
  sFarmFront     foreground tufts and leaves in front of the goat

The walking line is world y = 640 (native 320). Doors and NPCs stay where
the room expects them: barn door centred on x 1440, Mama Goat at 470.

    python tools/build_farm_assets.py [--preview DIR]
"""

from __future__ import annotations

import argparse
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gm_resources as gm  # noqa: E402
from build_ui_assets import BAYER4, FONT_DIR, gradient, lerp, scale  # noqa: E402

NW, NH = 960, 384          # native world size (world is 1920 x 768)
SW = 683                   # native screen width (sky)
G = 320                    # native ground line

# --- Dusk palette ---------------------------------------------------------
SKY = [(0.0, (26, 19, 38)), (0.30, (56, 34, 60)), (0.55, (118, 56, 74)),
       (0.75, (198, 100, 80)), (0.90, (238, 158, 100)), (1.0, (248, 190, 122))]
SUN = (255, 220, 160)
FAR_HILL = (122, 68, 86)
CITY = (88, 50, 70)
MID_HILL = (84, 54, 68)
MID_HILL2 = (68, 46, 58)
TREE_LINE = (52, 38, 50)
EARTH_D, EARTH, EARTH_L = (46, 32, 32), (64, 44, 40), (86, 62, 54)
RIM = (236, 150, 104)       # warm sun rim light
WIN = (255, 198, 122)
WIN_D = (214, 140, 80)
INK = (20, 18, 24)


def blank(w=NW, h=NH):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def dither_fill(img, box, c1, c2, t=0.5):
    """Checker-dithered mix of two colours (t = share of c2)."""
    px = img.load()
    x1, y1, x2, y2 = box
    for y in range(max(0, y1), min(img.height, y2)):
        for x in range(max(0, x1), min(img.width, x2)):
            px[x, y] = (c2 if BAYER4[y % 4][x % 4] / 16 < t else c1) + (255,)


def ridge(d, base, amp, col, seed, w=NW, freq=(70, 23), top=None):
    rng = random.Random(seed)
    ph = rng.random() * 9
    pts = [(0, NH)]
    for x in range(0, w + 4, 2):
        y = base + math.sin(x / freq[0] + ph) * amp + math.sin(x / freq[1] + ph * 1.7) * amp * 0.35
        if top is not None:
            y = max(y, top)
        pts.append((x, round(y)))
    pts.append((w, NH))
    d.polygon(pts, fill=col)
    return pts


def rim_line(img, pts, col, alpha=160):
    """Lights the top edge of a ridge polygon."""
    ov = blank(img.width, img.height)
    od = ImageDraw.Draw(ov)
    edge = [p for p in pts[1:-1]]
    od.line(edge, fill=col + (alpha,), width=1)
    img.alpha_composite(ov)


# =====================================================================
#  Sky, far and mid layers
# =====================================================================
def build_sky():
    rng = random.Random(4)
    img = Image.new("RGBA", (SW, NH), INK + (255,))
    gradient(img, (0, 0, SW, NH), SKY, steps=16)
    d = ImageDraw.Draw(img)
    for _ in range(50):                                   # first stars
        x, y = rng.randrange(SW), int(rng.random() ** 2.5 * 120)
        d.point((x, y), fill=(200, 180, 190))
    sx, sy, sr = 440, 262, 34                             # the low sun
    for r, a in ((sr + 40, 22), (sr + 24, 34), (sr + 12, 50)):
        halo = blank(SW, NH)
        ImageDraw.Draw(halo).ellipse((sx - r, sy - r, sx + r, sy + r), fill=SUN + (a,))
        img.alpha_composite(halo)
    d.ellipse((sx - sr, sy - sr, sx + sr, sy + sr), fill=SUN)
    for k, yy in enumerate(range(sy + 6, sy + sr, 6)):    # sunset banding
        d.line((sx - sr, yy, sx + sr, yy), fill=(244, 170, 110), width=1 + k // 2)
    # Long cloud streaks, lit from below.
    for cy, cx, ln in ((74, 80, 180), (96, 300, 140), (128, 520, 120), (150, 120, 220), (182, 380, 160), (206, 40, 120)):
        for k in range(3):
            y = cy + k * 3
            x1 = cx + k * 10 + rng.randint(-6, 6)
            x2 = x1 + ln - k * 26
            d.line((x1, y, x2, y), fill=(96, 50, 70) if k == 0 else (156, 76, 82), width=2)
        d.line((cx + 16, cy + 8, cx + ln - 70, cy + 8), fill=(232, 136, 96), width=1)
    for bx, by in ((150, 110), (162, 116), (171, 108), (520, 70)):   # distant birds
        d.line((bx - 3, by - 2, bx, by, bx + 3, by - 2), fill=(44, 28, 44))
    return img


def build_far():
    img = blank()
    d = ImageDraw.Draw(img)
    rng = random.Random(9)
    # Bearington City on the horizon, with the bank tower and its red light.
    x = 560
    while x < 900:
        bw = rng.randint(8, 20)
        top = 250 - rng.randint(8, 34)
        d.rectangle((x, top, x + bw, 270), fill=CITY)
        for _ in range(rng.randint(0, 3)):
            wx, wy = rng.randint(x + 1, x + bw - 2), rng.randint(top + 3, 266)
            d.point((wx, wy), fill=(236, 160, 90))
        x += bw + rng.randint(0, 3)
    tx = 700
    for x1, x2, top in ((tx, tx + 22, 186), (tx + 4, tx + 18, 170), (tx + 8, tx + 14, 156)):
        d.rectangle((x1, top, x2, 270), fill=(76, 42, 62))
    d.line((tx + 11, 140, tx + 11, 156), fill=(76, 42, 62))
    d.point((tx + 11, 139), fill=(255, 80, 70))
    for wy in range(190, 266, 6):
        for wx in range(tx + 2, tx + 21, 4):
            if rng.random() < 0.3:
                d.point((wx, wy), fill=(236, 160, 90))
    pts = ridge(d, 262, 9, FAR_HILL, 3, freq=(110, 37))
    rim_line(img, pts, (214, 120, 100), 120)
    return img


def build_mid():
    img = blank()
    d = ImageDraw.Draw(img)
    rng = random.Random(21)
    pts = ridge(d, 270, 12, MID_HILL, 5, freq=(90, 31))
    rim_line(img, pts, RIM, 110)
    # Tree line along the hill crest.
    for x in range(0, NW, 5):
        y = None
        for px_, py_ in pts:
            if px_ >= x:
                y = py_
                break
        if y is None or rng.random() < 0.25:
            continue
        h = rng.randint(6, 16)
        d.polygon([(x - 4, y + 2), (x, y - h), (x + 4, y + 2)], fill=TREE_LINE)
    # An old windmill on the hill.
    wx, wy = 380, 262
    d.polygon([(wx - 5, wy + 20), (wx - 2, wy - 18), (wx + 2, wy - 18), (wx + 5, wy + 20)], fill=TREE_LINE)
    for a in (20, 110, 200, 290):
        ex = wx + math.cos(math.radians(a)) * 16
        ey = wy - 20 + math.sin(math.radians(a)) * 16
        d.line((wx, wy - 20, ex, ey), fill=TREE_LINE, width=2)
    pts2 = ridge(d, 294, 6, MID_HILL2, 8, freq=(130, 41))
    rim_line(img, pts2, (200, 110, 90), 90)
    # Ploughed crop rows on the near slope.
    for row in range(5):
        y = 300 + row * 4
        d.line((0, y, NW, y), fill=(84, 58, 60) if row % 2 else (98, 66, 62))
    return img


# =====================================================================
#  Buildings
# =====================================================================
def planks(d, x1, y1, x2, y2, c1, c2, step=6, vertical=True):
    d.rectangle((x1, y1, x2, y2), fill=c1)
    if vertical:
        for x in range(x1, x2, step):
            d.line((x, y1, x, y2), fill=c2)
    else:
        for y in range(y1, y2, step):
            d.line((x1, y, x2, y), fill=c2)


def window(d, x, y, w=14, h=18, lit=True):
    d.rectangle((x - 2, y - 2, x + w + 1, y + h + 1), fill=(196, 176, 160))
    d.rectangle((x, y, x + w - 1, y + h - 1), fill=WIN if lit else (40, 30, 40))
    if lit:
        d.rectangle((x, y + h // 2, x + w - 1, y + h - 1), fill=WIN_D)
    d.line((x + w // 2, y, x + w // 2, y + h - 1), fill=(150, 120, 110))
    d.line((x, y + h // 2, x + w - 1, y + h // 2), fill=(150, 120, 110))


def shingles(d, poly_top_y, x1, x2, y2, col, col2):
    for y in range(poly_top_y, y2, 4):
        off = 0 if (y // 4) % 2 else 3
        for x in range(x1 + off, x2, 6):
            d.point((x, y), fill=col2)


def oak(d, img):
    # Trunk and roots, left edge.
    d.polygon([(22, G), (30, 200), (44, 200), (52, G)], fill=(58, 40, 40))
    d.line((44, 200, 44, G), fill=(150, 90, 70))
    d.polygon([(30, 214), (2, 176), (8, 172), (36, 204)], fill=(58, 40, 40))
    d.polygon([(42, 210), (84, 178), (88, 184), (46, 216)], fill=(58, 40, 40))
    # Foliage: many small leaf clumps inside a few big masses, darker low
    # and inside, warmer where the low sun catches the upper right.
    rng = random.Random(2)
    masses = [(10, 122, 50), (56, 112, 46), (30, 80, 44), (86, 150, 32), (-12, 162, 36), (72, 86, 32)]
    clumps = []
    for _ in range(340):
        mx, my, mr = rng.choice(masses)
        a = rng.random() * 6.283
        r = math.sqrt(rng.random()) * mr
        clumps.append((mx + math.cos(a) * r, my + math.sin(a) * r, rng.randint(4, 8)))
    for x, y, r in sorted(clumps, key=lambda c: -c[1]):
        light = (x - 20) / 90 - (y - 120) / 90           # up and right = lit
        if light > 0.55:
            col = (92, 88, 62)
        elif light > 0.1:
            col = (62, 70, 54)
        else:
            col = (40, 48, 42)
        d.ellipse((x - r, y - r, x + r, y + r), fill=col)
    for x, y, r in clumps[::7]:                           # leaf speckles
        d.point((x, y), fill=(30, 36, 32))


def farmhouse(d):
    x1, x2 = 90, 300
    wall_top, wall_bot = 196, G
    # Walls: horizontal clapboard, warm rim on the left.
    planks(d, x1, wall_top, x2, wall_bot, (104, 82, 82), (84, 66, 68), step=5, vertical=False)
    d.line((x1, wall_top, x1, wall_bot), fill=RIM)
    # Roof (gable) with shingles and a lit ridge.
    d.polygon([(x1 - 12, wall_top + 2), (195, 128), (x2 + 12, wall_top + 2)], fill=(62, 42, 52))
    shingles(d, 132, x1 - 10, x2 + 10, wall_top, None, (80, 54, 62))
    d.line((x1 - 12, wall_top + 2, 195, 128), fill=(200, 116, 92), width=2)
    # Chimney.
    d.rectangle((240, 132, 256, 168), fill=(96, 56, 52))
    d.rectangle((238, 128, 258, 134), fill=(70, 44, 44))
    # Upstairs windows and a round attic window.
    window(d, 120, 214)
    window(d, 168, 214)
    window(d, 240, 214, lit=False)
    d.ellipse((186, 160, 204, 178), fill=(196, 176, 160))
    d.ellipse((189, 163, 201, 175), fill=WIN_D)
    # Porch: roof, posts, steps, door, downstairs windows.
    d.rectangle((x1 - 6, 252, x2 + 6, 258), fill=(70, 48, 54))
    d.line((x1 - 6, 252, x2 + 6, 252), fill=(200, 116, 92))
    for px in (x1, 160, 230, x2 - 4):
        d.rectangle((px, 258, px + 4, G), fill=(196, 176, 160))
    d.rectangle((182, 272, 206, G), fill=(70, 44, 40))      # door
    d.rectangle((186, 276, 202, 290), fill=WIN_D)
    d.point((202, 300), fill=(220, 190, 120))
    window(d, 118, 276, 18, 20)
    window(d, 246, 276, 18, 20)
    d.rectangle((x1 - 8, G - 6, x2 + 8, G), fill=(84, 60, 56))   # porch boards
    d.line((x1 - 8, G - 6, x2 + 8, G - 6), fill=(150, 110, 90))


def silo(d):
    x1, x2 = 520, 562
    d.rectangle((x1, 132, x2, G), fill=(104, 96, 104))
    for x in range(x1, x2, 5):
        d.line((x, 132, x, G), fill=(88, 82, 92))
    for y in range(150, G, 22):
        d.line((x1, y, x2, y), fill=(76, 70, 80), width=2)
    d.line((x1, 132, x1, G), fill=RIM)
    d.pieslice((x1, 112, x2, 152), 180, 360, fill=(90, 82, 92))
    d.arc((x1, 112, x2, 152), 180, 270, fill=RIM, width=2)
    for _ in range(40):                                         # rust streaks
        x = random.randint(x1 + 2, x2 - 2)
        y = random.randint(160, G - 10)
        d.line((x, y, x, y + random.randint(3, 10)), fill=(130, 80, 62))
    d.rectangle((x2 - 10, 140, x2 - 6, G), fill=(70, 64, 72))   # ladder rail


def barn(fresh: bool):
    img = blank()
    d = ImageDraw.Draw(img)
    x1, x2 = 588, 892
    wall_top = 186
    if fresh:
        wall, seam, trim = (150, 44, 46), (122, 34, 40), (226, 212, 194)
    else:
        wall, seam, trim = (112, 78, 76), (94, 64, 64), (150, 136, 124)
    # Gambrel roof.
    roof = [(x1 - 14, wall_top + 2), (x1 + 20, 132), (740, 96), (x2 - 20, 132), (x2 + 14, wall_top + 2)]
    d.polygon(roof, fill=(58, 40, 48))
    for y in range(100, wall_top, 4):
        off = 0 if (y // 4) % 2 else 3
        for x in range(x1 - 10 + off, x2 + 10, 7):
            d.point((x, y), fill=(76, 52, 60))
    d.line(roof[:3], fill=(200, 116, 92), width=2)
    # Walls.
    planks(d, x1, wall_top, x2, G, wall, seam, step=6)
    d.line((x1, wall_top, x1, G), fill=RIM)
    if not fresh:
        rng = random.Random(13)
        for _ in range(16):                                      # peeling patches
            px, py = rng.randint(x1 + 4, x2 - 20), rng.randint(wall_top + 6, G - 20)
            d.rectangle((px, py, px + rng.randint(6, 18), py + rng.randint(3, 8)), fill=(140, 116, 104))
        for bx in (614, 846, 866):                               # missing boards
            d.rectangle((bx, 230, bx + 5, 274), fill=(34, 24, 28))
    # Trim, X-braced side doors.
    for sx1, sx2 in ((604, 676), (804, 876)):
        d.rectangle((sx1, 232, sx2, G), outline=trim, width=2)
        d.line((sx1, 232, sx2, G), fill=trim, width=2)
        d.line((sx2, 232, sx1, G), fill=trim, width=2)
    d.rectangle((x1, wall_top, x2, wall_top + 3), fill=trim)
    # Hayloft door.
    d.rectangle((722, 134, 758, 176), fill=(40, 28, 30))
    d.rectangle((722, 134, 758, 176), outline=trim, width=2)
    d.rectangle((726, 168, 754, 174), fill=(214, 170, 90))
    # Big open doorway, centred on world x 1440 (native 720), warm inside.
    d.rectangle((694, 222, 746, G), fill=(30, 20, 24))
    dither_fill(img, (696, 262, 745, G), (30, 20, 24), (92, 52, 36), 0.35)   # lantern light inside
    dither_fill(img, (696, 294, 745, G), (92, 52, 36), (150, 92, 52), 0.4)
    d.rectangle((704, 300, 726, 312), fill=(150, 116, 62))                     # a hay bale inside
    d.line((704, 305, 726, 305), fill=(118, 90, 50))
    d.line((734, 240, 734, 262), fill=(20, 14, 16))                            # hanging lantern
    d.rectangle((731, 262, 737, 270), fill=WIN)
    d.rectangle((694, 222, 746, G), outline=trim, width=2)
    # Sign: missing on the faded barn, fresh GOAT FARM board when painted.
    if fresh:
        d.rectangle((682, 196, 758, 216), fill=(70, 46, 38))
        d.rectangle((682, 196, 758, 216), outline=trim)
        ft = ImageFont.truetype(str(FONT_DIR / "Kenney Mini Square.ttf"), 8)
        d.fontmode = "1"
        d.text((690, 202), "GOAT FARM", font=ft, fill=(240, 224, 196))
    else:
        d.rectangle((690, 200, 744, 212), fill=(86, 62, 56))
        d.line((690, 200, 744, 212), fill=(60, 42, 40))
    return img


def coop(fresh: bool):
    img = blank()
    d = ImageDraw.Draw(img)
    if not fresh:
        # A lean-to of grey boards and a tarp.
        d.polygon([(426, 280), (496, 268), (500, 274), (430, 286)], fill=(84, 92, 104))
        planks(d, 432, 284, 492, G, (104, 92, 88), (80, 70, 70), step=5)
        d.rectangle((452, 298, 470, G), fill=(30, 22, 26))
        d.line((440, 290, 448, 318), fill=(60, 50, 50))
    else:
        d.rectangle((430, 300, 434, G), fill=(70, 50, 46))
        d.rectangle((490, 300, 494, G), fill=(70, 50, 46))
        d.polygon([(420, 262), (462, 236), (504, 262)], fill=(150, 44, 46))
        d.line((420, 262, 462, 236), fill=(226, 140, 110), width=2)
        planks(d, 426, 262, 498, 300, (196, 176, 160), (168, 150, 136), step=6)
        d.rectangle((444, 276, 458, 290), fill=WIN)
        d.rectangle((468, 280, 484, 300), fill=(40, 28, 30))
        d.line((476, 300, 504, G), fill=(160, 120, 90), width=3)   # ramp
        for hx in (448, 510):                                     # hens
            d.ellipse((hx, G - 10, hx + 10, G - 2), fill=(240, 232, 220))
            d.rectangle((hx + 8, G - 13, hx + 10, G - 10), fill=(220, 60, 50))
    return img


def fence(fresh: bool):
    img = blank()
    d = ImageDraw.Draw(img)
    rng = random.Random(31)
    runs = [(306, 420), (504, 516), (900, 960)]
    post = (176, 128, 84) if fresh else (110, 86, 70)
    rail = (150, 104, 66) if fresh else (96, 76, 62)
    for xa, xb in runs:
        for x in range(xa, xb + 1, 16):
            lean = 0 if fresh else rng.choice((-2, -1, 0, 1, 2))
            d.polygon([(x, G), (x + 3, G), (x + 3 + lean, 290), (x + lean, 290)], fill=post)
            d.line((x + 3, G, x + 3 + lean, 290), fill=RIM if fresh else (150, 110, 90))
        for ry in (298, 308):
            if fresh:
                d.line((xa, ry, xb + 3, ry), fill=rail, width=3)
            else:
                x = xa
                while x < xb:
                    seg = rng.randint(6, 18)
                    if rng.random() < 0.7:
                        d.line((x, ry + rng.randint(-1, 2), x + seg, ry + rng.randint(-1, 2)), fill=rail, width=2)
                    x += seg + rng.randint(2, 10)
    return img


def ground(lush: bool):
    img = blank()
    d = ImageDraw.Draw(img)
    rng = random.Random(41)
    # Soil body with dithered layers, stones and roots.
    d.rectangle((0, G, NW, NH), fill=EARTH)
    dither_fill(img, (0, G + 18, NW, NH), EARTH, EARTH_D, 0.45)
    dither_fill(img, (0, G + 40, NW, NH), EARTH_D, (34, 24, 26), 0.5)
    for _ in range(140):
        x, y = rng.randrange(NW), rng.randint(G + 8, NH - 2)
        w = rng.randint(2, 6)
        d.rectangle((x, y, x + w, y + 1), fill=EARTH_L if rng.random() < 0.6 else (100, 86, 80))
    for _ in range(14):
        x = rng.randrange(NW)
        d.line((x, G + 4, x + rng.randint(-10, 10), G + rng.randint(14, 30)), fill=(70, 48, 40))
    # A worn path from the house to the barn door.
    for x in range(180, 740, 3):
        y = G + 4 + int(math.sin(x / 40) * 2)
        d.point((x, y), fill=(98, 76, 62))
    # Grass fringe on top of the soil.
    if lush:
        top, mid, tip = (64, 92, 58), (82, 118, 66), (118, 150, 82)
    else:
        top, mid, tip = (112, 92, 60), (130, 108, 66), (160, 132, 82)
    d.rectangle((0, G - 2, NW, G + 3), fill=top)
    for x in range(0, NW, 2):
        h = rng.randint(1, 5 if lush else 3)
        if not lush and rng.random() < 0.35:
            continue
        d.line((x, G - 1, x, G - 1 - h), fill=mid if h < 3 else tip)
    if not lush:
        for _ in range(40):                                     # dry cracks
            x = rng.randrange(NW)
            y = G + rng.randint(4, 12)
            d.line((x, y, x + rng.randint(3, 8), y + rng.choice((-1, 0, 1))), fill=(40, 28, 28))
    else:
        cols = [(232, 90, 90), (246, 236, 220), (246, 206, 96), (190, 130, 210)]
        for _ in range(90):                                     # flowers
            x = rng.randrange(NW)
            d.point((x, G - rng.randint(2, 5)), fill=rng.choice(cols))
    # Kitchen garden by the house: rows that thrive or wither.
    for i, x in enumerate(range(336, 416, 10)):
        if lush:
            d.ellipse((x, G - 8, x + 7, G - 1), fill=(78, 126, 64))
            d.point((x + 3, G - 9), fill=(232, 110, 70) if i % 2 else (246, 206, 96))
        else:
            d.line((x + 3, G - 1, x + 2, G - 7), fill=(120, 98, 66))
            d.line((x + 2, G - 7, x + 5, G - 9), fill=(120, 98, 66))
    d.rectangle((332, G - 1, 418, G + 1), fill=(70, 50, 42))
    return img


def build_main():
    img = blank()
    d = ImageDraw.Draw(img)
    farmhouse(d)
    silo(d)
    oak(d, img)
    return img


def build_props():
    img = blank()
    d = ImageDraw.Draw(img)
    # Mailbox by the lane.
    d.rectangle((14, 292, 16, G), fill=(70, 50, 46))
    d.rounded_rectangle((6, 284, 24, 294), radius=4, fill=(64, 72, 84))
    d.rectangle((22, 276, 23, 286), fill=(150, 44, 46))
    d.rectangle((23, 276, 28, 280), fill=(200, 60, 56))
    # Tire swing on the oak.
    d.line((72, 186, 72, 290), fill=(40, 30, 30))
    d.ellipse((63, 286, 81, 304), fill=(28, 26, 30))
    d.ellipse((68, 291, 76, 299), fill=(0, 0, 0, 0))
    # Hand pump and trough by the garden.
    d.rectangle((318, 290, 322, G), fill=(70, 70, 80))
    d.line((322, 292, 330, 286), fill=(70, 70, 80), width=2)
    d.rectangle((300, 310, 330, G), fill=(84, 60, 50))
    d.rectangle((302, 310, 328, 313), fill=(110, 140, 160))
    # Wheelbarrow of pumpkins.
    d.polygon([(508, 306), (530, 306), (527, 314), (511, 314)], fill=(150, 44, 46))
    for i in range(3):
        d.ellipse((510 + i * 6, 300, 517 + i * 6, 307), fill=(230, 130, 60))
    d.ellipse((524, 312, 532, G), fill=(30, 26, 30))
    # Hay bales and barrels by the barn.
    for hx, hy in ((560, 306), (574, 306), (566, 294)):
        d.rectangle((hx, hy, hx + 14, hy + 13), fill=(196, 160, 86))
        d.line((hx, hy + 5, hx + 14, hy + 5), fill=(160, 126, 66))
    for bx in (900, 912):
        d.rounded_rectangle((bx, 300, bx + 10, G), radius=2, fill=(110, 72, 52))
        d.line((bx, 306, bx + 10, 306), fill=(60, 56, 60))
        d.line((bx, 314, bx + 10, 314), fill=(60, 56, 60))
    d.rectangle((926, 304, 942, G), fill=(120, 96, 70))
    d.line((926, 304, 942, G), fill=(90, 70, 52))
    # Lantern post by the barn door (its glow is drawn in GML).
    d.rectangle((680, 280, 682, G), fill=(40, 32, 34))
    d.rectangle((680, 280, 688, 281), fill=(40, 32, 34))
    d.rectangle((685, 282, 690, 290), fill=WIN)
    return img


def build_front():
    img = blank()
    d = ImageDraw.Draw(img)
    rng = random.Random(55)
    for i in range(26):
        x = rng.randrange(NW)
        base = NH - rng.randint(0, 14)
        for _ in range(rng.randint(4, 8)):
            bx = x + rng.randint(-6, 6)
            h = rng.randint(8, 22)
            col = rng.choice([(34, 40, 34), (42, 50, 40), (28, 32, 30)])
            d.line((bx, base, bx + rng.randint(-4, 4), base - h), fill=col, width=2)
    for lx, ly in ((10, 372), (36, 380), (920, 376)):            # big dark leaves
        d.ellipse((lx - 12, ly - 6, lx + 12, ly + 6), fill=(30, 34, 30))
    return img


# =====================================================================
def to_world(im):
    return scale(im, 2)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", type=Path)
    a = ap.parse_args()

    random.seed(1)
    sky = build_sky()
    far = build_far()
    mid = build_mid()
    main_l = build_main()
    grounds = [ground(False), ground(True)]
    fences = [fence(False), fence(True)]
    coops = [coop(False), coop(True)]
    barns = [barn(False), barn(True)]
    props = build_props()
    front = build_front()

    gm.sprite("sFarmSky", [to_world(sky)], 0, 0, fps=0, replace=True)
    gm.sprite("sFarmFar", [to_world(far)], 0, 0, fps=0, replace=True)
    gm.sprite("sFarmMid", [to_world(mid)], 0, 0, fps=0, replace=True)
    gm.sprite("sFarmMain", [to_world(main_l)], 0, 0, fps=0, replace=True)
    gm.sprite("sFarmGroundV", [to_world(i) for i in grounds], 0, 0, fps=0, replace=True)
    gm.sprite("sFarmFenceV", [to_world(i) for i in fences], 0, 0, fps=0, replace=True)
    gm.sprite("sFarmCoopV", [to_world(i) for i in coops], 0, 0, fps=0, replace=True)
    gm.sprite("sFarmBarnV", [to_world(i) for i in barns], 0, 0, fps=0, replace=True)
    gm.sprite("sFarmProps", [to_world(props)], 0, 0, fps=0, replace=True)
    gm.sprite("sFarmFront", [to_world(front)], 0, 0, fps=0, replace=True)

    if a.preview:
        a.preview.mkdir(parents=True, exist_ok=True)
        for state, k in (("poor", 0), ("rich", 1)):
            for camx in (0, 554):
                frame = Image.new("RGBA", (SW, NH), INK + (255,))
                frame.alpha_composite(sky)
                for layer, f in ((far, 0.15), (mid, 0.45)):
                    frame.alpha_composite(layer, (-round(camx / 2 * f), 0))
                for layer in (main_l, grounds[k], fences[k], coops[k], barns[k], props, front):
                    frame.alpha_composite(layer, (-round(camx / 2), 0))
                to_world(frame).save(a.preview / f"farm_{state}_{camx}.png")


if __name__ == "__main__":
    main()
