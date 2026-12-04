"""
build_scene_assets.py - generates the barn's props and foreground (Stage 5)
and registers them with GameMaker (via gm_resources.py). The farm functions
below are kept for reference; the polish pass replaced the farm with
tools/build_farm_assets.py, which now owns sFarmProps and sFarmFront.

  sFarmProps   props drawn behind the goat on the farm (mailbox, tire
               swing, laundry line, wheelbarrow, lantern post, barrels,
               flowers, path stones)
  sFarmFront   foreground tufts in front of the goat
  sBarnProps   colour and clutter for the barn (stocked shelves, tool wall,
               rug, lanterns, pinned map strings, cat on the loft)
  sBarnFront   foreground beam and hay silhouettes for depth

The art is drawn in the flat, softly shaded style of the existing farm and
barn backgrounds (sFarmBG, sBarnBG), which are left untouched: the sky,
clouds, ground, fence and greenery stay exactly as they were.

    python tools/build_scene_assets.py [--preview DIR]

Requires Pillow.
"""

from __future__ import annotations

import argparse
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gm_resources as gm  # noqa: E402

FW, FH = 1920, 768   # farm room
BW, BH = 1366, 768   # barn room
GROUND = 648         # where things stand on the farm and in the barn

# Shared colours, picked to sit with the existing backgrounds.
WOOD_D = (92, 58, 38)
WOOD = (128, 84, 52)
WOOD_L = (160, 110, 70)
IRON = (62, 60, 66)
IRON_L = (98, 96, 104)
RED = (176, 52, 48)
RED_D = (126, 36, 36)
CREAM = (236, 226, 204)
SHADOW = (0, 0, 0, 60)


def shadow(d, x1, x2, y, h=4):
    d.ellipse((x1, y - h, x2, y + h), fill=SHADOW)


# =====================================================================
#  Farm
# =====================================================================
def mailbox(d, x):
    shadow(d, x - 14, x + 18, GROUND)
    d.rectangle((x, 598, x + 5, GROUND), fill=WOOD_D)
    d.rounded_rectangle((x - 16, 580, x + 20, 600), radius=8, fill=(70, 96, 120))
    d.rectangle((x - 16, 590, x + 20, 600), fill=(60, 84, 106))
    d.rectangle((x + 20, 584, x + 22, 598), fill=(40, 52, 64))
    d.rectangle((x + 14, 568, x + 16, 584), fill=RED_D)      # flag up: a letter
    d.rectangle((x + 16, 568, x + 26, 575), fill=RED)
    d.text((x - 12, 586), "GOAT", fill=CREAM)


def tire_swing(d, x, top, bottom):
    d.line((x, top, x, bottom - 22), fill=(84, 64, 44), width=2)
    d.ellipse((x - 18, bottom - 30, x + 18, bottom + 6), fill=(34, 32, 36))
    d.ellipse((x - 9, bottom - 21, x + 9, bottom - 3), fill=(0, 0, 0, 0))
    d.arc((x - 18, bottom - 30, x + 18, bottom + 6), 200, 300, fill=(70, 68, 74), width=2)


def laundry(d, x1, y1, x2, y2):
    d.line((x1, y1, x2, y2), fill=(230, 226, 214), width=1)
    items = [(0.18, (236, 232, 220), "shirt"), (0.42, (196, 54, 50), "bandana"),
             (0.62, (120, 150, 190), "sock"), (0.80, (226, 200, 120), "towel")]
    for t, col, kind in items:
        cx = int(x1 + (x2 - x1) * t)
        cy = int(y1 + (y2 - y1) * t) + 2
        if kind == "shirt":
            d.polygon([(cx - 14, cy), (cx + 14, cy), (cx + 18, cy + 8), (cx + 11, cy + 10),
                       (cx + 11, cy + 30), (cx - 11, cy + 30), (cx - 11, cy + 10), (cx - 18, cy + 8)], fill=col)
            d.line((cx - 11, cy + 24, cx + 11, cy + 24), fill=(214, 208, 196))
        elif kind == "bandana":
            d.polygon([(cx - 12, cy), (cx + 12, cy), (cx, cy + 20)], fill=col)
            for px in range(cx - 8, cx + 9, 6):
                d.point((px, cy + 4), fill=CREAM)
        elif kind == "sock":
            d.rectangle((cx - 4, cy, cx + 4, cy + 18), fill=col)
            d.rectangle((cx - 4, cy + 14, cx + 10, cy + 20), fill=col)
            d.rectangle((cx - 4, cy, cx + 4, cy + 3), fill=CREAM)
        else:
            d.rectangle((cx - 12, cy, cx + 12, cy + 22), fill=col)
            d.line((cx - 12, cy + 18, cx + 12, cy + 18), fill=(196, 170, 100))
        d.rectangle((cx - 2, cy - 2, cx + 1, cy + 2), fill=(170, 140, 100))   # pegs


