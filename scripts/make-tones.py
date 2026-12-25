#!/usr/bin/env python3
# Make DynoShell's built-in tones from maths: no recordings, so they are ours
# (GPL-3.0-or-later like the rest of the project).
#
#   python3 scripts/make-tones.py [out-dir]     default: assets/sounds
#
# Needs numpy and ffmpeg (with libvorbis). Output is deterministic: the same
# script makes the same sounds. Every pack plays the same short motifs, each
# with its own instrument, so a pack sounds like one family.
import json
import shutil
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 44100
ROOT = Path(__file__).resolve().parent.parent
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "assets" / "sounds"


def midi(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def env(n, attack, decay):
    t = np.arange(n) / RATE
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    a = a * a * (3 - 2 * a)  # smooth start, no click
    return a * np.exp(-t / decay)


def glide(f0, f1, n, time):
    # A short glide into the note: the "fluid" part.
    t = np.arange(n) / RATE
    k = np.clip(t / max(time, 1e-4), 0, 1)
    k = 1 - (1 - k) ** 3
    f = f0 + (f1 - f0) * k
    return 2 * np.pi * np.cumsum(f) / RATE


# ---------------- instruments: (freq, length s, velocity) -> samples
def glass(f, length, v, rng):
    n = int(length * RATE)
    ph = glide(f * 0.985, f, n, 0.03)
    out = np.zeros(n)
    for ratio, amp, dec in ((1, 1, 0.9), (2.0, 0.35, 0.5), (3.01, 0.18, 0.3), (5.43, 0.08, 0.15)):
        if f * ratio > 11000:
            continue
        out += amp * np.sin(ph * ratio) * env(n, 0.002, dec * length)
    shimmer = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * np.arange(n) / RATE)
    return v * out * shimmer


def wood(f, length, v, rng):
    n = int(length * RATE)
    ph = 2 * np.pi * f * np.arange(n) / RATE
    out = np.sin(ph) * env(n, 0.001, 0.32 * length + 0.05)
    out += 0.42 * np.sin(ph * 3.93) * env(n, 0.001, 0.05)
    out += 0.12 * np.sin(ph * 9.2) * env(n, 0.0005, 0.012)
    knock = rng.standard_normal(n) * env(n, 0.0002, 0.004) * 0.08
    return v * (out + knock)


def bubble(f, length, v, rng):
    n = int(length * RATE)
    t = np.arange(n) / RATE
    # A bubble's pitch rises as it closes.
    fr = f * (0.72 + 0.28 * (1 - np.exp(-t / 0.045))) * (1 + 0.35 * t / max(length, 0.01))
    ph = 2 * np.pi * np.cumsum(fr) / RATE
    out = np.sin(ph) * env(n, 0.003, 0.09 + 0.18 * length)
    out += 0.2 * np.sin(2 * ph) * env(n, 0.003, 0.05)
    return v * out


def bell(f, length, v, rng):
    n = int(length * RATE)
    ph = 2 * np.pi * f * np.arange(n) / RATE
    out = np.zeros(n)
    partials = ((0.56, 1.0, 1.0), (0.92, 0.67, 0.9), (1.19, 1.0, 0.65), (1.7, 1.8, 0.55),
                (2.0, 2.67, 0.33), (2.74, 1.67, 0.32), (3.0, 1.46, 0.25), (3.76, 1.33, 0.2), (4.07, 1.33, 0.15))
    for ratio, amp, dec in partials:
        if f * ratio > 11000:
            continue
        out += amp * np.sin(ph * ratio) * env(n, 0.004, dec * length * 0.9)
    return v * out / 6.5


