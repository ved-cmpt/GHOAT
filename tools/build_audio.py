"""
build_audio.py - builds every sound in the game and registers it with
GameMaker (via gm_resources.py).

Three sources:
  1. Kenney CC0 packs (kenney.nl): Interface Sounds, UI Audio, Impact
     Sounds, Digital Audio, Casino Audio. Files are copied as-is (.ogg).
  2. Juhani Junkala's "5 Action Chiptunes" (CC0, OpenGameArt): two tracks
     are converted from WAV to OGG for the heist and the escape.
  3. Synthesised here (sfxr-style oscillators + envelopes, numpy): the
     dash and horn whooshes, the alarm siren, the guard's alert sting,
     win / lose / vault jingles, and the menu and farm music loops.

    python tools/build_audio.py --kenney DIR --junkala DIR [--preview DIR]

DIR for --kenney holds the extracted packs (interface-sounds/, ...); the
packs are downloaded from their kenney.nl pages. Requires numpy and soundfile (scipy optional, for speed).
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import numpy as np
import soundfile as sf

sys.path.insert(0, str(Path(__file__).resolve().parent))
import gm_resources as gm  # noqa: E402

SR = 44100
RNG = np.random.default_rng(230)

# name -> (pack, file, volume)
KENNEY = {
    "snd_ui_move":     ("ui-audio", "rollover2.ogg", 0.6),
    "snd_ui_confirm":  ("interface-sounds", "select_002.ogg", 0.8),
    "snd_ui_back":     ("interface-sounds", "back_002.ogg", 0.8),
    "snd_ui_error":    ("interface-sounds", "error_004.ogg", 0.7),
    "snd_ui_open":     ("interface-sounds", "open_001.ogg", 0.7),
    "snd_ui_close":    ("interface-sounds", "close_001.ogg", 0.7),
    "snd_ui_blip":     ("interface-sounds", "click_002.ogg", 0.5),
    "snd_ui_tick":     ("interface-sounds", "tick_002.ogg", 0.8),
    "snd_buy":         ("casino-audio", "chips-stack-2.ogg", 0.9),
    "snd_jump":        ("digital-audio", "phaseJump1.ogg", 0.45),
    "snd_double_jump": ("digital-audio", "phaseJump3.ogg", 0.45),
    "snd_hurt":        ("impact-sounds", "impactPunch_heavy_001.ogg", 0.9),
    "snd_punch":       ("impact-sounds", "impactPunch_medium_000.ogg", 0.8),
    "snd_thud":        ("impact-sounds", "impactSoft_heavy_001.ogg", 0.8),
    "snd_land":        ("impact-sounds", "impactSoft_medium_000.ogg", 0.4),
    "snd_horn_hit":    ("impact-sounds", "impactMetal_light_002.ogg", 0.6),
    "snd_catch":       ("interface-sounds", "pluck_001.ogg", 0.5),
    "snd_wood_hit":    ("impact-sounds", "impactPlank_medium_001.ogg", 0.8),
    "snd_door_break":  ("impact-sounds", "impactWood_heavy_002.ogg", 1.0),
    "snd_glass_hit":   ("impact-sounds", "impactGlass_light_001.ogg", 0.8),
    "snd_glass_break": ("impact-sounds", "impactGlass_heavy_002.ogg", 1.0),
    "snd_cash":        ("casino-audio", "card-slide-3.ogg", 0.8),
    "snd_gold":        ("casino-audio", "chips-collide-2.ogg", 0.9),
    "snd_radio":       ("digital-audio", "twoTone1.ogg", 0.35),
    "snd_step_grass":  ("impact-sounds", "footstep_grass_000.ogg", 0.35),
    "snd_step_wood":   ("impact-sounds", "footstep_wood_001.ogg", 0.35),
    "snd_step_hard":   ("impact-sounds", "footstep_concrete_002.ogg", 0.35),
}

JUNKALA = {
    "mus_heist":  "Juhani Junkala [Retro Game Music Pack] Level 1.wav",
    "mus_escape": "Juhani Junkala [Retro Game Music Pack] Level 3.wav",
}


# =====================================================================
#  Synth building blocks
# =====================================================================
def t_axis(dur):
    return np.arange(int(dur * SR)) / SR


def osc(freq, dur, kind="square", duty=0.5):
    """freq may be a number or an array (for sweeps)."""
    t = t_axis(dur)
    f = np.broadcast_to(np.asarray(freq, dtype=float), t.shape)
    phase = np.cumsum(f) / SR % 1.0
    if kind == "square":
        return np.where(phase < duty, 1.0, -1.0)
    if kind == "tri":
        return 4 * np.abs(phase - 0.5) - 1
    if kind == "saw":
        return 2 * phase - 1
    if kind == "sine":
        return np.sin(2 * np.pi * phase)
    raise ValueError(kind)


def noise(dur):
    return RNG.uniform(-1, 1, int(dur * SR))


def env(n, a=0.005, d=0.05, s=0.6, r=0.1, dur=None):
    """ADSR over n samples (sustain until the release)."""
    total = n / SR
    a_n, d_n, r_n = int(a * SR), int(d * SR), int(r * SR)
    s_n = max(0, n - a_n - d_n - r_n)
    e = np.concatenate([
        np.linspace(0, 1, max(1, a_n)),
        np.linspace(1, s, max(1, d_n)),
        np.full(s_n, s),
        np.linspace(s, 0, max(1, r_n)),
    ])
    return e[:n] if len(e) >= n else np.pad(e, (0, n - len(e)))


def lowpass(x, cutoff):
    """One-pole low-pass. cutoff may be an array (sweeps)."""
    if np.isscalar(cutoff):
        try:
            from scipy.signal import lfilter
            alpha = 1 - np.exp(-2 * np.pi * cutoff / SR)
            return lfilter([alpha], [1, -(1 - alpha)], x)
        except ImportError:
            pass
    c = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    alpha = 1 - np.exp(-2 * np.pi * c / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += alpha[i] * (x[i] - acc)
        y[i] = acc
    return y


def highpass(x, cutoff):
    return x - lowpass(x, cutoff)


def echo(x, delay=0.18, fb=0.35, mix=0.3, wrap=False):
    d = int(delay * SR)
    y = np.copy(x)
    for k in range(1, 5):
        g = mix * fb ** (k - 1)
        shifted = np.zeros_like(x)
        if wrap:
            shifted = np.roll(x, d * k)
        else:
            shifted[d * k:] = x[:-d * k] if d * k < len(x) else 0
        y += g * shifted
    return y


def norm(x, peak=0.8):
    m = np.max(np.abs(x)) or 1
    return x / m * peak


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def place(buf, sig, start):
    i = int(start * SR)
    end = min(len(buf), i + len(sig))
    buf[i:end] += sig[:end - i]


# =====================================================================
#  Sound effects
# =====================================================================
def sfx_whoosh(dur, f_hi, f_lo, peak):
    n = noise(dur)
    sweep = np.geomspace(f_hi, f_lo, len(n))
    x = lowpass(highpass(n, 300), sweep)
    e = np.sin(np.linspace(0, np.pi, len(x))) ** 1.5
    return norm(x * e, peak)


def sfx_alarm():
    # Two-tone siren, exactly 1.4 s so it loops cleanly (4 half-cycles).
    half = 0.35
    parts = []
    for k in range(4):
        f = 880 if k % 2 == 0 else 660   # whole cycles per half: no seam
        tone = osc(f, half, "square", 0.35) * 0.6 + osc(f, half, "saw") * 0.4
        parts.append(tone)
    one = np.concatenate(parts)
    # Filter two copies and keep the second, so the filter has already
    # settled when the loop starts again.
    x = lowpass(np.concatenate([one, one]), 2600)[len(one):]
    return norm(x, 0.6)


def sfx_alert():
    # Quick rising "!" sting: two chirps.
    a = osc(np.geomspace(500, 1400, int(0.09 * SR)), 0.09, "square", 0.3)
    b = osc(np.geomspace(700, 1900, int(0.13 * SR)), 0.13, "square", 0.3)
    gap = np.zeros(int(0.03 * SR))
    x = np.concatenate([a * env(len(a), 0.002, 0.03, 0.7, 0.03), gap, b * env(len(b), 0.002, 0.05, 0.6, 0.06)])
    return norm(lowpass(x, 5000), 0.7)


def jingle(notes, step, kind="square", duty=0.5, tail=0.6, peak=0.75):
    dur = len(notes) * step + tail
    buf = np.zeros(int(dur * SR))
    for i, n in enumerate(notes):
        if n is None:
            continue
        length = step * 1.6 if i < len(notes) - 1 else tail + step
        tone = osc(midi(n), length, kind, duty) * 0.5 + osc(midi(n) * 0.5, length, "tri") * 0.35
        place(buf, tone * env(len(tone), 0.004, 0.08, 0.5, length * 0.5), i * step)
    return norm(echo(lowpass(buf, 4500), 0.12, 0.3, 0.25), peak)


def sfx_vault():
    notes = [72, 76, 79, 84, 88, 91, 96]
    buf = jingle(notes, 0.06, "square", 0.25, 0.7, 0.7)
    shimmer = osc(midi(96), len(buf) / SR, "sine") * np.linspace(0.25, 0, len(buf))
    return norm(buf + shimmer, 0.75)


# =====================================================================
#  Music
# =====================================================================
def render_loop(bars, bpm, build, peak=0.7):
    beat = 60 / bpm
    dur = bars * 4 * beat
    buf = np.zeros(int(dur * SR) + int(2 * SR))   # room for tails
    build(buf, beat)
    # Fold the tail back onto the start so the loop is seamless.
    n = int(dur * SR)
    out = buf[:n].copy()
    out[:len(buf) - n] += buf[n:]
    return norm(out, peak)


def note(buf, start, length, n, kind, vol, duty=0.5, a=0.005, d=0.06, s=0.6, r=0.08, cutoff=None):
    tone = osc(midi(n), length, kind, duty)
    if cutoff:
        tone = lowpass(tone, cutoff)
    place(buf, tone * env(len(tone), a, d, s, r) * vol, start)


def hat(buf, start, vol, length=0.04):
    h = highpass(noise(length), 6000) * np.exp(-np.linspace(0, 8, int(length * SR)))
    place(buf, h * vol, start)


def music_farm():
    # Easy-going G major, 96 BPM, 16 bars: G - Em - C - D.
    chords = [(55, [67, 71, 74]), (52, [64, 67, 71]), (48, [64, 67, 72]), (50, [62, 66, 69])]
    melody = [
        [79, None, 78, 76, 74, None, 76, None], [74, None, 71, None, 72, 74, 76, None],
        [76, None, 74, 72, 71, None, 72, 74], [74, None, None, 76, 78, None, None, None],
        [79, None, 81, 79, 78, None, 76, None], [76, None, 74, None, 71, 72, 74, None],
        [72, None, 76, 74, 72, None, 71, None], [69, None, 71, None, 74, None, None, None],
    ]

    def build(buf, beat):
        for bar in range(16):
            root, triad = chords[bar % 4]
            t0 = bar * 4 * beat
            for b in range(4):  # walking-ish bass: root and fifth
                n = root - 12 + (7 if b % 2 == 1 else 0)
                note(buf, t0 + b * beat, beat * 0.9, n, "tri", 0.55, r=0.05)
            for e8 in range(8):  # arpeggio
                n = triad[e8 % 3] + (12 if e8 >= 6 else 0)
                note(buf, t0 + e8 * beat / 2, beat * 0.45, n, "square", 0.12, duty=0.25, r=0.06, cutoff=3000)
            mel = melody[bar % 8]
            if bar >= 4:
                for i, n in enumerate(mel):
                    if n is not None:
                        note(buf, t0 + i * beat / 2, beat * 0.8, n, "square", 0.16, duty=0.5, d=0.1, s=0.5, r=0.12, cutoff=3600)
            for b in range(4):
                hat(buf, t0 + b * beat + beat / 2, 0.06)

    return render_loop(16, 96, build, 0.6)


def music_menu():
    # Noir A minor, 70 BPM, 16 bars: Am - F - Dm - E. Soft pad, upright-ish
    # bass, a brushed ride and a muted lead in the second half.
    chords = [(45, [57, 60, 64]), (41, [57, 60, 65]), (38, [57, 62, 65]), (40, [56, 59, 64])]
    lead = [[None, 72, None, 71, 69, None, None, None], [None, 69, 72, None, 77, None, 76, None],
            [None, 74, None, 72, 69, None, 65, None], [68, None, None, 71, None, None, None, None]]

    def build(buf, beat):
        for bar in range(16):
            root, triad = chords[bar % 4]
            t0 = bar * 4 * beat
            for n in triad:  # pad: two detuned saws, filtered
                length = beat * 4
                p = (osc(midi(n), length, "saw") + osc(midi(n) * 1.004, length, "saw")) * 0.5
                p = lowpass(p, 900)
                place(buf, p * env(len(p), 0.6, 0.5, 0.7, 1.0) * 0.07, t0)
            for b, off in enumerate((0, 1.5, 2, 3.5)):  # bass
                n = root - 12 if b != 2 else root - 5
                note(buf, t0 + off * beat, beat * 0.7, n, "tri", 0.5, a=0.01, d=0.2, s=0.3, r=0.1)
            for b in range(4):  # swung ride
                hat(buf, t0 + b * beat, 0.05, 0.12)
                hat(buf, t0 + b * beat + beat * 0.66, 0.03, 0.06)
            if bar >= 8:
                for i, n in enumerate(lead[bar % 4]):
                    if n is not None:
                        note(buf, t0 + i * beat / 2, beat * 0.9, n, "square", 0.08, duty=0.3,
                             a=0.02, d=0.2, s=0.4, r=0.2, cutoff=1800)
        buf[:] = echo(buf, 0.43, 0.3, 0.2)

    return render_loop(16, 70, build, 0.55)


# =====================================================================
#  Dialogue: character voices and conversation sounds (polish pass)
# =====================================================================
def voice_blip(f0, kind, dur, vib=0.0, noise_mix=0.0, duty=0.5, drop=0.85, peak=0.7):
    """One short syllable: a tone that slides down a little, with optional
    vibrato (bleat) and breath noise (growl)."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    f = f0 * np.linspace(1.0, drop, n) * (1 + vib * np.sin(2 * np.pi * 28 * t))
    x = osc(f, dur, kind, duty)
    if noise_mix:
        x = x * (1 - noise_mix) + lowpass(noise(dur), 1800) * noise_mix * 3
    x = lowpass(x, 3200)
    return norm(x * env(n, 0.004, 0.02, 0.6, dur * 0.45), peak)