def wheelbarrow(d, x):
    shadow(d, x - 6, x + 60, GROUND)
    d.polygon([(x, 610), (x + 50, 610), (x + 44, 630), (x + 8, 630)], fill=RED)
    d.polygon([(x, 610), (x + 50, 610), (x + 48, 614), (x + 2, 614)], fill=(206, 76, 66))
    for i, c in enumerate(((236, 140, 50), (220, 120, 40), (240, 160, 70))):   # pumpkins
        d.ellipse((x + 6 + i * 13, 598, x + 22 + i * 13, 612), fill=c)
        d.line((x + 14 + i * 13, 596, x + 14 + i * 13, 600), fill=(80, 110, 50), width=2)
    d.ellipse((x + 36, 628, x + 52, GROUND), fill=(44, 40, 44))
    d.ellipse((x + 41, 633, x + 47, 641), fill=IRON_L)
    d.line((x + 2, 626, x - 14, 640), fill=WOOD_D, width=3)
    d.line((x + 8, 630, x + 10, GROUND - 2), fill=WOOD_D, width=3)


def lantern_post(d, x):
    shadow(d, x - 10, x + 14, GROUND)
    d.rectangle((x, 560, x + 5, GROUND), fill=(46, 40, 40))
    d.rectangle((x, 560, x + 18, 564), fill=(46, 40, 40))
    d.line((x + 15, 564, x + 15, 570), fill=(46, 40, 40))
    d.rectangle((x + 9, 570, x + 21, 586), fill=(36, 32, 34))
    d.rectangle((x + 11, 572, x + 19, 584), fill=(255, 214, 140))


