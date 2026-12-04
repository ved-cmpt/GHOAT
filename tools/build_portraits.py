"""
build_portraits.py - dialogue portraits for every speaking character.

Each portrait is a 120 x 120 pixel-art bust with six expressions, one per
frame, in this order (scrDialogue's EMO_* constants match it):

    0 neutral   1 happy   2 worried   3 angry   4 surprised   5 smug

The art is drawn at its real pixel size and shown 4x in game with texture
filtering switched off, so it stays crisp. Characters follow their in-game
sprites: the masked goat with the red bandana and saddlebag strap; Mama Goat
(her farm sprite tinted rose) with a headscarf; the Elder (blue-grey, white
beard) with spectacles; the Scout (warm tan) in his red cap; Mr. Bearington
with his crown and red robe; and a wolf guard in a navy cap.

    python tools/build_portraits.py [--preview DIR]
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gm_resources as gm  # noqa: E402

S = 120
EMOTIONS = ["neutral", "happy", "worried", "angry", "surprised", "smug"]
INK = (20, 18, 24)
WHITE = (240, 234, 222)
BLUSH = (226, 120, 130)


def shade(c, k):
    return tuple(max(0, min(255, round(v * k))) for v in c)


def outline(im, col=INK):
    src = im.copy().load()
    out = im.load()
    for y in range(S):
        for x in range(S):
            if src[x, y][3] == 0:
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = x + dx, y + dy
                    if 0 <= nx < S and 0 <= ny < S and src[nx, ny][3] > 0:
                        out[x, y] = col + (255,)
                        break
    return im


# =====================================================================
#  Faces: eyes, brows and mouths for each expression
# =====================================================================
def eye(d, cx, cy, emo, iris, side, socket=None, big=False):
    """side -1 = viewer's left eye, 1 = right eye."""
    w = 7 if big else 6
    if emo == "happy":
        d.arc((cx - w, cy - 3, cx + w, cy + 6), 200, 340, fill=INK, width=2)
        return
    if emo == "surprised":
        d.ellipse((cx - w - 1, cy - 6, cx + w + 1, cy + 6), fill=WHITE, outline=INK)
        d.rectangle((cx - 1, cy - 1, cx + 1, cy + 1), fill=INK)
        return
    d.ellipse((cx - w, cy - 4, cx + w, cy + 4), fill=WHITE, outline=INK)
    # Goat-like horizontal pupil (wolves and bears get round ones).
    if iris == "goat":
        d.rectangle((cx - 3, cy - 1, cx + 3, cy + 1), fill=INK)
    else:
        d.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=iris)
        d.rectangle((cx - 1, cy - 1, cx + 1, cy + 1), fill=INK)
    lid = socket or INK
    if emo == "smug":
        d.rectangle((cx - w, cy - 5, cx + w, cy - 1), fill=lid)
        d.line((cx - w, cy - 1, cx + w, cy - 1), fill=INK)
    if emo == "angry":
        if side < 0:
            d.polygon([(cx - w, cy - 6), (cx + w, cy - 1), (cx + w, cy - 6)], fill=lid)
        else:
            d.polygon([(cx + w, cy - 6), (cx - w, cy - 1), (cx - w, cy - 6)], fill=lid)
    if emo == "worried":
        if side < 0:
            d.polygon([(cx + w, cy - 6), (cx - w, cy - 3), (cx - w, cy - 6)], fill=lid)
        else:
            d.polygon([(cx - w, cy - 6), (cx + w, cy - 3), (cx + w, cy - 6)], fill=lid)


