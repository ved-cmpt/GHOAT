"""
build_bear_npc.py - the in-world Mr. Bearington sprite (sBearNPC).

A standing, front-facing pixel-art bear in his crown, red robe and fur
collar, matching his dialogue portrait (tools/build_portraits.py). It is
drawn at 64 x 84 and saved at 2x with nearest-neighbour scaling, so it
stays crisp in the world. Origin: bottom centre.

    python tools/build_bear_npc.py [--preview FILE]
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gm_resources as gm  # noqa: E402

W, H = 64, 84
SCALE = 2
INK = (20, 18, 24)

FUR = (124, 82, 60)
FUR_D = (96, 62, 46)
FUR_L = (150, 104, 76)
MUZZLE = (190, 150, 110)
ROBE = (122, 32, 44)
ROBE_D = (92, 22, 34)
COLLAR = (236, 230, 214)
GOLD = (226, 176, 60)
GOLD_D = (196, 146, 44)
TIE = (200, 40, 40)
SHIRT = (214, 206, 190)
TROUSERS = (44, 40, 52)


def outline(im, col=INK):
    w, h = im.size
    src = im.copy().load()
    out = im.load()
    for y in range(h):
        for x in range(w):
            if src[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0:
                        out[x, y] = col + (255,)
                        break
    return im


def bear_standing():
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    cx = W // 2

    # Legs and feet.
    d.rectangle((cx - 12, 70, cx - 4, 79), fill=TROUSERS)
    d.rectangle((cx + 4, 70, cx + 12, 79), fill=TROUSERS)
    d.ellipse((cx - 15, 76, cx - 2, 82), fill=FUR_D)
    d.ellipse((cx + 2, 76, cx + 15, 82), fill=FUR_D)

    # Robe: flares out towards the hem, open at the front over the shirt.
    d.polygon([(cx - 15, 34), (cx + 15, 34), (cx + 21, 72), (cx - 21, 72)], fill=ROBE)
    d.polygon([(cx - 21, 72), (cx - 15, 34), (cx - 12, 34), (cx - 16, 72)], fill=ROBE_D)
    d.polygon([(cx - 5, 36), (cx + 5, 36), (cx + 4, 70), (cx - 4, 70)], fill=SHIRT)
    d.polygon([(cx - 2, 38), (cx + 2, 38), (cx + 3, 54), (cx, 57), (cx - 3, 54)], fill=TIE)
    d.rectangle((cx - 21, 69, cx + 21, 72), fill=COLLAR)          # ermine hem
    for x in range(cx - 18, cx + 19, 6):
        d.point((x, 70), fill=INK)

    # Arms with paws, hanging at the sides.
    d.rounded_rectangle((cx - 24, 38, cx - 15, 62), radius=4, fill=ROBE)
    d.rounded_rectangle((cx + 15, 38, cx + 24, 62), radius=4, fill=ROBE)
    d.ellipse((cx - 25, 58, cx - 15, 67), fill=FUR)
    d.ellipse((cx + 15, 58, cx + 25, 67), fill=FUR)

    # Fur collar.
    d.ellipse((cx - 19, 29, cx + 19, 41), fill=COLLAR)
    for x in range(cx - 14, cx + 15, 5):
        d.point((x, 35), fill=INK)

    # Head: ears, face, muzzle, nose, eyes and brows.
    for sx in (-1, 1):
        ex = cx + sx * 12
        d.ellipse((ex - 5, 6, ex + 5, 16), fill=FUR)
        d.ellipse((ex - 2, 9, ex + 2, 13), fill=FUR_D)
    d.ellipse((cx - 15, 8, cx + 15, 36), fill=FUR_D)
    d.ellipse((cx - 13, 8, cx + 15, 35), fill=FUR)
    d.arc((cx - 13, 8, cx + 15, 35), 290, 350, fill=FUR_L)
    d.ellipse((cx - 7, 23, cx + 7, 34), fill=MUZZLE)
    d.ellipse((cx - 3, 23, cx + 3, 27), fill=(36, 26, 26))
    d.line((cx, 27, cx, 30), fill=(36, 26, 26))
    d.line((cx - 3, 31, cx + 3, 31), fill=(36, 26, 26))
    for sx in (-1, 1):
        ex = cx + sx * 6
        d.rectangle((ex - 1, 18, ex, 20), fill=INK)
        d.point((ex, 18), fill=(240, 234, 222))
        d.line((ex - 3 * sx, 15, ex + 2 * sx, 16), fill=(60, 40, 30))   # stern brows

    # Crown.
    d.polygon([(cx - 9, 10), (cx - 8, 2), (cx - 4, 6), (cx, 0), (cx + 4, 6), (cx + 8, 2), (cx + 9, 10)],
              fill=GOLD)
    d.rectangle((cx - 9, 8, cx + 9, 11), fill=GOLD_D)
    d.point((cx, 4), fill=TIE)

    return outline(im)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", type=Path)
    a = ap.parse_args()
    frame = bear_standing().resize((W * SCALE, H * SCALE), Image.NEAREST)
    gm.sprite("sBearNPC", [frame], W * SCALE // 2, H * SCALE, fps=0, replace=True)
    if a.preview:
        bg = Image.new("RGBA", (W * SCALE * 3, H * SCALE * 3), (31, 27, 36, 255))
        bg.alpha_composite(frame.resize((W * SCALE * 3, H * SCALE * 3), Image.NEAREST))
        bg.save(a.preview)


if __name__ == "__main__":
    main()