def kalimba(f, length, v, rng):
    # Karplus-Strong: a plucked tine.
    n = int(length * RATE)
    period = int(RATE / f)
    buf = rng.uniform(-1, 1, period)
    for _ in range(6):  # a soft thumb, not a sharp pick
        buf = 0.5 * (buf + np.roll(buf, 1))
    buf = (buf - buf.mean()) * np.hanning(period)
    out = np.zeros(n)
    for i in range(n):
        out[i] = buf[i % period]
        j = (i + 1) % period
        buf[i % period] = 0.996 * 0.5 * (buf[i % period] + buf[j])
    out = 0.6 * out + 0.4 * np.sin(2 * np.pi * f * np.arange(n) / RATE) * env(n, 0.001, 0.4 * length)
    return v * out * env(n, 0.004, 0.6 * length + 0.1)


def aurora(f, length, v, rng):
    n = int(length * RATE)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for det in (-0.006, 0, 0.007):
        ph = 2 * np.pi * f * (1 + det) * t
        out += np.sin(ph) + 0.3 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph)
    a = np.clip(t / 0.08, 0, 1)
    rel = np.clip((length - t) / (0.55 * length), 0, 1)
    return v * out / 3 * (a * a * (3 - 2 * a)) * rel ** 1.5


PACKS = [
    ("glass", "Glass", glass, 0),
    ("wood", "Wood", wood, -12),
    ("bubbles", "Bubbles", bubble, 0),
    ("bells", "Bells", bell, 0),
    ("kalimba", "Kalimba", kalimba, -12),
    ("aurora", "Aurora", aurora, -12),
]

# ---------------- motifs: (start s, midi note, length s, velocity)
# Tuned to an E major pentatonic so every pack stays friendly.
MOTIFS = {
    "notification": [(0, 76, 0.55, 0.8), (0.11, 83, 0.7, 0.7)],
    "message": [(0, 79, 0.4, 0.7), (0.08, 83, 0.55, 0.6)],
    "reminder": [(0, 76, 0.5, 0.7), (0.13, 80, 0.5, 0.7), (0.26, 83, 0.9, 0.8)],
    "alarm": [(0, 76, 0.45, 0.9), (0.18, 83, 0.45, 0.8), (0.36, 80, 0.45, 0.8), (0.54, 88, 0.9, 0.9),
              (1.25, 76, 0.45, 0.9), (1.43, 83, 0.45, 0.8), (1.61, 80, 0.45, 0.8), (1.79, 88, 0.9, 0.9)],
    "timer": [(0, 83, 0.25, 0.8), (0.16, 83, 0.25, 0.8), (0.32, 83, 0.25, 0.8), (0.52, 88, 0.9, 0.9)],
    "charger-on": [(0, 71, 0.35, 0.6), (0.07, 76, 0.35, 0.65), (0.14, 83, 0.7, 0.7)],
    "charger-off": [(0, 83, 0.35, 0.6), (0.08, 76, 0.6, 0.55)],
    "battery-low": [(0, 80, 0.5, 0.75), (0.2, 75, 0.9, 0.7)],
    "volume": [(0, 83, 0.12, 0.5)],
    "screenshot": [(0, 88, 0.18, 0.6), (0.05, 95, 0.4, 0.45)],
    "lock": [(0, 76, 0.3, 0.55), (0.09, 71, 0.5, 0.5)],
    "unlock": [(0, 71, 0.3, 0.5), (0.08, 76, 0.5, 0.55)],
    "device-added": [(0, 76, 0.3, 0.6), (0.08, 80, 0.5, 0.6)],
    "device-removed": [(0, 80, 0.3, 0.55), (0.08, 76, 0.5, 0.5)],
    "click": [(0, 88, 0.05, 0.35)],
    "error": [(0, 72, 0.35, 0.7), (0.14, 71, 0.6, 0.65)],
    "done": [(0, 76, 0.3, 0.6), (0.07, 80, 0.3, 0.6), (0.14, 83, 0.3, 0.6), (0.21, 88, 0.8, 0.7)],
}