def brows(d, lx, rx, y, emo, col):
    if emo == "angry":
        d.line((lx - 7, y - 3, lx + 6, y + 2), fill=col, width=3)
        d.line((rx + 7, y - 3, rx - 6, y + 2), fill=col, width=3)
    elif emo == "worried":
        d.line((lx - 7, y + 1, lx + 6, y - 4), fill=col, width=3)
        d.line((rx + 7, y + 1, rx - 6, y - 4), fill=col, width=3)
    elif emo == "surprised":
        d.arc((lx - 7, y - 9, lx + 7, y + 1), 200, 340, fill=col, width=3)
        d.arc((rx - 7, y - 9, rx + 7, y + 1), 200, 340, fill=col, width=3)
    elif emo == "smug":
        d.line((lx - 7, y, lx + 6, y), fill=col, width=3)
        d.line((rx - 6, y - 4, rx + 7, y - 2), fill=col, width=3)
    elif emo == "happy":
        d.arc((lx - 7, y - 5, lx + 7, y + 3), 200, 340, fill=col, width=2)
        d.arc((rx - 7, y - 5, rx + 7, y + 3), 200, 340, fill=col, width=2)
    else:
        d.line((lx - 6, y - 1, lx + 6, y - 1), fill=col, width=3)
        d.line((rx - 6, y - 1, rx + 6, y - 1), fill=col, width=3)


def mouth(d, cx, y, emo, col=INK, inner=(120, 40, 50)):
    if emo == "happy":
        d.chord((cx - 8, y - 6, cx + 8, y + 6), 0, 180, fill=inner, outline=col)
    elif emo == "worried":
        d.line((cx - 7, y + 1, cx - 3, y - 1, cx + 3, y + 1, cx + 7, y - 1), fill=col, width=2)
    elif emo == "angry":
        d.rectangle((cx - 7, y - 2, cx + 7, y + 3), fill=WHITE, outline=col)
        d.line((cx - 7, y, cx + 7, y), fill=col)
    elif emo == "surprised":
        d.ellipse((cx - 4, y - 4, cx + 4, y + 5), fill=inner, outline=col)
    elif emo == "smug":
        d.line((cx - 7, y + 1, cx + 2, y + 1), fill=col, width=2)
        d.line((cx + 2, y + 1, cx + 8, y - 3), fill=col, width=2)
    else:
        d.line((cx - 6, y, cx + 6, y), fill=col, width=2)


