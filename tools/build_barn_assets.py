"""
build_barn_assets.py - the redesigned barn interior (polish pass).

Redraws the barn in the farm's dusk palette, keeping the same layout as the
original sBarnBG so everything the owner liked lines up exactly: the
hanging lamp, the JOBS corkboard, the shelves, the workbench, the hay loft
and ladder, the door and the BARN sign. The props overlay (sBarnProps:
jars, toolbox, tool wall, rug, map pins, cat, lanterns) and the foreground
(sBarnFront) still sit on top, and oSceneDecor adds the light and dust.

To break up the "brown everywhere" look the barn now has:
  * faded oxblood wainscot below a darker board wall
  * a cool dusk sky in the window and the doorway
  * a stone threshold and darker floor planks with a straw scatter
  * warm hay and cork against cool shadows

    python tools/build_barn_assets.py [--preview DIR]
"""

from __future__ import annotations

import argparse
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gm_resources as gm  # noqa: E402
from build_ui_assets import FONT_DIR, gradient, scale  # noqa: E402
from build_farm_assets import SKY, dither_fill  # noqa: E402

W, H = 683, 384      # native; the room is 1366 x 768
FLOOR = 320          # native floor line (world 640)

WALL, WALL_SEAM, WALL_HI = (66, 44, 48), (50, 34, 40), (80, 56, 58)
PAINT, PAINT_SEAM, PAINT_CHIP = (112, 46, 46), (90, 36, 40), (128, 96, 84)
BEAM, BEAM_RIM = (42, 28, 32), (128, 86, 66)
TRUSS = (32, 22, 28)
FLOOR_A, FLOOR_B = (70, 48, 42), (58, 40, 36)
WOOD, WOOD_L = (116, 80, 58), (146, 104, 72)
HAY, HAY_D = (214, 172, 88), (176, 136, 66)
BONE = (226, 214, 190)


def dusk_view(img, box, ground_col=None):
    x1, y1, x2, y2 = box
    stops = SKY[1:]
    t0 = stops[0][0]
    stops = [((t - t0) / (1 - t0), c) for t, c in stops]   # re-span to 0..1
    gradient(img, box, stops, steps=10)
    d = ImageDraw.Draw(img)
    if ground_col:
        hy = y1 + (y2 - y1) * 2 // 3
        d.rectangle((x1, hy, x2, y2), fill=ground_col)
        d.line((x1, hy, x2, hy), fill=(160, 100, 80))