def render(inst, motif, shift, rng):
    end = max(s + l for s, _, l, _ in motif) + 0.35
    out = np.zeros(int(end * RATE))
    for start, note, length, vel in motif:
        x = inst(midi(note + shift), length, vel, rng)
        tail = min(len(x), int(0.06 * RATE))  # every note fades out: no click
        x[-tail:] *= np.cos(np.linspace(0, np.pi / 2, tail)) ** 2
        i = int(start * RATE)
        out[i:i + len(x)] += x[: len(out) - i]
    return out


def space(x, amount=0.18):
    # A small, soft room: a few feedback delays, lightly filtered.
    y = x.copy()
    for ms, g in ((29.7, 0.5), (37.1, 0.45), (41.1, 0.4), (43.7, 0.35)):
        d = int(ms * RATE / 1000)
        buf = np.zeros(len(x) + d * 12)
        buf[: len(x)] = x
        for k in range(1, 12):
            buf[k * d: k * d + len(x)] += x * (g ** k)
        y += amount * 0.25 * buf[: len(x)]
    return y


def finish(x, dry=False):
    if not dry:
        x = space(x)
    # No steady offset: a gentle high-pass (one pole, about 40 Hz).
    a = np.exp(-2 * np.pi * 40 / RATE)
    y = np.zeros_like(x)
    prev_x = prev_y = 0.0
    for i, v in enumerate(x):
        prev_y = a * (prev_y + v - prev_x)
        prev_x = v
        y[i] = prev_y
    x = y
    # The same loudness for every tone (-18 dB RMS over the sounding part),
    # never louder than 0.8 at the peak.
    loud = np.abs(x) > 0.02 * (np.max(np.abs(x)) or 1)
    rms = np.sqrt(np.mean(x[loud] ** 2)) if loud.any() else 1
    x = x * (10 ** (-18 / 20) / (rms or 1))
    peak = np.max(np.abs(x)) or 1
    if peak > 0.8:
        x = x * 0.8 / peak
    fade = min(len(x), int(0.04 * RATE))
    x[-fade:] *= np.linspace(1, 0, fade)
    # Trim silence at the end.
    idx = np.where(np.abs(x) > 1e-3)[0]
    return x[: idx[-1] + 1] if len(idx) else x


def write_wav(path, x):
    data = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)


def main():
    if not shutil.which("ffmpeg"):
        sys.exit("ffmpeg is needed to encode the tones")
    OUT.mkdir(parents=True, exist_ok=True)
    # index.json also lists what make-sounds.py makes (ringtones, alerts and
    # the newer packs): keep those, replace only the classic six.
    path = OUT / "index.json"
    index = json.loads(path.read_text()) if path.exists() else {}
    ours = {p[0] for p in PACKS}
    others = [p for p in index.get("packs", []) if p["id"] not in ours]
    index["packs"] = []
    with tempfile.TemporaryDirectory() as tmp:
        for pid, name, inst, shift in PACKS:
            (OUT / pid).mkdir(exist_ok=True)
            sounds = []
            for event in sorted(MOTIFS):
                rng = np.random.default_rng(sum(map(ord, pid + "/" + event)))
                x = finish(render(inst, MOTIFS[event], shift, rng), dry=event in ("click", "volume"))
                wav = Path(tmp) / f"{pid}-{event}.wav"
                write_wav(wav, x)
                ogg = OUT / pid / f"{event}.ogg"
                subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-ac", "1", "-ar", "32000",
                                "-c:a", "libvorbis", "-q:a", "2", "-map_metadata", "-1", "-fflags", "+bitexact",
                                "-flags:a", "+bitexact", str(ogg)], check=True)
                sounds.append({"id": event, "seconds": round(len(x) / RATE, 2)})
            index["packs"].append({"id": pid, "name": name, "sounds": sounds})
    index["packs"] += others
    (OUT / "index.json").write_text(json.dumps(index, indent=1) + "\n")
    print(OUT)


if __name__ == "__main__":
    main()