# =====================================================================
#  Goats
# =====================================================================
def goat(spec, emo):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    fur, fur_d, fur_l = spec["fur"], shade(spec["fur"], 0.72), shade(spec["fur"], 1.18)
    muzzle = spec.get("muzzle", fur_l)

    # Shoulders and outfit.
    d.rounded_rectangle((18, 92, 102, 140), radius=18, fill=spec["outfit"])
    d.rounded_rectangle((18, 92, 60, 140), radius=18, fill=shade(spec["outfit"], 0.82))
    # Neck.
    d.rectangle((46, 80, 74, 100), fill=fur_d)

    # Horns behind the head.
    hc, hd = spec["horn"], shade(spec["horn"], 0.7)
    style = spec.get("horns", "back")
    if style == "curl":
        for sx in (-1, 1):
            cx = 60 + sx * 30
            d.ellipse((cx - 16, 10, cx + 16, 42), outline=hc, width=7)
            d.ellipse((cx - 8, 18, cx + 8, 34), outline=hd, width=3)
    else:
        for sx in (-1, 1):
            pts = [(60 + sx * 14, 26), (60 + sx * 22, 6), (60 + sx * 36, 2), (60 + sx * 44, 10),
                   (60 + sx * 34, 8), (60 + sx * 26, 14), (60 + sx * 22, 30)]
            d.polygon(pts, fill=hc)
            d.line(pts[1:4], fill=hd, width=2)

    # Ears.
    for sx in (-1, 1):
        ex = 60 + sx * 34
        d.ellipse((ex - 14, 38, ex + 14, 50), fill=fur_d)
        d.ellipse((ex - 9, 41, ex + 9, 47), fill=(214, 150, 150))

    # Head: cranium and a long muzzle.
    # Shadow side first, then the lit head shifted right: a soft crescent of
    # shade down the left edge instead of a blotch.
    d.ellipse((32, 16, 88, 70), fill=fur_d)
    d.polygon([(38, 54), (82, 54), (76, 92), (44, 92)], fill=fur_d)
    d.ellipse((36, 16, 88, 69), fill=fur)
    d.polygon([(42, 54), (82, 54), (76, 91), (47, 91)], fill=fur)
    d.arc((36, 16, 88, 69), 290, 350, fill=fur_l, width=2)   # rim light
    if spec.get("blaze"):
        d.polygon([(57, 22), (63, 22), (64, 80), (56, 80)], fill=spec["blaze"])
    d.ellipse((42, 78, 78, 100), fill=shade(muzzle, 0.85))
    d.ellipse((45, 78, 78, 99), fill=muzzle)
    d.ellipse((53, 82, 67, 90), fill=shade(muzzle, 0.6))   # nose pad
    d.point((56, 86), fill=INK)
    d.point((64, 86), fill=INK)

    # Mask (the player's black bandit mask).
    socket = None
    if spec.get("mask"):
        d.rounded_rectangle((30, 42, 90, 62), radius=6, fill=(26, 24, 30))
        d.line((30, 52, 22, 58), fill=(26, 24, 30), width=3)
        socket = (26, 24, 30)

    # Face.
    brow_col = spec.get("brow", shade(fur, 0.5))
    if spec.get("mask"):
        brow_col = (60, 56, 66)
    eye(d, 47, 52, emo, "goat", -1, socket or fur)
    eye(d, 73, 52, emo, "goat", 1, socket or fur)
    brows(d, 47, 73, 43, emo, brow_col)
    mouth(d, 60, 94, emo)
    if emo == "happy":
        d.rectangle((36, 62, 40, 64), fill=BLUSH)
        d.rectangle((80, 62, 84, 64), fill=BLUSH)

    # Accessories.
    acc = spec.get("acc", ())
    if "bandana" in acc:                                  # player: red neckerchief
        d.polygon([(38, 102), (82, 102), (60, 120)], fill=(196, 52, 52))
        d.line((38, 102, 82, 102), fill=(150, 36, 40), width=3)
        d.rectangle((20, 104, 30, 140), fill=(110, 74, 50))   # saddlebag strap
    if "scarf" in acc:                                    # Mama: headscarf and apron collar
        d.chord((30, 6, 90, 50), 180, 360, fill=(170, 60, 70))
        for x, y in ((42, 18), (54, 12), (66, 12), (78, 18), (48, 26), (72, 26)):
            d.point((x, y), fill=WHITE)
        d.polygon([(32, 30), (24, 40), (30, 44)], fill=(150, 50, 60))
        d.rectangle((38, 100, 82, 140), fill=(226, 214, 190))
        d.line((38, 104, 82, 104), fill=(196, 180, 156))
    if "beard" in acc:                                    # Elder: long white beard and spectacles
        d.polygon([(44, 92), (76, 92), (68, 124), (60, 132), (52, 124)], fill=(236, 238, 244))
        d.line((60, 96, 60, 126), fill=(200, 206, 220))
        for ex in (47, 73):
            d.ellipse((ex - 8, 46, ex + 8, 58), outline=(200, 170, 90), width=1)
        d.line((55, 52, 65, 52), fill=(200, 170, 90))
    if "cap" in acc:                                      # Scout: red cap with a brim
        d.chord((30, 4, 90, 46), 180, 360, fill=(200, 50, 50))
        d.rectangle((30, 24, 98, 30), fill=(150, 36, 44))
        d.rectangle((54, 10, 66, 16), fill=(236, 214, 170))
        d.line((26, 104, 82, 140), fill=(110, 74, 50), width=4)   # strap across the chest
    return outline(im)


