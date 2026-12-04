"""
gm_resources.py - create GameMaker resources (scripts, objects, sprites,
sounds) on disk and register them in the .yyp, using the same JSON layout
the GameMaker 2026 IDE writes.

Used by the other tools in this folder. It never deletes or rewrites an
existing resource: creating a resource that already exists is an error
unless `replace=True` is passed for sprites (which only swaps the frames).

Requires: Python 3.10+, Pillow (for sprites).
"""

from __future__ import annotations

import json
import os
import re
import shutil
import uuid
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
YYP = ROOT / "Goat Robs a Bank.yyp"
PROJECT_NAME = "Goat Robs a Bank"
PARENT = {"name": PROJECT_NAME, "path": f"{PROJECT_NAME}.yyp"}


# ---------------------------------------------------------------- helpers
def _write(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)


def _dump(obj) -> str:
    return json.dumps(obj, indent=2, ensure_ascii=False) + "\n"


def register(kind: str, name: str) -> None:
    """Adds `{"id":{"name":..,"path":..}}` to the .yyp resource list."""
    path = f"{kind}/{name}/{name}.yy"
    text = YYP.read_text(encoding="utf-8")
    if f'"path":"{path}"' in text:
        return
    line = f'    {{"id":{{"name":"{name}","path":"{path}",}},}},\n'
    start = text.index('"resources":[') + len('"resources":[\n')
    end = text.index("  ],", start)
    lines = text[start:end].splitlines(keepends=True)
    lines.append(line)

    def key(l: str) -> str:
        m = re.search(r'"path":"([^"]+)"', l)
        return (m.group(1) if m else l).lower()

    lines.sort(key=key)
    text = text[:start] + "".join(lines) + text[end:]
    _write(YYP, text)


# ---------------------------------------------------------------- scripts
def script(name: str, code: str) -> None:
    d = ROOT / "scripts" / name
    if d.exists():
        raise FileExistsError(d)
    _write(d / f"{name}.gml", code)
    _write(d / f"{name}.yy", _dump({
        "$GMScript": "v1",
        "%Name": name,
        "isCompatibility": False,
        "isDnD": False,
        "name": name,
        "parent": PARENT,
        "resourceType": "GMScript",
        "resourceVersion": "2.0",
    }))
    register("scripts", name)


# ---------------------------------------------------------------- objects
# (eventType, eventNum) -> file name
EVENT_FILES = {
    (0, 0): "Create_0", (1, 0): "Destroy_0", (3, 0): "Step_0", (3, 1): "Step_1",
    (3, 2): "Step_2", (8, 0): "Draw_0", (8, 64): "Draw_64", (12, 0): "CleanUp_0",
    (7, 4): "Other_4", (7, 5): "Other_5",
}


def obj(name: str, events: dict, *, persistent=False, visible=True, sprite=None,
        mask=None, parent=None) -> None:
    d = ROOT / "objects" / name
    if d.exists():
        raise FileExistsError(d)
    ev_list = []
    for (etype, enum), code in events.items():
        _write(d / f"{EVENT_FILES[(etype, enum)]}.gml", code)
        ev_list.append({
            "$GMEvent": "v1", "%Name": "", "collisionObjectId": None,
            "eventNum": enum, "eventType": etype, "isDnD": False, "name": "",
            "resourceType": "GMEvent", "resourceVersion": "2.0",
        })

    def ref(kind, n):
        return None if n is None else {"name": n, "path": f"{kind}/{n}/{n}.yy"}

    _write(d / f"{name}.yy", _dump({
        "$GMObject": "",
        "%Name": name,
        "eventList": ev_list,
        "managed": True,
        "name": name,
        "overriddenProperties": [],
        "parent": PARENT,
        "parentObjectId": ref("objects", parent),
        "persistent": persistent,
        "physicsAngularDamping": 0.1,
        "physicsDensity": 0.5,
        "physicsFriction": 0.2,
        "physicsGroup": 1,
        "physicsKinematic": False,
        "physicsLinearDamping": 0.1,
        "physicsObject": False,
        "physicsRestitution": 0.1,
        "physicsSensor": False,
        "physicsShape": 1,
        "physicsShapePoints": [],
        "physicsStartAwake": True,
        "properties": [],
        "resourceType": "GMObject",
        "resourceVersion": "2.0",
        "solid": False,
        "spriteId": ref("sprites", sprite),
        "spriteMaskId": ref("sprites", mask),
        "visible": visible,
    }))
    register("objects", name)