def dialogue_sounds():
    return {
        # Each speaker types with their own voice; pitch varies per blip in GML.
        "snd_voice_goat":  voice_blip(520, "square", 0.055, vib=0.04, duty=0.35),
        "snd_voice_mama":  voice_blip(700, "tri", 0.06, vib=0.03),
        "snd_voice_elder": voice_blip(300, "square", 0.075, vib=0.06, duty=0.25, drop=0.8),
        "snd_voice_scout": voice_blip(640, "square", 0.045, duty=0.5, drop=0.92),
        "snd_voice_bear":  voice_blip(150, "saw", 0.08, noise_mix=0.25, drop=0.75),
        "snd_voice_wolf":  voice_blip(260, "square", 0.06, noise_mix=0.15, duty=0.3, drop=0.8),
        "snd_dlg_open":    jingle([67, 74], 0.05, "tri", 0.5, 0.2, 0.6),
        "snd_dlg_next":    voice_blip(880, "tri", 0.035, drop=1.1, peak=0.5),
        "snd_dlg_close":   jingle([74, 67], 0.05, "tri", 0.5, 0.2, 0.6),
        "snd_emote_pop":   norm(osc(np.geomspace(500, 1500, int(0.07 * SR)), 0.07, "sine")
                                * env(int(0.07 * SR), 0.002, 0.03, 0.4, 0.03), 0.7),
    }