# =====================================================================
#  Mr. Bearington and the wolf
# =====================================================================
def bear(emo):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    fur, fur_d, fur_l = (124, 82, 60), (96, 62, 46), (150, 104, 76)
    d.rounded_rectangle((10, 88, 110, 140), radius=20, fill=(122, 32, 44))       # robe
    d.ellipse((22, 84, 98, 112), fill=(236, 230, 214))                            # fur collar
    for x in range(30, 92, 9):
        d.point((x, 98), fill=(40, 36, 40))
    d.polygon([(54, 100), (66, 100), (60, 126)], fill=(200, 40, 40))              # tie
    for sx in (-1, 1):                                                            # ears
        d.ellipse((60 + sx * 30 - 12, 14, 60 + sx * 30 + 12, 38), fill=fur)
        d.ellipse((60 + sx * 30 - 6, 20, 60 + sx * 30 + 6, 32), fill=fur_d)
    d.ellipse((24, 18, 96, 92), fill=fur_d)
    d.ellipse((29, 18, 96, 91), fill=fur)
    d.arc((29, 18, 96, 91), 290, 350, fill=fur_l, width=2)
    d.ellipse((42, 60, 78, 90), fill=(190, 150, 110))                             # muzzle
    d.ellipse((52, 62, 68, 72), fill=(36, 26, 26))                                # nose
    eye(d, 46, 50, emo, (60, 40, 30), -1, fur)
    eye(d, 74, 50, emo, (60, 40, 30), 1, fur)
    brows(d, 46, 74, 41, emo, (60, 40, 30))
    mouth(d, 60, 80, emo)
    # Crown.
    d.polygon([(40, 22), (44, 6), (52, 16), (60, 2), (68, 16), (76, 6), (80, 22)], fill=(226, 176, 60))
    d.rectangle((40, 18, 80, 24), fill=(196, 146, 44))
    d.point((60, 12), fill=(200, 40, 40))
    return outline(im)


def wolf(emo):
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    fur, fur_d, fur_l = (112, 118, 132), (82, 88, 104), (150, 156, 168)
    d.rounded_rectangle((14, 90, 106, 140), radius=18, fill=(36, 48, 78))          # uniform
    d.polygon([(46, 90), (60, 110), (74, 90)], fill=(220, 222, 230))               # collar
    d.rectangle((70, 112, 80, 122), fill=(220, 180, 70))                           # badge
    for sx in (-1, 1):                                                             # pointed ears
        d.polygon([(60 + sx * 18, 30), (60 + sx * 34, 2), (60 + sx * 38, 34)], fill=fur_d)
    d.ellipse((28, 22, 92, 80), fill=fur_d)
    d.ellipse((32, 22, 92, 79), fill=fur)
    d.arc((32, 22, 92, 79), 290, 350, fill=fur_l, width=2)
    d.polygon([(42, 60), (78, 60), (70, 96), (50, 96)], fill=fur_l)               # snout
    d.ellipse((53, 88, 67, 98), fill=(30, 30, 36))                                # nose
    eye(d, 46, 52, emo, (230, 190, 70), -1, fur)
    eye(d, 74, 52, emo, (230, 190, 70), 1, fur)
    brows(d, 46, 74, 43, emo, (50, 54, 64))
    mouth(d, 60, 102, emo, inner=(150, 50, 60))
    # Police cap.
    d.chord((26, 8, 94, 50), 180, 360, fill=(34, 44, 72))
    d.rectangle((24, 26, 96, 32), fill=(20, 24, 40))
    d.rectangle((54, 14, 66, 22), fill=(220, 180, 70))
    return outline(im)


CHARACTERS = {
    "sPortGoat":  lambda e: goat({"fur": (232, 226, 210), "muzzle": (240, 234, 222), "horn": (150, 108, 70),
                                  "outfit": (92, 70, 56), "mask": True, "acc": ("bandana",)}, e),
    "sPortMama":  lambda e: goat({"fur": (150, 112, 120), "muzzle": (226, 200, 196), "horn": (130, 96, 70),
                                  "blaze": (214, 186, 184), "outfit": (126, 70, 84), "horns": "curl",
                                  "acc": ("scarf",)}, e),
    "sPortElder": lambda e: goat({"fur": (128, 134, 156), "muzzle": (200, 204, 216), "horn": (176, 150, 110),
                                  "outfit": (70, 82, 70), "horns": "curl", "brow": (230, 232, 240),
                                  "acc": ("beard",)}, e),
    "sPortScout": lambda e: goat({"fur": (176, 136, 96), "muzzle": (226, 198, 160), "horn": (110, 80, 56),
                                  "outfit": (96, 104, 70), "acc": ("cap",)}, e),
    "sPortBear":  bear,
    "sPortWolf":  wolf,
}