# ---------------------------------------------------------------- sprites
def sprite(name: str, frames, xorigin: int, yorigin: int, *, fps: float = 15.0,
           replace: bool = False) -> None:
    """`frames` is a list of PIL RGBA images, all the same size."""
    d = ROOT / "sprites" / name
    if d.exists():
        if not replace:
            raise FileExistsError(d)
        shutil.rmtree(d)
    w, h = frames[0].size
    layer_id = str(uuid.uuid4())
    frame_ids = [str(uuid.uuid4()) for _ in frames]

    # bounding box over all frames (alpha > 0)
    l, t, r, b = w, h, -1, -1
    for im in frames:
        bb = im.getchannel("A").getbbox()
        if bb:
            l, t = min(l, bb[0]), min(t, bb[1])
            r, b = max(r, bb[2] - 1), max(b, bb[3] - 1)
    if r < 0:
        l, t, r, b = 0, 0, w - 1, h - 1

    for fid, im in zip(frame_ids, frames):
        d.mkdir(parents=True, exist_ok=True)
        im.save(d / f"{fid}.png")
        (d / "layers" / fid).mkdir(parents=True, exist_ok=True)
        im.save(d / "layers" / fid / f"{layer_id}.png")

    keyframes = []
    for i, fid in enumerate(frame_ids):
        keyframes.append({
            "$Keyframe<SpriteFrameKeyframe>": "",
            "Channels": {"0": {
                "$SpriteFrameKeyframe": "",
                "Id": {"name": fid, "path": f"sprites/{name}/{name}.yy"},
                "resourceType": "SpriteFrameKeyframe",
                "resourceVersion": "2.0",
            }},
            "Disabled": False,
            "id": str(uuid.uuid4()),
            "IsCreationKey": False,
            "Key": float(i),
            "Length": 1.0,
            "resourceType": "Keyframe<SpriteFrameKeyframe>",
            "resourceVersion": "2.0",
            "Stretch": False,
        })

    data = {
        "$GMSprite": "v2",
        "%Name": name,
        "bboxMode": 0,
        "bbox_bottom": b,
        "bbox_left": l,
        "bbox_right": r,
        "bbox_top": t,
        "collisionKind": 1,
        "collisionTolerance": 0,
        "DynamicTexturePage": False,
        "edgeFiltering": False,
        "For3D": False,
        "frames": [{
            "$GMSpriteFrame": "v1", "%Name": fid, "name": fid,
            "resourceType": "GMSpriteFrame", "resourceVersion": "2.0",
        } for fid in frame_ids],
        "gridX": 0,
        "gridY": 0,
        "height": h,
        "HTile": False,
        "layers": [{
            "$GMImageLayer": "", "%Name": layer_id, "blendMode": 0,
            "displayName": "default", "isLocked": False, "name": layer_id,
            "opacity": 100.0, "resourceType": "GMImageLayer",
            "resourceVersion": "2.0", "visible": True,
        }],
        "name": name,
        "nineSlice": None,
        "origin": 9,
        "parent": PARENT,
        "preMultiplyAlpha": False,
        "resourceType": "GMSprite",
        "resourceVersion": "2.0",
        "sequence": {
            "$GMSequence": "v1",
            "%Name": name,
            "autoRecord": True,
            "backdropHeight": 768,
            "backdropImageOpacity": 0.5,
            "backdropImagePath": "",
            "backdropWidth": 1366,
            "backdropXOffset": 0.0,
            "backdropYOffset": 0.0,
            "events": {
                "$KeyframeStore<MessageEventKeyframe>": "", "Keyframes": [],
                "resourceType": "KeyframeStore<MessageEventKeyframe>",
                "resourceVersion": "2.0",
            },
            "eventStubScript": None,
            "eventToFunction": {},
            "length": float(len(frames)),
            "lockOrigin": False,
            "moments": {
                "$KeyframeStore<MomentsEventKeyframe>": "", "Keyframes": [],
                "resourceType": "KeyframeStore<MomentsEventKeyframe>",
                "resourceVersion": "2.0",
            },
            "name": name,
            "playback": 1,
            "playbackSpeed": float(fps),
            "playbackSpeedType": 0,
            "resourceType": "GMSequence",
            "resourceVersion": "2.0",
            "showBackdrop": True,
            "showBackdropImage": False,
            "timeUnits": 1,
            "tracks": [{
                "$GMSpriteFramesTrack": "",
                "builtinName": 0,
                "events": [],
                "inheritsTrackColour": True,
                "interpolation": 1,
                "isCreationTrack": False,
                "keyframes": {
                    "$KeyframeStore<SpriteFrameKeyframe>": "",
                    "Keyframes": keyframes,
                    "resourceType": "KeyframeStore<SpriteFrameKeyframe>",
                    "resourceVersion": "2.0",
                },
                "modifiers": [],
                "name": "frames",
                "resourceType": "GMSpriteFramesTrack",
                "resourceVersion": "2.0",
                "spriteId": None,
                "trackColour": 0,
                "tracks": [],
                "traits": 0,
            }],
            "visibleRange": None,
            "volume": 1.0,
            "xorigin": xorigin,
            "yorigin": yorigin,
        },
        "swatchColours": None,
        "swfPrecision": 0.5,
        "textureGroupId": {"name": "Default", "path": "texturegroups/Default"},
        "type": 0,
        "VTile": False,
        "width": w,
    }
    _write(d / f"{name}.yy", _dump(data))
    register("sprites", name)