def barrel(d, x, y_bottom, w=30, h=40, col=WOOD):
    d.rounded_rectangle((x, y_bottom - h, x + w, y_bottom), radius=6, fill=col)
    for yy in (y_bottom - h + 6, y_bottom - 8):
        d.rectangle((x, yy, x + w, yy + 3), fill=IRON)
    d.line((x + w // 3, y_bottom - h + 2, x + w // 3, y_bottom - 2), fill=WOOD_D)


def crate(d, x, y_bottom, s=34, col=(150, 112, 70)):
    d.rectangle((x, y_bottom - s, x + s, y_bottom), fill=col)
    dark = tuple(max(0, c - 34) for c in col)
    d.rectangle((x, y_bottom - s, x + s, y_bottom - s + 3), fill=dark)
    d.rectangle((x, y_bottom - 3, x + s, y_bottom), fill=dark)
    d.line((x + 3, y_bottom - 4, x + s - 3, y_bottom - s + 4), fill=dark, width=3)


def flowers(d, rng, x1, x2, y):
    cols = [(232, 80, 80), (250, 240, 230), (250, 210, 90), (180, 120, 210), (240, 150, 190)]
    x = x1
    while x < x2:
        n = rng.randint(2, 4)
        for _ in range(n):
            fx = x + rng.randint(-8, 8)
            fy = y - rng.randint(2, 12)
            d.line((fx, fy, fx, y), fill=(70, 120, 60))
            c = rng.choice(cols)
            d.rectangle((fx - 1, fy - 1, fx + 1, fy + 1), fill=c)
        x += rng.randint(60, 120)


def path_stones(d, rng, x1, x2):
    x = x1
    while x < x2:
        w = rng.randint(16, 26)
        y = GROUND + rng.randint(10, 26)
        d.ellipse((x, y, x + w, y + 6), fill=(120, 104, 90))
        d.ellipse((x + 2, y, x + w - 2, y + 3), fill=(146, 130, 116))
        x += w + rng.randint(14, 30)


def build_farm():
    rng = random.Random(11)
    img = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    laundry(d, 232, 528, 404, 556)
    d.rectangle((402, 548, 406, GROUND), fill=WOOD_D)          # laundry pole
    tire_swing(d, 118, 478, 574)
    mailbox(d, 52)
    wheelbarrow(d, 446)
    flowers(d, rng, 10, 1000, GROUND - 2)
    flowers(d, rng, 1850, 1915, GROUND - 2)

    # Barn side: lantern by the door, barrels and crates against the wall.
    lantern_post(d, 1338)
    barrel(d, 1112, GROUND)
    barrel(d, 1146, GROUND, col=(140, 92, 56))
    crate(d, 1180, GROUND)
    crate(d, 1186, GROUND - 34, s=26, col=(120, 140, 92))
    crate(d, 1580, GROUND, col=(160, 120, 74))
    barrel(d, 1620, GROUND, col=(120, 80, 50))
    d.rectangle((1660, 600, 1666, GROUND), fill=WOOD_D)        # pitchfork
    d.rectangle((1652, 594, 1674, 598), fill=IRON_L)
    for px in (1652, 1660, 1668, 1673):
        d.rectangle((px, 580, px + 1, 594), fill=IRON_L)

    path_stones(d, rng, 1240, 1560)
    # Pebbles and dry tufts along the ground line.
    for _ in range(70):
        px = rng.randrange(0, FW)
        py = GROUND + rng.randint(4, 40)
        d.rectangle((px, py, px + rng.randint(1, 3), py + 1), fill=(88, 64, 44))
    gm.sprite("sFarmProps", [img], 0, 0, fps=0, replace=True)

    front = Image.new("RGBA", (FW, FH), (0, 0, 0, 0))
    fd = ImageDraw.Draw(front)
    for i in range(16):  # foreground tufts below the walking line
        x = 40 + i * 120 + rng.randint(-30, 30)
        base = FH - rng.randint(0, 30)
        for b in range(rng.randint(5, 9)):
            bx = x + rng.randint(-14, 14)
            h = rng.randint(14, 34)
            col = rng.choice([(52, 86, 44), (62, 100, 50), (44, 72, 38)])
            fd.line((bx, base, bx + rng.randint(-6, 6), base - h), fill=col, width=3)
    gm.sprite("sFarmFront", [front], 0, 0, fps=0, replace=True)
    return img, front


# =====================================================================
#  Barn
# =====================================================================
def jar(d, x, y_bottom, col, h=22, w=14):
    d.rectangle((x, y_bottom - h, x + w, y_bottom), fill=col)
    light = tuple(min(255, c + 50) for c in col)
    d.rectangle((x + 2, y_bottom - h + 4, x + 4, y_bottom - 4), fill=light)
    d.rectangle((x - 1, y_bottom - h - 4, x + w + 1, y_bottom - h), fill=(90, 70, 50))


def paint_can(d, x, y_bottom, col):
    d.rectangle((x, y_bottom - 18, x + 18, y_bottom), fill=(170, 170, 176))
    d.rectangle((x, y_bottom - 13, x + 18, y_bottom - 5), fill=col)
    d.rectangle((x, y_bottom - 20, x + 18, y_bottom - 18), fill=(120, 120, 126))
    d.line((x + 4, y_bottom - 21, x + 14, y_bottom - 21), fill=(60, 60, 64))


def toolbox(d, x, y_bottom):
    d.rectangle((x, y_bottom - 20, x + 46, y_bottom), fill=RED)
    d.rectangle((x, y_bottom - 20, x + 46, y_bottom - 16), fill=(206, 76, 66))
    d.rectangle((x + 16, y_bottom - 28, x + 30, y_bottom - 24), fill=IRON)
    d.rectangle((x + 16, y_bottom - 28, x + 18, y_bottom - 20), fill=IRON)
    d.rectangle((x + 28, y_bottom - 28, x + 30, y_bottom - 20), fill=IRON)
    d.rectangle((x + 20, y_bottom - 12, x + 26, y_bottom - 8), fill=(220, 200, 120))


def tarp(d, x, y_bottom, w, h, col=(72, 104, 130)):
    d.polygon([(x, y_bottom), (x + 6, y_bottom - h), (x + w - 6, y_bottom - h + 4), (x + w, y_bottom)], fill=col)
    dark = tuple(max(0, c - 26) for c in col)
    for i in range(1, 4):
        fx = x + w * i // 4
        d.line((fx, y_bottom - h + 6, fx + 4, y_bottom), fill=dark)


def hanging_lantern(d, x, y_top, length):
    d.line((x, y_top, x, y_top + length), fill=(30, 22, 18))
    y = y_top + length
    d.rectangle((x - 7, y, x + 7, y + 3), fill=(40, 30, 26))
    d.rectangle((x - 6, y + 4, x + 6, y + 18), fill=(255, 208, 130))
    d.rectangle((x - 7, y + 19, x + 7, y + 21), fill=(40, 30, 26))


def build_barn():
    rng = random.Random(5)
    img = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Stocked shelves on the right (the planks at y 492 and 562 were empty).
    shelf1, shelf2 = 492, 562
    x = 840
    cols = [(92, 150, 92), (196, 70, 60), (220, 170, 70), (110, 140, 170), (170, 110, 160)]
    while x < 1040:
        jar(d, x, shelf1, rng.choice(cols), h=rng.randint(16, 26))
        x += rng.randint(18, 26)
    paint_can(d, 1090, shelf1, (196, 64, 56))
    paint_can(d, 1112, shelf1, (90, 130, 160))
    paint_can(d, 1134, shelf1, (230, 226, 210))
    toolbox(d, 1180, shelf1)
    d.ellipse((1250, shelf1 - 22, 1290, shelf1), outline=(176, 140, 90), width=4)   # rope coil
    d.ellipse((1258, shelf1 - 16, 1282, shelf1 - 4), outline=(150, 116, 70), width=3)
    tarp(d, 840, shelf2, 110, 30)
    crate(d, 960, shelf2, s=30, col=(116, 140, 88))
    crate(d, 994, shelf2, s=24, col=(150, 112, 70))
    jar(d, 1100, shelf2, (220, 170, 70), h=20, w=18)
    d.rectangle((1140, shelf2 - 26, 1176, shelf2), fill=(60, 64, 70))              # radio
    d.rectangle((1144, shelf2 - 22, 1160, shelf2 - 6), fill=(120, 124, 130))
    d.ellipse((1162, shelf2 - 20, 1172, shelf2 - 10), fill=(36, 38, 42))
    d.line((1174, shelf2 - 26, 1186, shelf2 - 44), fill=(60, 64, 70), width=2)
    for i in range(4):                                                               # seed sacks
        sx = 1220 + i * 26
        d.rounded_rectangle((sx, shelf2 - 30, sx + 24, shelf2), radius=6, fill=(214, 196, 150))
        d.line((sx + 6, shelf2 - 22, sx + 18, shelf2 - 22), fill=(170, 60, 50))

    # Tool wall between the ladder and the workbench.
    d.rectangle((448, 396, 512, 500), fill=(110, 74, 48))
    for py in range(404, 496, 10):
        for px in range(454, 510, 10):
            d.point((px, py), fill=(80, 52, 34))
    d.rectangle((456, 410, 460, 450), fill=(180, 60, 50))        # hammer
    d.rectangle((450, 406, 466, 414), fill=IRON_L)
    d.rectangle((474, 406, 478, 446), fill=(70, 120, 70))        # saw handle
    d.polygon([(478, 410), (500, 414), (500, 440), (478, 446)], fill=(170, 170, 178))
    d.rectangle((486, 458, 506, 462), fill=IRON_L)               # wrench
    d.ellipse((502, 454, 510, 466), outline=IRON_L, width=2)
    d.rectangle((456, 466, 460, 494), fill=(220, 170, 70))       # screwdriver

    # A green potted plant and a coffee mug on the workbench.
    d.rectangle((530, 506, 546, 520), fill=(170, 84, 58))
    for dx, dy in ((-8, -10), (0, -18), (8, -12), (4, -6), (-4, -4)):
        d.ellipse((538 + dx - 6, 506 + dy - 6, 538 + dx + 6, 506 + dy + 6), fill=(80, 140, 70))
    d.rectangle((660, 508, 670, 520), fill=(230, 226, 210))
    d.arc((666, 510, 674, 518), 270, 90, fill=(230, 226, 210), width=2)

    # Red rug on the floor in front of the bench.
    d.rectangle((452, GROUND - 6, 780, GROUND + 4), fill=(150, 40, 40))
    for px in range(456, 780, 12):
        d.rectangle((px, GROUND - 4, px + 5, GROUND + 2), fill=(196, 150, 80))
    d.rectangle((452, GROUND - 6, 780, GROUND - 5), fill=(110, 30, 30))

    # Map strings and red pins on the JOBS board, and a target ring.
    pins = [(892, 300), (968, 304), (1024, 290), (904, 350), (970, 356)]
    for a, b in ((0, 1), (1, 2), (1, 4), (3, 4)):
        d.line((pins[a], pins[b]), fill=(200, 50, 50), width=1)
    for px, py in pins:
        d.rectangle((px - 2, py - 2, px + 2, py + 2), fill=(220, 50, 50))
    d.ellipse((1006, 340, 1036, 370), outline=(220, 50, 50), width=2)

    # Hanging lanterns (their glow is drawn by oSceneDecor).
    hanging_lantern(d, 260, 160, 140)
    hanging_lantern(d, 820, 60, 200)

    # A cat asleep on the hay loft.
    d.ellipse((150, 228, 186, 246), fill=(60, 56, 60))
    d.ellipse((178, 224, 194, 240), fill=(60, 56, 60))
    d.polygon([(181, 226), (184, 218), (187, 226)], fill=(60, 56, 60))
    d.polygon([(188, 226), (191, 218), (194, 226)], fill=(60, 56, 60))
    d.line((150, 240, 136, 246), fill=(60, 56, 60), width=4)

    # Stool and a crate of bottles by the Elder.
    d.rectangle((610, 612, 646, 618), fill=WOOD_L)
    d.rectangle((614, 618, 618, GROUND), fill=WOOD_D)
    d.rectangle((638, 618, 642, GROUND), fill=WOOD_D)
    crate(d, 380, GROUND, s=40, col=(116, 140, 88))
    for i, c in enumerate(((92, 150, 92), (196, 70, 60), (220, 170, 70))):
        jar(d, 384 + i * 12, GROUND - 40, c, h=14, w=8)

    gm.sprite("sBarnProps", [img], 0, 0, fps=0, replace=True)

    front = Image.new("RGBA", (BW, BH), (0, 0, 0, 0))
    fd = ImageDraw.Draw(front)
    dark = (24, 16, 14)
    fd.rectangle((1300, 0, 1340, BH), fill=dark)                  # near post, right
    fd.rectangle((1296, 120, 1344, 140), fill=dark)
    fd.rectangle((0, 0, BW, 26), fill=dark)                       # near beam, top
    for i in range(40):                                           # hay hanging off it
        hx = rng.randrange(0, BW)
        fd.line((hx, 26, hx + rng.randint(-4, 4), 26 + rng.randint(6, 22)), fill=(120, 96, 48), width=2)
    fd.polygon([(1180, BH), (1230, 712), (1290, 700), (1340, 716), (1366, 740), (1366, BH)], fill=(40, 30, 18))
    gm.sprite("sBarnFront", [front], 0, 0, fps=0, replace=True)
    return img, front


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", type=Path)
    a = ap.parse_args()
    # The farm was redesigned in the polish pass: sFarmProps and sFarmFront
    # now come from tools/build_farm_assets.py, so only the barn is built here.
    barn, barn_front = build_barn()
    if a.preview:
        a.preview.mkdir(parents=True, exist_ok=True)
        bb = gm.sprite_frames("sBarnInterior")[0].copy()
        bb.alpha_composite(barn)
        bb.alpha_composite(barn_front)
        bb.save(a.preview / "barn.png")


if __name__ == "__main__":
    main()