def build_base():
    rng = random.Random(8)
    img = Image.new("RGBA", (W, H), TRUSS + (255,))
    d = ImageDraw.Draw(img)

    # Upper board wall and the painted wainscot.
    for x in range(0, W, 12):
        d.rectangle((x, 80, x + 11, 230), fill=WALL)
        d.line((x, 80, x, 230), fill=WALL_SEAM)
        if rng.random() < 0.3:
            d.line((x + 4, 90 + rng.randint(0, 100), x + 4, 120 + rng.randint(0, 100)), fill=WALL_HI)
    for x in range(0, W, 10):
        d.rectangle((x, 230, x + 9, FLOOR), fill=PAINT)
        d.line((x, 230, x, FLOOR), fill=PAINT_SEAM)
    for _ in range(40):
        x, y = rng.randrange(W), rng.randint(234, FLOOR - 6)
        d.rectangle((x, y, x + rng.randint(2, 7), y + rng.randint(1, 3)), fill=PAINT_CHIP)
    d.rectangle((0, 228, W, 231), fill=(140, 96, 70))           # chair rail

    # Roof trusses and beams.
    d.rectangle((0, 0, W, 80), fill=TRUSS)
    for x in range(-40, W + 40, 170):
        d.line((x, 78, x + 85, 0), fill=(46, 32, 36), width=6)
        d.line((x + 85, 0, x + 170, 78), fill=(46, 32, 36), width=6)
    for y in (75, 150, 228):
        d.rectangle((0, y, W, y + 7), fill=BEAM)
        d.line((0, y, W, y), fill=BEAM_RIM)
    for x in (75, 250, 420, 590):
        d.rectangle((x, 0, x + 8, FLOOR), fill=BEAM)
        d.line((x, 0, x, FLOOR), fill=BEAM_RIM)

    # Doorway on the left: dusk sky over the farm, with a stone threshold.
    d.rectangle((0, 190, 62, FLOOR), fill=(30, 22, 26))
    dusk_view(img, (0, 192, 57, FLOOR), ground_col=(70, 92, 58))
    d.rectangle((57, 186, 63, FLOOR), fill=WOOD)
    d.rectangle((0, 186, 62, 191), fill=WOOD)
    d.rectangle((10, 166, 77, 186), fill=(86, 58, 44))           # BARN sign
    d.rectangle((10, 166, 77, 186), outline=(140, 96, 70))
    ft = ImageFont.truetype(str(FONT_DIR / "Kenney Mini Square.ttf"), 8)
    d.fontmode = "1"
    d.text((28, 172), "BARN", font=ft, fill=BONE)

    # Window on the right, same place as before: the dusk outside.
    d.rectangle((518, 96, 634, 196), fill=(120, 84, 64))
    dusk_view(img, (523, 101, 629, 191))
    d.ellipse((585, 150, 605, 170), fill=(250, 200, 140))
    d.rectangle((523, 168, 629, 191), fill=(92, 58, 70))
    d.line((576, 101, 576, 191), fill=(120, 84, 64), width=3)
    d.line((523, 146, 629, 146), fill=(120, 84, 64), width=3)

    # Hay loft with its ladder.
    d.rectangle((55, 143, 220, 156), fill=WOOD)
    d.line((55, 143, 220, 143), fill=WOOD_L)
    for i, x in enumerate(range(62, 214, 39)):
        d.rectangle((x, 120, x + 36, 143), fill=HAY if i % 2 == 0 else (204, 162, 80))
        for k in range(3):
            d.line((x + 2, 125 + k * 6, x + 34, 125 + k * 6), fill=HAY_D)
    for x in (193, 214):
        d.rectangle((x, 156, x + 3, FLOOR), fill=WOOD)
    for y in range(166, FLOOR, 14):
        d.rectangle((193, y, 217, y + 2), fill=WOOD_L)

    # Hanging lamp (its glow is drawn in GML).
    d.line((360, 75, 360, 105), fill=(20, 14, 16))
    d.rectangle((352, 105, 368, 108), fill=(40, 30, 28))
    d.rectangle((353, 109, 367, 125), fill=(255, 210, 140))
    d.rectangle((352, 126, 368, 129), fill=(40, 30, 28))

    # The JOBS corkboard: cork, a wooden frame, pinned notices.
    d.rectangle((432, 118, 528, 195), fill=(96, 64, 44))
    dither_fill(img, (436, 122, 524, 191), (176, 132, 84), (150, 110, 70), 0.35)
    d.text((462, 125), "JOBS", font=ft, fill=(60, 40, 30))
    for px, py, pw, ph in ((440, 145, 30, 18), (474, 148, 26, 16), (504, 142, 18, 22), (443, 170, 22, 16), (472, 172, 30, 16)):
        d.rectangle((px, py, px + pw, py + ph), fill=BONE)
        for k in range(py + 4, py + ph - 2, 4):
            d.line((px + 3, k, px + pw - 3, k), fill=(150, 130, 110))

    # Workbench with a vise and a lamp.
    d.rectangle((260, 260, 371, 270), fill=WOOD_L)
    d.rectangle((260, 270, 371, 278), fill=WOOD)
    for x in (266, 360):
        d.rectangle((x, 278, x + 6, FLOOR), fill=WOOD)
    d.rectangle((272, 296, 360, 300), fill=WOOD)
    d.rectangle((300, 250, 314, 260), fill=(96, 98, 108))
    d.rectangle((350, 240, 356, 260), fill=(214, 170, 90))

    # Shelves on the right, where the props overlay puts the jars.
    for x in (413, 529, 662):
        d.rectangle((x, 210, x + 6, FLOOR), fill=WOOD)
    for y in (210, 246, 281):
        d.rectangle((413, y, 670, y + 4), fill=WOOD_L)
        d.line((413, y + 4, 670, y + 4), fill=(80, 56, 42))

    # Barrel and floor hay.
    d.rounded_rectangle((388, 285, 410, FLOOR), radius=4, fill=(120, 80, 54))
    for y in (292, 310):
        d.rectangle((388, y, 410, y + 2), fill=(70, 66, 72))
    for x1 in (425, 540):
        d.rectangle((x1, 305, x1 + 65, FLOOR), fill=HAY)
        for k in range(3):
            d.line((x1 + 2, 308 + k * 4, x1 + 63, 308 + k * 4), fill=HAY_D)

    # Floor: darker planks, straw, a stone threshold by the door.
    for y in range(FLOOR, H, 8):
        d.rectangle((0, y, W, y + 7), fill=FLOOR_A if (y // 8) % 2 else FLOOR_B)
        d.line((0, y, W, y), fill=(44, 30, 28))
        for x in range(rng.randint(0, 60), W, rng.randint(70, 130)):
            d.line((x, y, x, y + 7), fill=(44, 30, 28))
    d.line((0, FLOOR, W, FLOOR), fill=(150, 104, 74))
    for _ in range(160):
        x, y = rng.randrange(W), rng.randint(FLOOR + 3, H - 2)
        d.line((x, y, x + rng.choice((-2, 2)), y + rng.choice((-1, 0, 1))), fill=(204, 160, 80))
    for sx in range(0, 64, 12):
        d.rectangle((sx, FLOOR + 1, sx + 10, FLOOR + 7), fill=(104, 98, 104))
        d.line((sx, FLOOR + 1, sx + 10, FLOOR + 1), fill=(136, 130, 136))
    return img


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", type=Path)
    a = ap.parse_args()
    base = build_base()
    out = scale(base, 2)
    gm.sprite("sBarnInterior", [out], 0, 0, fps=0, replace=True)
    if a.preview:
        a.preview.mkdir(parents=True, exist_ok=True)
        comp = out.copy()
        comp.alpha_composite(gm.sprite_frames("sBarnProps")[0])
        comp.alpha_composite(gm.sprite_frames("sBarnFront")[0])
        comp.save(a.preview / "barn_new.png")


if __name__ == "__main__":
    main()