# ---------------------------------------------------------------- sounds
def sound(name: str, src: str | os.PathLike, *, duration: float, streamed: bool = False,
          stereo: bool = False, volume: float = 1.0) -> None:
    """Copies an .ogg or .wav into sounds/<name>/ and writes the resource."""
    d = ROOT / "sounds" / name
    if d.exists():
        raise FileExistsError(d)
    src = Path(src)
    ext = src.suffix.lower()
    d.mkdir(parents=True)
    shutil.copyfile(src, d / f"{name}{ext}")
    # compression: 0 uncompressed, 1 compressed, 2 uncompress on load, 3 streamed
    compression = 3 if streamed else (1 if ext == ".ogg" else 0)
    data = {
        "$GMSound": "v2",
        "%Name": name,
        "audioGroupId": {"name": "audiogroup_default", "path": "audiogroups/audiogroup_default"},
        "bitDepth": 1,
        "channelFormat": 1 if stereo else 0,
        "compression": compression,
        "compressionQuality": 4,
        "conversionMode": 0,
        "duration": round(duration, 3),
        "exportDir": "",
        "name": name,
        "parent": PARENT,
        "preload": False,
        "resourceType": "GMSound",
        "resourceVersion": "2.0",
        "sampleRate": 44100,
        "soundFile": f"{name}{ext}",
        "volume": volume,
    }
    _write(d / f"{name}.yy", _dump(data))
    register("sounds", name)


# ---------------------------------------------------------------- reading
def load_yy(path: str | os.PathLike) -> dict:
    """Reads a .yy file (GameMaker JSON allows trailing commas)."""
    text = Path(path).read_text(encoding="utf-8")
    text = re.sub(r",(\s*[}\]])", r"\1", text)
    return json.loads(text)


def sprite_frames(name: str):
    """Returns the frames of an existing sprite as PIL RGBA images."""
    from PIL import Image
    data = load_yy(ROOT / "sprites" / name / f"{name}.yy")
    return [Image.open(ROOT / "sprites" / name / f"{f['name']}.png").convert("RGBA")
            for f in data["frames"]]