# =====================================================================
#  Output
# =====================================================================
def write_ogg(path, data, sr=SR):
    """Encodes Ogg Vorbis in small blocks: libsndfile's Vorbis encoder can
    overflow the stack on Windows when handed a long buffer in one call."""
    data = data.astype(np.float32)
    channels = 1 if data.ndim == 1 else data.shape[1]
    with sf.SoundFile(str(path), "w", samplerate=sr, channels=channels, format="OGG", subtype="VORBIS") as f:
        for i in range(0, len(data), 4096):
            f.write(data[i:i + 4096])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--kenney", type=Path)
    ap.add_argument("--junkala", type=Path)
    ap.add_argument("--work", type=Path, required=True, help="scratch folder for rendered files")
    ap.add_argument("--voices", action="store_true", help="only build the dialogue voices and sounds")
    a = ap.parse_args()
    a.work.mkdir(parents=True, exist_ok=True)

    if a.voices:
        for name, data in dialogue_sounds().items():
            dst = a.work / f"{name}.ogg"
            write_ogg(dst, data)
            gm.sound(name, dst, duration=len(data) / SR, volume=0.6)
            print(name, round(len(data) / SR, 3), "s")
        return

    for name, (pack, fname, vol) in KENNEY.items():
        src = a.kenney / pack / "Audio" / fname
        info = sf.info(str(src))
        gm.sound(name, src, duration=info.duration, stereo=(info.channels == 2), volume=vol)

    for name, fname in JUNKALA.items():
        data, sr = sf.read(str(a.junkala / fname))
        dst = a.work / f"{name}.ogg"
        write_ogg(dst, data, sr)
        gm.sound(name, dst, duration=len(data) / sr, streamed=True, stereo=True, volume=0.7)

    synth = {
        "snd_dash":       (sfx_whoosh(0.26, 4200, 500, 0.8), 0.7, False),
        "snd_horn_throw": (sfx_whoosh(0.18, 6000, 1500, 0.7), 0.6, False),
        "snd_alarm":      (sfx_alarm(), 0.5, False),
        "snd_alert":      (sfx_alert(), 0.6, False),
        "snd_win":        (jingle([72, 76, 79, 84, None, 79, 84], 0.11, "square", 0.5, 0.9), 0.8, False),
        "snd_lose":       (jingle([67, 63, 60, None, 55], 0.2, "square", 0.5, 0.9), 0.8, False),
        "snd_vault":      (sfx_vault(), 0.8, False),
        "mus_farm":       (music_farm(), 0.55, True),
        "mus_menu":       (music_menu(), 0.6, True),
    }
    for name, (data, vol, streamed) in synth.items():
        dst = a.work / f"{name}.ogg"
        write_ogg(dst, data)
        gm.sound(name, dst, duration=len(data) / SR, streamed=streamed, volume=vol)
        print(name, round(len(data) / SR, 2), "s")


if __name__ == "__main__":
    main()