# =====================================================================
#  Emote bubbles (24 x 24, shown 3x above the speaker)
#  Frame order: 0 "!"  1 "?"  2 heart  3 sweat  4 anger  5 "..."
# =====================================================================
EMOTES = ["exclaim", "question", "heart", "sweat", "anger", "dots"]


def emote(kind):
    E = 24
    im = Image.new("RGBA", (E, E), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    bone, red, ember = (236, 227, 207), (200, 52, 58), (232, 168, 64)
    d.rounded_rectangle((1, 1, 22, 17), radius=4, fill=bone, outline=INK)
    d.polygon([(7, 16), (13, 16), (8, 22)], fill=bone, outline=INK)
    d.line((8, 16, 12, 16), fill=bone)
    if kind == "exclaim":
        d.rectangle((10, 4, 13, 10), fill=red)
        d.rectangle((10, 12, 13, 14), fill=red)
    elif kind == "question":
        d.line((8, 6, 10, 4, 14, 4, 15, 6, 15, 7, 12, 9, 12, 11), fill=ember, width=2)
        d.rectangle((11, 13, 13, 14), fill=ember)
    elif kind == "heart":
        d.polygon([(11, 14), (5, 8), (5, 5), (7, 3), (9, 3), (11, 5), (13, 3), (15, 3), (17, 5), (17, 8)], fill=red)
        d.point((7, 5), fill=(240, 140, 140))
    elif kind == "sweat":
        d.polygon([(12, 3), (8, 10), (9, 13), (12, 14), (15, 13), (16, 10)], fill=(150, 196, 226))
        d.point((10, 10), fill=(230, 244, 250))
    elif kind == "anger":
        for cx, cy in ((8, 6), (15, 6), (8, 12), (15, 12)):
            pass
        d.line((6, 5, 9, 8), fill=red, width=2)
        d.line((17, 5, 14, 8), fill=red, width=2)
        d.line((6, 13, 9, 10), fill=red, width=2)
        d.line((17, 13, 14, 10), fill=red, width=2)
    elif kind == "dots":
        for x in (6, 11, 16):
            d.rectangle((x, 8, x + 2, 10), fill=INK)
    return im


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--preview", type=Path)
    a = ap.parse_args()
    sheet = Image.new("RGBA", (S * 6 * 2, S * len(CHARACTERS) * 2), (31, 27, 36, 255))
    for row, (name, fn) in enumerate(CHARACTERS.items()):
        frames = [fn(e) for e in EMOTIONS]
        gm.sprite(name, frames, S // 2, S, fps=0, replace=True)   # origin: bottom centre
        for col, f in enumerate(frames):
            sheet.alpha_composite(f.resize((S * 2, S * 2), Image.NEAREST), (col * S * 2, row * S * 2))
    emotes = [emote(k) for k in EMOTES]
    gm.sprite("sEmotes", emotes, 12, 24, fps=0, replace=True)   # origin: bubble tail
    if a.preview:
        a.preview.mkdir(parents=True, exist_ok=True)
        sheet.save(a.preview / "portraits.png")
        es = Image.new("RGBA", (24 * 6 * 4, 24 * 4), (31, 27, 36, 255))
        for i, e in enumerate(emotes):
            es.alpha_composite(e.resize((96, 96), Image.NEAREST), (i * 96, 0))
        es.save(a.preview / "emotes.png")


if __name__ == "__main__":
    main()
