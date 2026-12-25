#!/usr/bin/env python3
# Make DynoShell's richer sounds (R66) from maths: no recordings and no
# borrowed melodies, so they are ours (GPL-3.0-or-later like the rest).
#
#   python3 scripts/make-sounds.py [out-dir] [--only ring|packs|alerts] [--wav]
#
# Makes, in stereo at 44.1 kHz:
#   ringtones/<id>.ogg    24 long, looping ringtones for alarms, timers and reminders
#   <pack>/<sound>.ogg    24 more sound packs, each with its own melodies
#   alerts/<id>.ogg       60 single alert sounds to pick for any event
# and adds them to index.json next to the six packs of scripts/make-tones.py.
#
# Needs numpy and ffmpeg (with libvorbis). The output is deterministic.
# Instruments are modelled from physics (bar and bell modes, FM, additive
# strings), placed in stereo and given one shared room (a convolution reverb).
import json
import shutil
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

import numpy as np

RATE = 44100
NYQ = RATE / 2
ROOT = Path(__file__).resolve().parent.parent
TAU = 2 * np.pi


# =============================================================== helpers

def midi(note):
    return 440.0 * 2 ** ((note - 69) / 12)


def times(n):
    return np.arange(n) / RATE


def smooth_attack(n, attack):
    a = np.clip(times(n) / max(attack, 1e-4), 0, 1)
    return a * a * (3 - 2 * a)


def decay(n, tau):
    return np.exp(-times(n) / max(tau, 1e-4))


def release(x, seconds):
    # Every note ends in a smooth fade: no click, ever.
    k = min(x.shape[-1], int(seconds * RATE))
    if k > 1:
        x[..., -k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    return x


def length_for(tau, floor=0.05, cap=8.0):
    # Long enough for a decay of tau to fall below -66 dB.
    return int(min(cap, max(floor, tau * 7.6)) * RATE)


def fft_filter(x, curve):
    # curve(freqs) -> gain; zero-phase, on the whole signal.
    n = x.shape[-1]
    size = 1 << int(np.ceil(np.log2(max(n, 2) * 2)))
    spec = np.fft.rfft(x, size)
    f = np.fft.rfftfreq(size, 1 / RATE)
    out = np.fft.irfft(spec * curve(f), size)
    return out[..., :n]


def lowpass_curve(cut, order=2):
    return lambda f: 1 / np.sqrt(1 + (f / max(cut, 1)) ** (2 * order))


def highpass_curve(cut, order=2):
    return lambda f: 1 / np.sqrt(1 + (max(cut, 1) / np.maximum(f, 1e-3)) ** (2 * order))


def band_curve(lo, hi, order=2):
    lp, hp = lowpass_curve(hi, order), highpass_curve(lo, order)
    return lambda f: lp(f) * hp(f)


def noise(n, rng):
    return rng.standard_normal(n)


def modes(f, n, ratios, amps, taus, attack=0.0015, detune=None, phase_rng=None):
    # A struck body: one decaying sine per vibration mode.
    t = times(n)
    out = np.zeros(n)
    for k, (r, a, tau) in enumerate(zip(ratios, amps, taus)):
        fr = f * r * (1 + (detune[k] if detune is not None else 0))
        if fr >= NYQ * 0.9:
            continue
        ph0 = phase_rng.uniform(0, TAU) if phase_rng is not None else 0
        out += a * np.sin(TAU * fr * t + ph0) * np.exp(-t / tau)
    return out * smooth_attack(n, attack)


def pitch_tau(f, base, ref=440.0, power=0.5):
    # Higher notes ring for less time, as on a real bar or string.
    return base * (ref / f) ** power


# ========================================================== instruments
# Each takes (f Hz, duration s, velocity 0..1, rng) and returns a mono or
# stereo (2, n) array. Duration is how long the note is held; struck
# instruments ring on by themselves.

def marimba(f, d, v, rng):
    tau = pitch_tau(f, 0.55, power=0.65)
    n = length_for(tau)
    body = modes(f, n, (1, 3.99, 10.65), (1, 0.32 * v, 0.1 * v), (tau, tau * 0.22, tau * 0.07))
    mallet = fft_filter(noise(n, rng) * decay(n, 0.0025), band_curve(200, 2500)) * 0.25 * v
    return v * (body + mallet)


def woodblock(f, d, v, rng):
    n = length_for(0.06)
    body = modes(f, n, (1, 2.61, 4.3), (1, 0.4, 0.2), (0.05, 0.02, 0.01), attack=0.0005)
    click = fft_filter(noise(n, rng) * decay(n, 0.001), band_curve(1500, 6000)) * 0.3
    return v * (body + click)


def vibes(f, d, v, rng):
    tau = pitch_tau(f, 1.6, power=0.4)
    n = length_for(tau, cap=6)
    body = modes(f, n, (1, 4.0, 10.0), (1, 0.22 * v, 0.05 * v), (tau, tau * 0.18, tau * 0.05))
    trem = 1 - 0.22 * (0.5 + 0.5 * np.sin(TAU * 5.2 * times(n)))
    mallet = fft_filter(noise(n, rng) * decay(n, 0.002), band_curve(300, 3000)) * 0.12
    return v * (body * trem + mallet)


def celesta(f, d, v, rng):
    tau = pitch_tau(f, 0.9, power=0.45)
    n = length_for(tau, cap=4)
    body = modes(f, n, (1, 2.0, 3.0, 4.16), (1, 0.28, 0.1, 0.05), (tau, tau * 0.4, tau * 0.2, tau * 0.1))
    hammer = fft_filter(noise(n, rng) * decay(n, 0.0015), band_curve(800, 5000)) * 0.08
    return v * (body + hammer)


def glock(f, d, v, rng):
    # A free bar: modes at 1, 2.756, 5.404.
    tau = pitch_tau(f, 1.4, ref=1000, power=0.5)
    n = length_for(tau, cap=4)
    body = modes(f, n, (1, 2.756, 5.404), (1, 0.18, 0.06), (tau, tau * 0.3, tau * 0.12), attack=0.0008)
    return v * body


def musicbox(f, d, v, rng):
    tau = pitch_tau(f, 0.9, ref=1000, power=0.5)
    n = length_for(tau, cap=4)
    det = rng.uniform(-0.0015, 0.0015, 5)
    body = modes(f, n, (1, 2.0, 3.0, 5.4, 8.9), (1, 0.12, 0.2, 0.06, 0.03),
                 (tau, tau * 0.5, tau * 0.35, tau * 0.12, tau * 0.06), attack=0.0008, detune=det)
    tick = fft_filter(noise(n, rng) * decay(n, 0.0008), band_curve(2000, 9000)) * 0.05
    return v * (body + tick)


def chime(f, d, v, rng):
    # A tubular chime: the free-free bar's modes, a long, gently beating ring.
    tau = pitch_tau(f, 2.2, power=0.35)
    n = length_for(tau, cap=7)
    det = np.array([0, 0.0012, -0.001, 0.0008])
    body = modes(f, n, (1, 2.756, 5.404, 8.933), (1, 0.55, 0.3, 0.12),
                 (tau, tau * 0.6, tau * 0.35, tau * 0.2), attack=0.002, detune=det)
    return v * body * 0.8


def bell(f, d, v, rng):
    # Inharmonic partials of a church bell (after Risset's bell), slightly
    # detuned in pairs so the ring beats slowly.
    tau = pitch_tau(f, 2.0, power=0.35)
    n = length_for(tau, cap=7)
    ratios = (0.56, 0.5625, 0.92, 0.9225, 1.19, 1.7, 2.0, 2.74, 3.0, 3.76, 4.07)
    amps = (1.0, 0.67, 1.0, 1.8, 2.67, 1.67, 1.46, 1.33, 1.33, 1.0, 1.33)
    durs = (1.0, 0.9, 0.65, 0.55, 0.325, 0.35, 0.25, 0.2, 0.15, 0.1, 0.075)
    body = modes(f, n, ratios, amps, [tau * k for k in durs], attack=0.003)
    return v * body / 8


def crystal(f, d, v, rng):
    # A struck glass: a clean body with a brief, bright inharmonic edge (FM).
    tau = pitch_tau(f, 1.1, power=0.4)
    n = length_for(tau, cap=5)
    t = times(n)
    index = 1.6 * v * np.exp(-t / 0.05)
    mod = np.sin(TAU * f * 3.51 * t)
    body = np.sin(TAU * f * t + index * mod) * np.exp(-t / tau)
    body += 0.25 * np.sin(TAU * f * 2.0 * t) * np.exp(-t / (tau * 0.4))
    shimmer = 1 + 0.006 * np.sin(TAU * 4.7 * t)
    return v * body * shimmer * smooth_attack(n, 0.0015)


def epiano(f, d, v, rng):
    # An electric piano: FM with a decaying index (warm "bark" when played
    # hard) and a short metallic tine at the start.
    tau = pitch_tau(f, 1.3, power=0.45)
    hold = max(d, 0.15)
    n = int((hold + min(tau * 3, 2.5)) * RATE)
    t = times(n)
    index = (0.6 + 2.2 * v) * np.exp(-t / 0.35) + 0.25
    body = np.sin(TAU * f * t + index * np.sin(TAU * f * t))
    tine = 0.18 * v * np.sin(TAU * f * 7.0 * t + 1.2 * np.sin(TAU * f * 14 * t)) * np.exp(-t / 0.02)
    amp = np.exp(-t / tau) * np.where(t < hold, 1, np.exp(-(t - hold) / 0.12))
    return v * (body + tine) * amp * smooth_attack(n, 0.002) * 0.8


def harp(f, d, v, rng):
    # A plucked string: harmonics shaped by where it is plucked, higher ones
    # fading first; a touch of stiffness stretches them.
    tau = pitch_tau(f, 1.2, power=0.5)
    n = length_for(tau, cap=5)
    t = times(n)
    out = np.zeros(n)
    pos = 0.18
    for k in range(1, 16):
        fk = f * k * np.sqrt(1 + 0.00012 * k * k)
        if fk > NYQ * 0.85:
            break
        a = abs(np.sin(np.pi * k * pos)) / k ** 1.2
        out += a * np.sin(TAU * fk * t) * np.exp(-t * (1 + 0.55 * (k - 1)) / tau)
    return v * out * smooth_attack(n, 0.001) * 1.3


def koto(f, d, v, rng):
    # A brighter, shorter pluck with a little bend into the note.
    tau = pitch_tau(f, 0.6, power=0.5)
    n = length_for(tau, cap=3)
    t = times(n)
    bend = f * (1 + 0.012 * np.exp(-t / 0.03))
    ph = TAU * np.cumsum(bend) / RATE
    out = np.zeros(n)
    for k in range(1, 12):
        if f * k > NYQ * 0.85:
            break
        out += (abs(np.sin(np.pi * k * 0.12)) / k) * np.sin(k * ph) * np.exp(-t * (1 + 0.8 * (k - 1)) / tau)
    return v * out * smooth_attack(n, 0.0008) * 1.4


def kalimba(f, d, v, rng):
    tau = pitch_tau(f, 0.8, power=0.5)
    n = length_for(tau, cap=4)
    body = modes(f, n, (1, 5.95, 8.1), (1, 0.18, 0.05), (tau, tau * 0.08, tau * 0.04), attack=0.001)
    thumb = fft_filter(noise(n, rng) * decay(n, 0.003), band_curve(150, 1500)) * 0.1
    return v * (body + thumb)


def steeldrum(f, d, v, rng):
    tau = pitch_tau(f, 0.9, power=0.4)
    n = length_for(tau, cap=4)
    t = times(n)
    drop = f * (1 + 0.01 * np.exp(-t / 0.015))
    ph = TAU * np.cumsum(drop) / RATE
    out = (np.sin(ph) * np.exp(-t / tau) + 0.5 * np.sin(2 * ph) * np.exp(-t / (tau * 0.5))
           + 0.22 * np.sin(3 * ph + 0.3) * np.exp(-t / (tau * 0.3)) + 0.1 * np.sin(4.02 * ph) * np.exp(-t / (tau * 0.2)))
    return v * out * smooth_attack(n, 0.0015) * 0.8


def flute(f, d, v, rng):
    hold = max(d, 0.1)
    n = int((hold + 0.25) * RATE)
    t = times(n)
    vib = 1 + 0.004 * np.sin(TAU * 5.0 * t) * np.clip((t - 0.25) / 0.3, 0, 1)
    ph = TAU * np.cumsum(f * vib) / RATE
    tone = np.sin(ph) + 0.12 * np.sin(2 * ph) + 0.04 * np.sin(3 * ph)
    breath = fft_filter(noise(n, rng), band_curve(f * 1.5, f * 5)) * 0.05
    amp = smooth_attack(n, 0.07) * np.where(t < hold, 1, np.exp(-(t - hold) / 0.07))
    return v * (tone + breath) * amp * 0.9


def saw_voice(f, t, bright):
    out = np.zeros(len(t))
    for k in range(1, 40):
        fk = f * k
        if fk > min(NYQ * 0.85, bright):
            break
        out += np.sin(TAU * fk * t) / k
    return out


def pad(f, d, v, rng):
    # Detuned voices spread across the stereo field, softly filtered.
    hold = max(d, 0.4)
    n = int((hold + 1.2) * RATE)
    t = times(n)
    left = np.zeros(n)
    right = np.zeros(n)
    for i, cents in enumerate((-9, -4, 0, 5, 10)):
        fr = f * 2 ** (cents / 1200)
        voice = saw_voice(fr, t + rng.uniform(0, 1), 2400)
        pan = (i / 4) * 0.8 + 0.1
        left += voice * np.cos(pan * np.pi / 2)
        right += voice * np.sin(pan * np.pi / 2)
    amp = smooth_attack(n, min(0.9, hold * 0.5)) * np.where(t < hold, 1, np.exp(-(t - hold) / 0.35))
    out = np.vstack([left, right]) * amp / 5
    return v * fft_filter(out, lowpass_curve(1800, 2)) * 0.9


def air(f, d, v, rng):
    # A breathy choir-like pad: sines with a soft vowel and a breath on top.
    hold = max(d, 0.4)
    n = int((hold + 1.0) * RATE)
    t = times(n)
    out = np.zeros(n)
    for k, a in ((1, 1), (2, 0.35), (3, 0.18), (4, 0.06)):
        for det in (-0.003, 0.003):
            out += a * np.sin(TAU * f * k * (1 + det) * t + rng.uniform(0, TAU))
    breath = fft_filter(noise(n, rng), band_curve(f, f * 4)) * 0.04
    amp = smooth_attack(n, min(0.6, hold * 0.4)) * np.where(t < hold, 1, np.exp(-(t - hold) / 0.3))
    return v * (out / 3 + breath) * amp


def synthpluck(f, d, v, rng):
    tau = 0.35
    n = length_for(tau, cap=2.5)
    t = times(n)
    out = np.zeros(n)
    for cents in (-6, 6):
        fr = f * 2 ** (cents / 1200)
        for k in range(1, 30):
            if fr * k > NYQ * 0.85:
                break
            out += np.sin(TAU * fr * k * t) / k * np.exp(-t * (1 + 0.35 * (k - 1)) / tau)
    return v * out * smooth_attack(n, 0.001) * 0.45


def bass(f, d, v, rng):
    hold = max(d, 0.12)
    n = int((hold + 0.2) * RATE)
    t = times(n)
    out = np.sin(TAU * f * t) + 0.25 * np.sin(TAU * 2 * f * t) * np.exp(-t / 0.15)
    amp = smooth_attack(n, 0.006) * np.exp(-t / 1.2) * np.where(t < hold, 1, np.exp(-(t - hold) / 0.05))
    return v * out * amp


def drop(f, d, v, rng):
    # A water drop: a sine whose pitch rises quickly as it closes.
    n = length_for(0.09, cap=0.6)
    t = times(n)
    fr = f * (0.62 + 0.38 * (1 - np.exp(-t / 0.03)))
    ph = TAU * np.cumsum(fr) / RATE
    return v * np.sin(ph) * np.exp(-t / 0.09) * smooth_attack(n, 0.002)


def sine(f, d, v, rng):
    hold = max(d, 0.05)
    n = int((hold + 0.4) * RATE)
    t = times(n)
    amp = smooth_attack(n, 0.004) * np.exp(-t / max(hold * 1.5, 0.2))
    return v * np.sin(TAU * f * t) * amp


# ------------------------------------------------------------ percussion
# Pitch is ignored for most.

def shaker(f, d, v, rng):
    n = length_for(0.03, cap=0.3)
    x = fft_filter(noise(n, rng), band_curve(5000, 12000)) * smooth_attack(n, 0.006) * decay(n, 0.035)
    return v * x * 0.5


def tick(f, d, v, rng):
    n = length_for(0.01, cap=0.1)
    t = times(n)
    return v * (np.sin(TAU * 2600 * t) * 0.6 + fft_filter(noise(n, rng), band_curve(3000, 9000)) * 0.3) * np.exp(-t / 0.008)


def softkick(f, d, v, rng):
    n = length_for(0.18, cap=0.6)
    t = times(n)
    fr = 48 + 70 * np.exp(-t / 0.03)
    return v * np.sin(TAU * np.cumsum(fr) / RATE) * np.exp(-t / 0.18) * smooth_attack(n, 0.001)


def snap(f, d, v, rng):
    n = length_for(0.04, cap=0.25)
    x = fft_filter(noise(n, rng), band_curve(1200, 5000)) * decay(n, 0.03) * smooth_attack(n, 0.0005)
    return v * x * 0.7


def rim(f, d, v, rng):
    n = length_for(0.03, cap=0.2)
    t = times(n)
    x = np.sin(TAU * 1750 * t) * np.exp(-t / 0.012) + fft_filter(noise(n, rng), band_curve(2000, 7000)) * np.exp(-t / 0.006) * 0.5
    return v * x * 0.6


INSTRUMENTS = {
    "marimba": marimba, "woodblock": woodblock, "vibes": vibes, "celesta": celesta, "glock": glock,
    "musicbox": musicbox, "chime": chime, "bell": bell, "crystal": crystal, "epiano": epiano, "harp": harp,
    "koto": koto, "kalimba": kalimba, "steeldrum": steeldrum, "flute": flute, "pad": pad, "air": air,
    "synthpluck": synthpluck, "bass": bass, "drop": drop, "sine": sine,
    "shaker": shaker, "tick": tick, "softkick": softkick, "snap": snap, "rim": rim,
}
PERCUSSION = {"shaker", "tick", "softkick", "snap", "rim"}


# ================================================================ mixing

class Mix:
    """A stereo bus: notes go in at a time and a place, with a reverb send."""

    def __init__(self, seconds):
        self.n = int(seconds * RATE)
        self.dry = np.zeros((2, self.n))
        self.send = np.zeros(self.n)

    def add(self, x, at, pan=0.0, gain=1.0, wet=0.2, width=0.0):
        x = np.asarray(x, dtype=float)
        if x.ndim == 1:
            # Equal-power pan; width adds a few samples of delay on one side.
            # Equal-power pan. Width spreads a note a little wider across the
            # field; no time delay between the sides, so it never sounds
            # hollow and still plays well on one speaker.
            a = (np.clip(pan * (1 + width), -0.9, 0.9) + 1) * np.pi / 4
            stereo = np.vstack([x * np.cos(a), x * np.sin(a)]) * np.sqrt(2)
        else:
            stereo = x
        stereo = stereo * gain
        i = max(0, int(round(at * RATE)))
        if i >= self.n:
            return
        k = min(stereo.shape[1], self.n - i)
        self.dry[:, i:i + k] += stereo[:, :k]
        self.send[i:i + k] += stereo[:, :k].mean(axis=0) * wet

    def render(self, room):
        wet = room.apply(self.send) if np.any(self.send) else 0
        return self.dry + wet


class Room:
    """A synthetic stereo hall: early reflections and a diffuse tail whose
    highs die sooner than its lows. Left and right are decorrelated."""

    def __init__(self, seconds=1.8, predelay=0.018, damping=4500, seed=7):
        rng = np.random.default_rng(seed)
        n = int(seconds * 1.6 * RATE)
        t = times(n)
        irs = []
        for side in range(2):
            tail = rng.standard_normal(n)
            lo = fft_filter(tail, lowpass_curve(damping, 2)) * np.exp(-6.9 * t / seconds)
            hi = fft_filter(tail, highpass_curve(damping, 2)) * np.exp(-6.9 * t / (seconds * 0.45))
            ir = (lo + 0.6 * hi) * smooth_attack(n, 0.02)
            for ms, g in ((7.1, 0.5), (11.3, 0.38), (17.9, 0.3), (23.4, 0.22), (31.7, 0.15)):
                j = int((ms + side * 1.7) * RATE / 1000)
                ir[j] += g * 8
            pre = int(predelay * RATE)
            ir = np.concatenate([np.zeros(pre), ir])
            irs.append(ir / np.sqrt(np.sum(ir ** 2)))
        self.irs = irs

    def apply(self, mono):
        n = len(mono)
        m = len(self.irs[0])
        size = 1 << int(np.ceil(np.log2(n + m)))
        spec = np.fft.rfft(mono, size)
        out = [np.fft.irfft(spec * np.fft.rfft(ir, size), size)[:n] for ir in self.irs]
        return np.vstack(out) * 0.9


def master(x, rms_db=-19.0, peak=0.89, tail=True, end=None, fade=0.0):
    """Clean up and level a stereo mix: no rumble, the same loudness for every
    sound, a soft limiter for peaks, and the silence at the end trimmed.
    end (seconds) cuts a long ring short with a fade of `fade` seconds."""
    x = fft_filter(x, highpass_curve(35, 2))
    if end is not None and x.shape[1] > int(end * RATE):
        x = release(x[:, : int(end * RATE)], fade)
    mono = np.abs(x).max(axis=0)
    active = mono > 0.03 * (mono.max() or 1)
    rms = np.sqrt(np.mean(x[:, active] ** 2)) if active.any() else 1
    x = x * (10 ** (rms_db / 20) / (rms or 1))
    x = limit(x, peak)
    if tail:
        level = np.abs(x).max(axis=0)
        idx = np.where(level > 10 ** (-62 / 20))[0]
        if len(idx):
            x = x[:, : min(x.shape[1], idx[-1] + int(0.05 * RATE))]
    x = release(x, 0.05)
    x[..., : 32] *= np.linspace(0, 1, 32)
    return x


def limit(x, ceiling):
    # A look-ahead limiter in blocks: gain falls fast before a peak and
    # recovers slowly, so loud moments are tamed without distortion.
    block = 128
    n = x.shape[1]
    pad_n = (-n) % block
    level = np.abs(np.pad(x, ((0, 0), (0, pad_n)))).max(axis=0).reshape(-1, block).max(axis=1)
    want = np.minimum(1, ceiling / np.maximum(level, 1e-9))
    want = np.minimum(want, np.concatenate([want[1:], want[-1:]]))  # look ahead one block
    g = np.empty_like(want)
    cur = 1.0
    for i, w in enumerate(want):
        cur = w if w < cur else cur + (w - cur) * 0.02
        g[i] = cur
    gain = np.interp(np.arange(n), np.arange(len(g)) * block + block / 2, g)
    y = x * gain
    return np.clip(y, -0.999, 0.999)


# ================================================================ harmony

SCALES = {
    "major": (0, 2, 4, 5, 7, 9, 11), "lydian": (0, 2, 4, 6, 7, 9, 11),
    "mixolydian": (0, 2, 4, 5, 7, 9, 10), "dorian": (0, 2, 3, 5, 7, 9, 10),
    "minor": (0, 2, 3, 5, 7, 8, 10), "pentatonic": (0, 2, 4, 7, 9),
}


class Key:
    def __init__(self, root, scale="major"):
        self.root = root
        self.steps = SCALES[scale]

    def note(self, degree, octave=0, accidental=0):
        # degree 1-based; degrees past the scale wrap into the next octave.
        k = len(self.steps)
        d = degree - 1
        return self.root + 12 * (octave + d // k) + self.steps[d % k] + accidental

    def chord(self, degree, size=3, spread=2):
        return [self.note(degree + spread * i) for i in range(size)]


def parse_degree(deg, key, octave):
    acc = 0
    while deg and deg[0] in "#b":
        acc += 1 if deg[0] == "#" else -1
        deg = deg[1:]
    up = deg.count("'") - deg.count(",")
    return key.note(int(deg.strip("',")), octave + up, acc)


def parse_line(text, key, octave=0, roll=0.0):
    """'5/1 6/.5 r/.5 1'/2 #4/1 3,/1 1+3+5/2' -> [(beat, midi, beats)].
    A degree may carry # or b, ' for an octave up and , for down; degrees
    joined by + sound together (rolled by `roll` beats, bottom first)."""
    out = []
    beat = 0.0
    for tok in text.split():
        deg, _, dur = tok.partition("/")
        dur = float(dur or 1)
        if deg != "r":
            for j, part in enumerate(deg.split("+")):
                out.append((beat + j * roll, parse_degree(part, key, octave), dur))
        beat += dur
    return out, beat


def voice_chord(notes, centre):
    # Move each note by octaves to sit close to the centre: smooth voice leading.
    out = []
    for n in notes:
        while n < centre - 6:
            n += 12
        while n > centre + 6:
            n -= 12
        out.append(n)
    return sorted(out)


# ============================================================ ringtones

def humanise(rng, amount=0.006):
    return float(rng.uniform(-amount, amount))


def ringtone(spec, room):
    """Render one ringtone from its spec (see RINGTONES)."""
    rng = np.random.default_rng(sum(map(ord, spec["id"])))
    key = Key(spec["key"], spec.get("scale", "major"))
    beat = 60.0 / spec["bpm"]
    meter = spec.get("meter", 4)
    prog = spec["chords"]  # degrees, one per bar (repeated over the sections)
    bars = spec["bars"]
    total = bars * meter * beat
    mix = Mix(total + 4.5)
    for layer in spec["layers"]:
        inst = INSTRUMENTS[layer["inst"]]
        first, last = layer.get("bars", (0, bars))
        gain = layer.get("gain", 0.5)
        pan = layer.get("pan", 0.0)
        wet = layer.get("wet", 0.25)
        width = layer.get("width", 0.0)
        swell = layer.get("swell", 0)  # bars over which the layer fades in

        def level(bar, base=gain):
            if swell and bar - first < swell:
                return base * (0.35 + 0.65 * (bar - first + 1) / swell)
            return base

        kind = layer["part"]
        for bar in range(first, last):
            start = bar * meter * beat
            degree = prog[bar % len(prog)]
            g = level(bar)
            if kind == "pad":
                notes = voice_chord(key.chord(degree, layer.get("size", 4)), layer.get("centre", 64))
                for m in notes:
                    mix.add(inst(midi(m), meter * beat * 0.98, 0.5, rng), start, pan, g / len(notes) * 2, wet, width)
            elif kind == "bass":
                for b, step, dur in layer.get("pattern", [(0, 0, meter)]):
                    m = key.note(degree, -2 + layer.get("octave", 0)) + step
                    mix.add(inst(midi(m), dur * beat * 0.9, 0.8, rng), start + b * beat + humanise(rng, 0.003), pan, g, wet * 0.3)
            elif kind == "arp":
                notes = voice_chord(key.chord(degree, layer.get("size", 4)), layer.get("centre", 72))
                order = layer.get("order", (0, 1, 2, 3, 2, 1, 0, 1))
                step = layer.get("step", 0.5)
                count = int(meter / step)
                for i in range(count):
                    if layer.get("skip") and i in layer["skip"]:
                        continue
                    m = notes[order[i % len(order)] % len(notes)] + 12 * (order[i % len(order)] // len(notes))
                    v = 0.55 + (0.2 if i % int(1 / step if step < 1 else 1) == 0 else 0) + humanise(rng, 0.06)
                    p = pan + layer.get("sway", 0) * np.sin(i * 0.9 + bar)
                    mix.add(inst(midi(m), step * beat, v, rng), start + i * step * beat + humanise(rng), p, g, wet, width)
            elif kind == "strum":
                notes = voice_chord(key.chord(degree, layer.get("size", 4)), layer.get("centre", 66))
                for hit in layer.get("hits", (0,)):
                    for j, m in enumerate(notes):
                        mix.add(inst(midi(m), beat, 0.6 + humanise(rng, 0.05), rng),
                                start + hit * beat + j * layer.get("roll", 0.025), pan + (j - 1.5) * 0.12, g / len(notes) * 2.2, wet, width)
            elif kind == "perc":
                for b, v in layer["pattern"]:
                    f = midi(layer.get("note", 72))
                    mix.add(inst(f, 0.1, v + humanise(rng, 0.08), rng), start + b * beat + humanise(rng, 0.004), pan, g, wet * 0.4)
            elif kind == "melody":
                lines = layer["lines"]
                text = lines[bar % len(lines)] if isinstance(lines, list) else lines
                if not text:
                    continue
                notes, _ = parse_line(text, key, layer.get("octave", 0))
                for b, m, dur in notes:
                    v = 0.62 + (0.15 if abs(b - round(b)) < 1e-6 else 0) + humanise(rng, 0.05)
                    mix.add(inst(midi(m), dur * beat, v, rng), start + b * beat + humanise(rng), pan, g, wet, width)
                    if layer.get("echo"):
                        # A soft dotted-eighth echo on the opposite side.
                        mix.add(inst(midi(m), dur * beat, v * 0.4, rng), start + (b + 0.75) * beat, -pan * 0.8 - 0.3, g * 0.45, wet)
    out = mix.render(room)
    # A ringtone starts softly and grows over its first bars: alarms rise
    # from the first repeat on, without waiting for the next one.
    n = out.shape[1]
    t = times(n)
    rise = spec.get("rise", 4.0)
    curve = 0.42 + 0.58 * np.clip(t / rise, 0, 1) ** 1.5
    return master(out * curve, rms_db=-19.5)


# ============================================================ the music
# Ringtones: 24, in six moods. Melodies are written as scale degrees per bar
# (see parse_line); chords are scale degrees, one per bar. All original.

def eighths(a=0.8, b=0.5):
    return [(i * 0.5, a if i % 2 == 0 else b) for i in range(8)]


def quarters(v=0.85):
    return [(i, v) for i in range(4)]


RINGTONES = [
    # ---------------------------------------------------------------- gentle
    {"id": "first-light", "name": "First Light", "mood": "gentle",
     "blurb": "A music box over warm keys, waking slowly.",
     "key": 63, "bpm": 76, "bars": 8, "chords": [1, 5, 6, 4, 1, 5, 4, 1], "rise": 8,
     "layers": [
         {"part": "pad", "inst": "air", "gain": 0.30, "centre": 63, "swell": 2, "wet": 0.45},
         {"part": "arp", "inst": "musicbox", "gain": 0.30, "centre": 79, "step": 0.5,
          "order": (0, 1, 2, 3, 2, 1, 2, 1), "pan": 0.25, "sway": 0.25, "swell": 2, "wet": 0.35},
         {"part": "melody", "inst": "epiano", "gain": 0.42, "bars": (2, 8), "pan": -0.15, "wet": 0.3, "octave": 1,
          "lines": ["", "", "6/1 5/1 3/1 2/1", "3/1 5/1 1'/1.5 7/.5",
                    "3/1 5/1 1'/1 3'/1", "2'/1.5 7/.5 5/2", "1'/1 6/.5 5/.5 4/1 6/1", "3/1 2/1 1/2"]},
         {"part": "bass", "inst": "sine", "gain": 0.30, "bars": (4, 8), "pattern": [(0, 0, 2), (2, 7, 2)]},
     ]},
    {"id": "sunroom", "name": "Sunroom", "mood": "gentle",
     "blurb": "Vibraphone and a flute in morning light.",
     "key": 65, "bpm": 84, "bars": 8, "chords": [1, 3, 4, 5, 1, 6, 2, 5],
     "layers": [
         {"part": "arp", "inst": "vibes", "gain": 0.30, "centre": 72, "step": 0.5,
          "order": (0, 2, 1, 3, 2, 1, 3, 2), "pan": -0.2, "sway": 0.2, "wet": 0.35, "swell": 2},
         {"part": "strum", "inst": "epiano", "gain": 0.24, "centre": 60, "hits": (0, 2.5), "wet": 0.3},
         {"part": "melody", "inst": "flute", "gain": 0.36, "bars": (2, 8), "pan": 0.18, "wet": 0.4, "octave": 1,
          "lines": ["", "", "1'/1.5 7/.5 6/1 4/1", "5/1.5 6/.5 7/2",
                    "1'/2 3'/1 2'/1", "1'/1 6/1 3/2", "4/1 6/1 2'/1 1'/1", "7/2 5/2"]},
         {"part": "bass", "inst": "sine", "gain": 0.26, "bars": (4, 8), "pattern": [(0, 0, 2), (2, 7, 2)]},
     ]},
    {"id": "meadow", "name": "Meadow", "mood": "gentle",
     "blurb": "A harp in three-four, with a soft flute.",
     "key": 62, "bpm": 80, "bars": 10, "meter": 3, "chords": [1, 4, 1, 5, 6, 4, 2, 5, 4, 1],
     "layers": [
         {"part": "arp", "inst": "harp", "gain": 0.40, "centre": 62, "step": 0.5,
          "order": (0, 1, 2, 3, 2, 1), "pan": -0.15, "wet": 0.35, "swell": 2},
         {"part": "pad", "inst": "air", "gain": 0.20, "centre": 62, "size": 3, "bars": (2, 10), "wet": 0.5},
         {"part": "melody", "inst": "flute", "gain": 0.34, "bars": (2, 10), "pan": 0.2, "wet": 0.4,
          "lines": ["", "", "3'/2 2'/.5 1'/.5", "7/1.5 6/.5 5/1", "6/1 1'/1 3'/1", "2'/2 r/1",
                    "4'/1 3'/.5 2'/.5 1'/1", "7/1 2'/1 5/1", "6/1.5 5/.5 4/1", "3/3"]},
     ]},
    {"id": "lantern", "name": "Lantern", "mood": "gentle",
     "blurb": "A celesta and a low chime glowing in the dark.",
     "key": 68, "bpm": 66, "bars": 6, "chords": [1, 4, 6, 5, 2, 5],
     "layers": [
         {"part": "pad", "inst": "pad", "gain": 0.30, "centre": 60, "swell": 1, "wet": 0.4},
         {"part": "arp", "inst": "celesta", "gain": 0.28, "centre": 80, "step": 0.5,
          "order": (0, 2, 1, 3, 2, 1, 3, 1), "sway": 0.3, "wet": 0.4},
         {"part": "melody", "inst": "chime", "gain": 0.34, "bars": (1, 6), "pan": -0.1, "wet": 0.45,
          "lines": ["", "1'/2 6/2", "3'/2 1'/2", "2'/2 7/2", "4'/1 3'/1 2'/2", "5/4"]},
     ]},
    # ---------------------------------------------------------------- bright
    {"id": "orchard", "name": "Orchard", "mood": "bright",
     "blurb": "A cheerful marimba with bass and shaker.",
     "key": 60, "bpm": 112, "bars": 12, "chords": [1, 5, 6, 3, 4, 1, 2, 5],
     "layers": [
         {"part": "melody", "inst": "marimba", "gain": 0.50, "pan": 0.1, "wet": 0.2, "octave": 1,
          "lines": ["1/.5 3/.5 5/.5 1'/.5 7/.5 5/.5 3/1", "2/.5 5/.5 7/.5 2'/.5 5'/.5 2'/.5 7/1",
                    "3/.5 6/.5 1'/.5 3'/.5 2'/.5 1'/.5 6/1", "5/.5 7/.5 3'/1 2'/.5 7/.5 5/1",
                    "4/.5 6/.5 1'/.5 4'/.5 3'/1 1'/1", "5/.5 1'/.5 3'/.5 5'/.5 3'/2",
                    "2'/.5 1'/.5 6/.5 4/.5 2/1 4/1", "5/1 7/.5 2'/.5 5'/2"]},
         {"part": "strum", "inst": "vibes", "gain": 0.16, "centre": 64, "hits": (0,), "wet": 0.4},
         {"part": "bass", "inst": "bass", "gain": 0.42, "bars": (2, 12),
          "pattern": [(0, 0, 1), (1.5, 0, 0.5), (2, 7, 1), (3, 12, 0.5), (3.5, 7, 0.5)]},
         {"part": "perc", "inst": "shaker", "gain": 0.24, "bars": (2, 12), "pattern": eighths()},
         {"part": "perc", "inst": "softkick", "gain": 0.45, "bars": (4, 12), "pattern": [(0, 0.9), (2, 0.8)]},
     ]},
    {"id": "kite", "name": "Kite", "mood": "bright",
     "blurb": "A glockenspiel tune riding over a harp.",
     "key": 67, "bpm": 120, "bars": 12, "chords": [1, 4, 1, 5, 6, 4, 2, 5],
     "layers": [
         {"part": "melody", "inst": "glock", "gain": 0.36, "pan": 0.15, "wet": 0.3,
          "lines": ["5/.5 1'/.5 2'/.5 3'/1.5 r/1", "4'/.5 3'/.5 1'/1 6/2", "5/.5 1'/.5 2'/.5 3'/1 5'/1.5",
                    "4'/.5 3'/.5 2'/1 r/2", "1'/.5 3'/.5 6'/1 5'/1 3'/1", "4'/.5 3'/.5 1'/1 4/1 6/1",
                    "2'/1 4'/1 6'/1 4'/1", "5'/1.5 4'/.5 2'/2"]},
         {"part": "arp", "inst": "harp", "gain": 0.30, "centre": 62, "step": 0.5,
          "order": (0, 1, 2, 1, 3, 1, 2, 1), "pan": -0.2, "wet": 0.3},
         {"part": "bass", "inst": "bass", "gain": 0.34, "bars": (2, 12), "pattern": [(0, 0, 2), (2, 0, 1), (3, 7, 1)]},
         {"part": "perc", "inst": "snap", "gain": 0.32, "bars": (4, 12), "pattern": [(1, 0.7), (3, 0.7)]},
     ]},
    {"id": "copper", "name": "Copper", "mood": "bright",
     "blurb": "A sunny steel drum with a skipping beat.",
     "key": 70, "bpm": 108, "bars": 12, "chords": [1, 4, 5, 4],
     "layers": [
         {"part": "melody", "inst": "steeldrum", "gain": 0.46, "pan": 0.12, "wet": 0.25,
          "lines": ["5/.75 5/.75 3/.5 1'/1 7/1", "6/.75 6/.75 4/.5 1'/1 6/1", "7/.75 7/.75 5/.5 2'/1.5 r/.5",
                    "1'/.5 7/.5 6/.5 5/.5 4/1 3/1", "3'/.75 2'/.75 1'/.5 5/1 3/1", "4'/.75 3'/.75 1'/.5 6/2",
                    "2'/.75 1'/.75 7/.5 5/1 2'/1", "1'/1 6/1 5/2"]},
         {"part": "arp", "inst": "marimba", "gain": 0.26, "centre": 58, "step": 0.5,
          "order": (0, 2, 1, 2, 0, 2, 1, 2), "pan": -0.25, "wet": 0.2},
         {"part": "bass", "inst": "bass", "gain": 0.40, "bars": (2, 12),
          "pattern": [(0, 0, 0.75), (0.75, 0, 0.75), (1.5, 7, 0.5), (2, 0, 0.75), (2.75, 7, 0.75), (3.5, 5, 0.5)]},
         {"part": "perc", "inst": "shaker", "gain": 0.22, "bars": (2, 12), "pattern": eighths()},
         {"part": "perc", "inst": "softkick", "gain": 0.40, "bars": (4, 12), "pattern": [(0, 0.8), (1.5, 0.5), (2, 0.8)]},
         {"part": "perc", "inst": "rim", "gain": 0.26, "bars": (4, 12), "pattern": [(1, 0.5), (3, 0.6)]},
     ]},
    {"id": "sparkler", "name": "Sparkler", "mood": "bright",
     "blurb": "Fast shining arpeggios and a glassy tune.",
     "key": 64, "scale": "lydian", "bpm": 124, "bars": 12, "chords": [1, 2, 1, 2, 6, 5, 4, 5],
     "layers": [
         {"part": "arp", "inst": "synthpluck", "gain": 0.26, "centre": 76, "step": 0.25,
          "order": (0, 1, 2, 3, 2, 1, 2, 3), "sway": 0.5, "width": 0.5, "wet": 0.3},
         {"part": "pad", "inst": "pad", "gain": 0.22, "centre": 64, "bars": (2, 12), "wet": 0.4},
         {"part": "melody", "inst": "crystal", "gain": 0.36, "bars": (2, 12), "octave": 1, "wet": 0.35, "echo": True, "pan": 0.2,
          "lines": ["5/2 4/1 3/1", "2/1 3/1 6/2", "1'/2 7/1 5/1", "6/1 4/1 2/2",
                    "3/1 5/1 1'/1 3'/1", "2'/2 7/2", "1'/1 6/1 4/1 6/1", "5/4"]},
         {"part": "perc", "inst": "softkick", "gain": 0.42, "bars": (4, 12), "pattern": [(0, 0.9), (1, 0.6), (2, 0.9), (3, 0.6)]},
         {"part": "perc", "inst": "tick", "gain": 0.22, "bars": (4, 12), "pattern": [(0.5, 0.5), (1.5, 0.5), (2.5, 0.5), (3.5, 0.5)]},
     ]},
    # --------------------------------------------------------------- playful
    {"id": "origami", "name": "Origami", "mood": "playful",
     "blurb": "Tiptoeing plucks and a hollow woodblock.",
     "key": 65, "bpm": 116, "bars": 12, "chords": [1, 6, 2, 5, 1, 6, 4, 5],
     "layers": [
         {"part": "melody", "inst": "koto", "gain": 0.44, "pan": 0.1, "wet": 0.2,
          "lines": ["1'/.5 r/.5 5/.5 r/.5 3/.5 5/.5 1'/1", "6/.5 r/.5 3/.5 r/.5 1/.5 3/.5 6/1",
                    "4/.5 6/.5 2'/.5 r/.5 1'/.5 6/.5 4/1", "5/.5 7/.5 2'/.5 5'/.5 4'/.5 2'/.5 7/1",
                    "3'/.5 r/.5 1'/.5 r/.5 5/.5 1'/.5 3'/1", "1'/.5 r/.5 6/.5 r/.5 3/.5 6/.5 1'/1",
                    "6/.5 1'/.5 4'/.5 r/.5 3'/.5 1'/.5 6/1", "5/.5 6/.5 7/.5 2'/.5 5'/2"]},
         {"part": "strum", "inst": "vibes", "gain": 0.14, "centre": 62, "hits": (0, 2), "wet": 0.35},
         {"part": "bass", "inst": "bass", "gain": 0.38, "bars": (2, 12), "pattern": [(0, 0, 0.5), (1, 7, 0.5), (2, 0, 0.5), (3, 7, 0.5)]},
         {"part": "perc", "inst": "woodblock", "note": 79, "gain": 0.28, "bars": (2, 12),
          "pattern": [(0, 0.7), (0.75, 0.4), (1.5, 0.6), (2, 0.7), (2.75, 0.4), (3.5, 0.6)]},
     ]},
    {"id": "firefly", "name": "Firefly", "mood": "playful",
     "blurb": "A music box with little drops of light.",
     "key": 69, "bpm": 100, "bars": 10, "chords": [1, 4, 1, 5, 6, 4, 1, 5, 4, 1],
     "layers": [
         {"part": "melody", "inst": "musicbox", "gain": 0.42, "octave": 1, "pan": 0.1, "wet": 0.35,
          "lines": ["1/.5 2/.5 3/.5 5/.5 6/1 5/1", "4/.5 5/.5 6/.5 1'/.5 6/2", "5/.5 3/.5 1/.5 3/.5 5/2",
                    "2/.5 3/.5 5/.5 7/.5 2'/1 7/1", "1'/1 6/.5 5/.5 3/1 5/1", "6/.5 1'/.5 2'/.5 1'/.5 6/2",
                    "5/.5 6/.5 5/.5 3/.5 1/1 3/1", "2/1 5/1 7/2", "6/1 4/1 2/1 4/1", "1/4"]},
         {"part": "perc", "inst": "drop", "note": 84, "gain": 0.24, "bars": (2, 10),
          "pattern": [(0.75, 0.5), (2.25, 0.4), (3.5, 0.45)]},
         {"part": "pad", "inst": "air", "gain": 0.22, "centre": 64, "wet": 0.45},
         {"part": "arp", "inst": "harp", "gain": 0.22, "centre": 57, "step": 1, "order": (0, 1, 2, 1), "pan": -0.3, "wet": 0.3},
     ]},
    {"id": "paper-boat", "name": "Paper Boat", "mood": "playful",
     "blurb": "A kalimba rocking over a low marimba.",
     "key": 62, "bpm": 96, "bars": 14, "meter": 3, "chords": [1, 5, 6, 4, 1, 2, 5],
     "layers": [
         {"part": "melody", "inst": "kalimba", "gain": 0.46, "octave": 1, "pan": 0.15, "wet": 0.3,
          "lines": ["3/.5 5/.5 1'/1 5/1", "2/.5 5/.5 7/1 5/1", "1/.5 3/.5 6/1 3/1", "4/.5 6/.5 1'/1.5 6/.5",
                    "5/.5 3/.5 1/1 3/1", "2/.5 4/.5 6/1 4/1", "5/1 7/1 2'/1"]},
         {"part": "arp", "inst": "marimba", "gain": 0.30, "centre": 50, "step": 0.5, "order": (0, 1, 2, 1, 2, 1), "pan": -0.2, "wet": 0.2},
         {"part": "perc", "inst": "shaker", "gain": 0.20, "bars": (3, 14), "pattern": [(0, 0.8), (1, 0.5), (2, 0.6), (2.5, 0.4)]},
     ]},
    {"id": "hopscotch", "name": "Hopscotch", "mood": "playful",
     "blurb": "A bouncing celesta and a skipping bass.",
     "key": 67, "scale": "mixolydian", "bpm": 128, "bars": 12, "chords": [1, 7, 4, 1],
     "layers": [
         {"part": "melody", "inst": "celesta", "gain": 0.40, "octave": 1, "pan": 0.1, "wet": 0.3,
          "lines": ["1/.5 1/.5 5/.5 5/.5 6/.5 5/.5 3/1", "7,/.5 7,/.5 4/.5 4/.5 5/.5 4/.5 2/1",
                    "6/.5 6/.5 1'/.5 1'/.5 2'/.5 1'/.5 6/1", "5/.5 3/.5 1/.5 3/.5 5/2"]},
         {"part": "bass", "inst": "bass", "gain": 0.34, "bars": (2, 12),
          "pattern": [(i * 0.5, (0, 12, 0, 12, 7, 12, 7, 12)[i], 0.45) for i in range(8)]},
         {"part": "perc", "inst": "woodblock", "note": 79, "gain": 0.26, "bars": (2, 12),
          "pattern": [(0.5, 0.5), (1.5, 0.6), (2.5, 0.5), (3.5, 0.6)]},
         {"part": "perc", "inst": "snap", "gain": 0.30, "bars": (4, 12), "pattern": [(1, 0.7), (3, 0.7)]},
         {"part": "perc", "inst": "softkick", "gain": 0.40, "bars": (4, 12), "pattern": [(0, 0.8), (2, 0.8)]},
     ]},
    # ---------------------------------------------------------------- dreamy
    {"id": "tidepool", "name": "Tidepool", "mood": "dreamy",
     "blurb": "Floating bells, falling drops and a warm haze.",
     "key": 61, "scale": "lydian", "bpm": 70, "bars": 7, "chords": [1, 2, 1, 2, 6, 4, 5], "rise": 6,
     "layers": [
         {"part": "pad", "inst": "pad", "gain": 0.34, "centre": 61, "wet": 0.5, "swell": 2},
         {"part": "melody", "inst": "bell", "gain": 0.36, "octave": 1, "wet": 0.5, "pan": 0.1,
          "lines": ["5/2 3/2", "2/3 r/1", "1'/2 7/1 5/1", "6/3 r/1", "3'/2 2'/2", "1'/2 6/2", "7/2 5/2"]},
         {"part": "perc", "inst": "drop", "note": 85, "gain": 0.20, "bars": (1, 7),
          "pattern": [(0.5, 0.4), (1.75, 0.3), (3.25, 0.35)]},
         {"part": "arp", "inst": "harp", "gain": 0.20, "centre": 68, "step": 0.5,
          "order": (0, 1, 2, 3, 2, 3, 1, 2), "sway": 0.4, "wet": 0.5},
     ]},
    {"id": "lagoon", "name": "Lagoon", "mood": "dreamy",
     "blurb": "Vibraphone ripples on a calm, open sea.",
     "key": 62, "scale": "dorian", "bpm": 80, "bars": 8, "chords": [1, 4, 1, 4, 3, 7, 4, 1],
     "layers": [
         {"part": "arp", "inst": "vibes", "gain": 0.30, "centre": 69, "step": 0.5,
          "order": (0, 1, 2, 3, 2, 1, 2, 3), "sway": 0.3, "width": 0.4, "wet": 0.4},
         {"part": "pad", "inst": "air", "gain": 0.22, "centre": 62, "wet": 0.5},
         {"part": "bass", "inst": "sine", "gain": 0.30, "bars": (2, 8), "pattern": [(0, 0, 3), (3, 7, 1)]},
         {"part": "melody", "inst": "flute", "gain": 0.34, "bars": (2, 8), "octave": 1, "wet": 0.45, "pan": -0.15,
          "lines": ["", "", "5/1.5 4/.5 3/2", "4/1 6/1 1'/2", "7/1.5 6/.5 5/2", "4/1 5/1 2/1 1/1",
                    "6/1 1'/1 2'/2", "1'/4"]},
     ]},
    {"id": "comet-tail", "name": "Comet Tail", "mood": "dreamy",
     "blurb": "Glassy arpeggios trailing over a deep chime.",
     "key": 66, "scale": "lydian", "bpm": 90, "bars": 9, "chords": [1, 2, 1, 2, 3, 6, 2, 5, 1],
     "layers": [
         {"part": "arp", "inst": "crystal", "gain": 0.26, "centre": 78, "step": 0.5,
          "order": (0, 2, 1, 3, 2, 1, 3, 2), "width": 0.5, "sway": 0.4, "wet": 0.45},
         {"part": "pad", "inst": "pad", "gain": 0.30, "centre": 64, "wet": 0.45, "swell": 2},
         {"part": "melody", "inst": "chime", "gain": 0.34, "bars": (1, 9), "wet": 0.5,
          "lines": ["", "2'/4", "3'/2 5/2", "2'/4", "3'/2 5/2", "6/4", "2'/2 7/2", "5/4", "1'/4"]},
     ]},
    {"id": "velvet", "name": "Velvet", "mood": "dreamy",
     "blurb": "Smooth seventh chords on electric piano.",
     "key": 58, "bpm": 78, "bars": 8, "chords": [1, 6, 2, 5, 3, 6, 2, 5],
     "layers": [
         {"part": "strum", "inst": "epiano", "gain": 0.34, "centre": 62, "size": 4, "hits": (0, 1.5, 3), "roll": 0.015, "wet": 0.3},
         {"part": "pad", "inst": "air", "gain": 0.15, "centre": 58, "wet": 0.45},
         {"part": "bass", "inst": "bass", "gain": 0.34, "pattern": [(0, 0, 2), (2, 7, 1), (3, 5, 1)]},
         {"part": "melody", "inst": "vibes", "gain": 0.34, "bars": (2, 8), "octave": 1, "pan": 0.2, "wet": 0.4,
          "lines": ["", "", "4/1.5 3/.5 2/2", "2/1 4/1 6/1 5/1", "5/2 3/2", "1'/1.5 7/.5 6/2",
                    "4/1 6/1 1'/1 2'/1", "7/2 5/2"]},
     ]},
    # ---------------------------------------------------------------- groove
    {"id": "driftwood", "name": "Driftwood", "mood": "groove",
     "blurb": "A laid-back marimba groove.",
     "key": 57, "scale": "dorian", "bpm": 92, "bars": 9, "chords": [1, 4, 1, 4, 3, 4, 7, 1, 1],
     "layers": [
         {"part": "melody", "inst": "marimba", "gain": 0.46, "octave": 1, "pan": 0.12, "wet": 0.22,
          "lines": ["1/.75 3/.25 5/1 7/1 5/1", "6/.75 4/.25 2/1 4/1 6/1",
                    "1'/.75 7/.25 5/1 7/1 5/1", "4/1 6/.5 1'/.5 2'/1 r/1"]},
         {"part": "bass", "inst": "bass", "gain": 0.42, "bars": (1, 9),
          "pattern": [(0, 0, 0.75), (0.75, 0, 0.25), (1.5, 7, 0.5), (2, 10, 0.5), (2.5, 7, 0.5), (3, 0, 1)]},
         {"part": "perc", "inst": "softkick", "gain": 0.46, "bars": (2, 9), "pattern": [(0, 0.9), (1.75, 0.5), (2.5, 0.8)]},
         {"part": "perc", "inst": "rim", "gain": 0.30, "bars": (2, 9), "pattern": [(1, 0.6), (3, 0.6)]},
         {"part": "perc", "inst": "shaker", "gain": 0.18, "bars": (2, 9),
          "pattern": [(0, 0.8), (0.66, 0.5), (1, 0.8), (1.66, 0.5), (2, 0.8), (2.66, 0.5), (3, 0.8), (3.66, 0.5)]},
     ]},
    {"id": "clockwork", "name": "Clockwork", "mood": "groove",
     "blurb": "Ticking plucks and a ringing bell.",
     "key": 64, "scale": "minor", "bpm": 118, "bars": 12, "chords": [1, 6, 3, 7],
     "layers": [
         {"part": "arp", "inst": "synthpluck", "gain": 0.26, "centre": 64, "step": 0.25,
          "order": (0, 1, 2, 1, 3, 1, 2, 1), "sway": 0.3, "wet": 0.25},
         {"part": "perc", "inst": "tick", "gain": 0.22, "pattern": eighths(0.7, 0.4)},
         {"part": "perc", "inst": "softkick", "gain": 0.44, "bars": (4, 12), "pattern": [(0, 0.9), (2, 0.9)]},
         {"part": "bass", "inst": "bass", "gain": 0.40, "bars": (2, 12), "pattern": [(0, 0, 1), (1.5, 0, 0.5), (2, 0, 1), (3.5, 0, 0.5)]},
         {"part": "melody", "inst": "bell", "gain": 0.34, "bars": (4, 12), "octave": 1, "wet": 0.4,
          "lines": ["5/2 3/2", "3/2 1/2", "5/2 7/2", "2'/4"]},
     ]},
    {"id": "saltwater", "name": "Saltwater", "mood": "groove",
     "blurb": "Off-beat keys and a rolling bass.",
     "key": 65, "bpm": 84, "bars": 8, "chords": [1, 6, 4, 5],
     "layers": [
         {"part": "strum", "inst": "epiano", "gain": 0.26, "centre": 64, "size": 3, "hits": (0.5, 1.5, 2.5, 3.5), "roll": 0.008, "wet": 0.25},
         {"part": "bass", "inst": "bass", "gain": 0.44,
          "pattern": [(0, 0, 1.5), (1.75, 7, 0.25), (2, 0, 1), (3, 5, 0.5), (3.5, 7, 0.5)]},
         {"part": "perc", "inst": "rim", "gain": 0.30, "bars": (2, 8), "pattern": [(1, 0.5), (3, 0.7)]},
         {"part": "perc", "inst": "softkick", "gain": 0.40, "bars": (2, 8), "pattern": [(0, 0.8), (2, 0.6)]},
         {"part": "melody", "inst": "vibes", "gain": 0.36, "bars": (2, 8), "octave": 1, "pan": 0.18, "wet": 0.35,
          "lines": ["3/1 5/1 6/.5 5/1.5", "3/1 6/1 1'/.5 6/1.5", "5/1 1'/1 2'/.5 1'/1.5", "7/1 5/1 2/2"]},
     ]},
    {"id": "skyline", "name": "Skyline", "mood": "groove",
     "blurb": "Night-time soul chords with a flute on top.",
     "key": 60, "bpm": 88, "bars": 8, "chords": [4, 3, 6, 1, 4, 3, 2, 5],
     "layers": [
         {"part": "strum", "inst": "epiano", "gain": 0.30, "centre": 62, "size": 4, "hits": (0, 2.5), "roll": 0.012, "wet": 0.3},
         {"part": "bass", "inst": "bass", "gain": 0.40, "pattern": [(0, 0, 1.5), (2, 0, 0.5), (2.5, 7, 1), (3.5, 12, 0.5)]},
         {"part": "perc", "inst": "softkick", "gain": 0.44, "bars": (1, 8), "pattern": [(0, 0.9), (2.25, 0.6)]},
         {"part": "perc", "inst": "snap", "gain": 0.30, "bars": (1, 8), "pattern": [(1, 0.6), (3, 0.6)]},
         {"part": "perc", "inst": "shaker", "gain": 0.16, "bars": (2, 8), "pattern": eighths(0.6, 0.4)},
         {"part": "melody", "inst": "flute", "gain": 0.34, "bars": (2, 8), "octave": 1, "pan": -0.15, "wet": 0.4,
          "lines": ["5/1 6/1 1'/2", "7/1 5/1 3/2", "6/1 1'/1 3'/1 2'/1", "2'/2 r/2"]},
     ]},
    # ------------------------------------------------------------------ bold
    {"id": "ember", "name": "Ember", "mood": "bold",
     "blurb": "Driving plucks and bell stabs for deep sleepers.",
     "key": 62, "scale": "minor", "bpm": 132, "bars": 12, "chords": [1, 6, 3, 7], "rise": 3,
     "layers": [
         {"part": "arp", "inst": "synthpluck", "gain": 0.30, "centre": 74, "step": 0.25,
          "order": (0, 2, 1, 3, 0, 2, 1, 3), "width": 0.4, "wet": 0.25},
         {"part": "bass", "inst": "bass", "gain": 0.40, "pattern": [(i * 0.5, 0 if i % 2 == 0 else 12, 0.45) for i in range(8)]},
         {"part": "perc", "inst": "softkick", "gain": 0.50, "bars": (2, 12), "pattern": quarters()},
         {"part": "perc", "inst": "tick", "gain": 0.20, "bars": (2, 12), "pattern": [(0.5, 0.5), (1.5, 0.5), (2.5, 0.5), (3.5, 0.5)]},
         {"part": "melody", "inst": "bell", "gain": 0.36, "bars": (4, 12), "octave": 1, "wet": 0.35,
          "lines": ["1'/1 r/.5 1'/.5 5/2", "6/1 r/.5 6/.5 3/2", "5/1 r/.5 5/.5 2'/2", "7/1 r/.5 7/.5 5/2"]},
     ]},
    {"id": "momentum", "name": "Momentum", "mood": "bold",
     "blurb": "Rushing marimba runs that build and build.",
     "key": 64, "bpm": 140, "bars": 14, "chords": [1, 5, 6, 4], "rise": 3,
     "layers": [
         {"part": "arp", "inst": "marimba", "gain": 0.32, "centre": 70, "step": 0.25,
          "order": (0, 1, 2, 3, 4, 3, 2, 1), "sway": 0.3, "wet": 0.2},
         {"part": "bass", "inst": "bass", "gain": 0.40,
          "pattern": [(0, 0, 0.5), (0.75, 0, 0.25), (1, 7, 0.5), (2, 0, 0.5), (2.75, 0, 0.25), (3, 12, 0.5)]},
         {"part": "perc", "inst": "softkick", "gain": 0.48, "bars": (2, 14), "pattern": quarters()},
         {"part": "perc", "inst": "snap", "gain": 0.30, "bars": (4, 14), "pattern": [(1, 0.6), (3, 0.6)]},
         {"part": "melody", "inst": "crystal", "gain": 0.34, "bars": (6, 14), "octave": 1, "wet": 0.35,
          "lines": ["3'/2 2'/2", "2'/2 7/2", "1'/2 3'/2", "1'/4"]},
     ]},
    {"id": "quartz", "name": "Quartz", "mood": "bold",
     "blurb": "Bright pulses of glockenspiel and bell.",
     "key": 69, "bpm": 120, "bars": 12, "chords": [1, 4, 6, 5], "rise": 3,
     "layers": [
         {"part": "arp", "inst": "glock", "gain": 0.26, "centre": 81, "step": 0.25, "order": (0, 1, 2, 1, 0, 1, 2, 1), "wet": 0.3},
         {"part": "pad", "inst": "pad", "gain": 0.22, "centre": 64, "wet": 0.4},
         {"part": "melody", "inst": "bell", "gain": 0.36, "bars": (4, 12), "wet": 0.4,
          "lines": ["1'/2 5/2", "6/2 4/2", "1'/2 3'/2", "2'/2 5/2"]},
         {"part": "perc", "inst": "softkick", "gain": 0.44, "bars": (4, 12), "pattern": [(0, 0.8), (2, 0.8)]},
     ]},
    {"id": "zephyr", "name": "Zephyr", "mood": "bold",
     "blurb": "Racing plucks under a soaring flute.",
     "key": 67, "bpm": 136, "bars": 14, "chords": [1, 6, 2, 5], "rise": 3,
     "layers": [
         {"part": "arp", "inst": "koto", "gain": 0.28, "centre": 67, "step": 0.25,
          "order": (0, 1, 2, 3, 4, 5, 4, 3, 2, 1, 2, 3, 4, 5, 4, 3), "sway": 0.3, "wet": 0.25},
         {"part": "bass", "inst": "bass", "gain": 0.40, "pattern": [(0, 0, 0.5), (1, 7, 0.5), (2, 0, 0.5), (2.5, 12, 0.5), (3, 7, 0.5)]},
         {"part": "perc", "inst": "softkick", "gain": 0.46, "bars": (2, 14), "pattern": quarters()},
         {"part": "perc", "inst": "shaker", "gain": 0.20, "bars": (2, 14), "pattern": eighths()},
         {"part": "melody", "inst": "flute", "gain": 0.36, "bars": (4, 14), "octave": 1, "pan": 0.15, "wet": 0.35,
          "lines": ["5/1 6/1 7/1 1'/1", "2'/2 1'/2", "7/1 6/1 4/1 2/1", "5/4"]},
     ]},
]

DEFAULT_RINGTONE = "first-light"
MOODS = [("gentle", "Gentle"), ("bright", "Bright"), ("playful", "Playful"),
         ("dreamy", "Dreamy"), ("groove", "Groove"), ("bold", "Bold")]


# ================================================================ packs
# 24 more packs in six families. Every pack plays each event's gesture (its
# shape: up for good news, down for goodbyes, repeated for urgency) in its
# own key, scale, instrument and style, so each pack has its own melodies.

# Scale degrees (8 is the octave); a tuple sounds together.
GESTURES = {
    "notification": [5, 8],
    "message": [3, 5],
    "reminder": [1, 3, 5, 8],
    "alarm": [1, 5, 3, 8, None, 1, 5, 3, 8],
    "timer": [5, 5, 5, 8],
    "done": [1, 3, 5, 8, 10],
    "charger-on": [1, 5, 8],
    "charger-off": [8, 5],
    "battery-low": [6, 4, 2],
    "volume": [8],
    "screenshot": [10, 12],
    "lock": [5, 1],
    "unlock": [1, 5],
    "device-added": [3, 5, 8],
    "device-removed": [8, 5, 3],
    "click": [8],
    "error": [4, 3, 2],
}

# step: seconds between notes; hold: how long each note is held; roll: a
# chord's spread; grace: a quick note a step above first; echo: a soft
# repeat; double: an octave below each note; fill: passing notes between.
STYLES = {
    "rise": {"step": 0.09, "hold": 0.25},
    "chord": {"step": 0.13, "hold": 0.5, "stack": True},
    "pairs": {"step": 0.12, "hold": 0.3, "double": True},
    "echo": {"step": 0.11, "hold": 0.3, "echo": 0.19},
    "sparkle": {"step": 0.1, "hold": 0.25, "grace": True},
    "legato": {"step": 0.16, "hold": 0.6},
    "cascade": {"step": 0.055, "hold": 0.2, "fill": True},
}

NEW_PACKS = [
    # id, name, family, blurb, instrument, (layer instrument, octave, gain) or None, key, scale, style
    ("acorn", "Acorn", "mallets", "Round marimba taps.", "marimba", None, 72, "major", "rise"),
    ("timber", "Timber", "mallets", "Hollow wood with a marimba underneath.", "woodblock", ("marimba", -1, 0.6), 76, "major", "pairs"),
    ("lilac", "Lilac", "mallets", "A soft vibraphone shimmer.", "vibes", None, 69, "lydian", "legato"),
    ("tropic", "Tropic", "mallets", "A sunny steel drum.", "steeldrum", None, 70, "mixolydian", "echo"),
    ("felt", "Felt", "keys", "Warm electric piano chords.", "epiano", None, 64, "major", "chord"),
    ("parlor", "Parlor", "keys", "A tiny celesta, bright and polite.", "celesta", None, 76, "major", "sparkle"),
    ("lullaby", "Lullaby", "keys", "A wind-up music box.", "musicbox", None, 79, "major", "cascade"),
    ("nocturne", "Nocturne", "keys", "Electric piano at night, with a soft haze.", "epiano", ("air", 0, 0.5), 62, "dorian", "legato"),
    ("belfry", "Belfry", "chimes", "Big bells ringing out.", "bell", None, 60, "major", "legato"),
    ("windchime", "Wind Chime", "chimes", "Tubes swaying in the breeze.", "chime", None, 72, "pentatonic", "sparkle"),
    ("halo", "Halo", "chimes", "Glass chords over a breath of air.", "crystal", ("air", -1, 0.5), 74, "lydian", "chord"),
    ("prism", "Prism", "chimes", "Bright glockenspiel runs.", "glock", ("crystal", 0, 0.35), 79, "major", "cascade"),
    ("lyre", "Lyre", "strings", "A harp rippling upwards.", "harp", None, 67, "major", "rise"),
    ("sakura", "Sakura", "strings", "A koto with a gentle echo.", "koto", None, 69, "pentatonic", "echo"),
    ("mbira", "Mbira", "strings", "Thumb piano in pairs.", "kalimba", None, 72, "mixolydian", "pairs"),
    ("willow", "Willow", "strings", "A harp and a flute together.", "harp", ("flute", 1, 0.45), 65, "major", "legato"),
    ("reed", "Reed", "airy", "A breathy flute.", "flute", None, 74, "major", "legato"),
    ("mist", "Mist", "airy", "Soft choir-like chords.", "air", None, 64, "lydian", "chord"),
    ("cumulus", "Cumulus", "airy", "A warm cloud of a pad with a bell on top.", "pad", ("bell", 1, 0.5), 60, "major", "chord"),
    ("dewdrop", "Dewdrop", "airy", "Water drops, rising.", "drop", None, 79, "pentatonic", "rise"),
    ("pixel", "Pixel", "digital", "Clean little beeps.", "sine", None, 84, "major", "rise"),
    ("neon", "Neon", "digital", "Synth plucks with an echo.", "synthpluck", None, 72, "minor", "echo"),
    ("byte", "Byte", "digital", "Pure tones in octaves.", "sine", None, 76, "pentatonic", "pairs"),
    ("orbit", "Orbit", "digital", "Glassy synth sparkles.", "synthpluck", ("crystal", 1, 0.4), 67, "lydian", "sparkle"),
]

FAMILIES = [("classic", "Classic"), ("mallets", "Mallets"), ("keys", "Keys"), ("chimes", "Chimes"),
            ("strings", "Strings"), ("airy", "Airy"), ("digital", "Digital")]


def pack_notes(sound, key, style):
    """The notes of one pack sound: [(seconds, midi, hold, velocity)]."""
    st = STYLES[style]
    gesture = GESTURES[sound]
    step = st["step"]
    hold = st["hold"]
    if sound in ("click", "volume"):
        m = pack_pitch(key, 8)
        return [(0, m - fit(m), 0.06, 0.6)]
    shift = 0
    if sound in ("error", "battery-low"):
        shift = -7  # lower and darker
    degrees = [g if g is None else g + shift for g in gesture]
    if st.get("fill"):
        filled = []
        for a, b in zip(degrees, degrees[1:] + [None]):
            filled.append(a)
            if a is not None and b is not None and abs(b - a) > 1:
                direction = 1 if b > a else -1
                filled.extend(range(a + direction, b, direction))
        degrees = filled
    out = []
    t = 0.0
    last = len([d for d in degrees if d is not None])
    k = 0
    for d in degrees:
        if d is None:
            t += step * 3
            continue
        k += 1
        m = pack_pitch(key, d)
        final = k == last
        v = 0.62 + 0.18 * (k / last) + (0.06 if final else 0)
        length = hold * (2.2 if final else 1)
        if st.get("stack"):
            # Each new note joins the ones before: a chord blooms.
            out.append((t, m, length + (last - k) * step, v))
        else:
            out.append((t, m, length, v))
        if st.get("grace"):
            out.append((t - 0.035, pack_pitch(key, d + 1), 0.08, v * 0.5))
        if st.get("double"):
            out.append((t + 0.01, m - 12, length, v * 0.55))
        if st.get("echo") and final:
            out.append((t + st["echo"], m, length, v * 0.35))
            out.append((t + st["echo"] * 2, m, length, v * 0.15))
        t += step
    # The whole sound moves down by octaves until its top note fits.
    drop = fit(max(m for _, m, _, _ in out))
    return [(t, m - drop, h, v) for t, m, h, v in out]


# Gestures count steps of a seven-note scale. In a pack with another scale
# (pentatonic) the pitch moves to that scale's nearest note, so every pack
# spans the same range; nothing goes above C7 (2.1 kHz) or it turns shrill.
SEVEN = Key(0, "major")
HIGHEST = 96


def pack_pitch(key, degree):
    target = key.root + SEVEN.note(degree)
    lo = key.root - 24
    pool = [key.note(d) for d in range(1, 40) if lo <= key.note(d) <= target + 6]
    pool += [key.note(d, -2) for d in range(1, 20)]
    return min(pool, key=lambda p: (abs(p - target), p))


def fit(m):
    # Octaves to drop so that m is no higher than HIGHEST.
    return 12 * max(0, -(-(m - HIGHEST) // 12))


def pack_sound(spec, sound, room):
    pid, _, _, _, inst, layer, root, scale, style = spec
    rng = np.random.default_rng(sum(map(ord, pid + "/" + sound)))
    key = Key(root, scale)
    notes = pack_notes(sound, key, style)
    start = min(t for t, *_ in notes)
    end = max(t for t, *_ in notes)
    mix = Mix(end - start + 6)
    dry = sound in ("click", "volume")
    for t, m, hold, v in notes:
        at = t - start
        pan = 0.18 * np.sin(m * 0.7)
        mix.add(INSTRUMENTS[inst](midi(m), hold, v, rng), at, pan, 0.6, 0.0 if dry else 0.22, 0.2)
        if layer and not dry:
            linst, oct_, g = layer
            mix.add(INSTRUMENTS[linst](midi(m + 12 * oct_), hold, v, rng), at, -pan, 0.6 * g, 0.3, 0.3)
    # A short sound lets its last note ring for a moment, then fades.
    last = max(t - start + hold for t, _, hold, _ in notes)
    return master(mix.render(room), rms_db=-18.5, end=last + (0.25 if dry else 0.9), fade=0.15 if dry else 0.6)


# ================================================================ alerts
# 60 single sounds in six groups: id, name, group, instrument, key, scale,
# tempo (bpm), line (see parse_line).

ALERTS = [
    ("glint", "Glint", "chimes", "crystal", 84, "major", 150, "5/.5 1'/1.5"),
    ("lumen", "Lumen", "chimes", "glock", 79, "major", 140, "1/.5 3/.5 5/.5 1'/1.5"),
    ("steeple", "Steeple", "chimes", "bell", 67, "major", 90, "5/1 1'/2"),
    ("vesper", "Vesper", "chimes", "chime", 64, "major", 80, "3/1 1/2"),
    ("spire", "Spire", "chimes", "crystal", 76, "lydian", 170, "1/.25 2/.25 3/.25 4/.25 5/1"),
    ("gleam", "Gleam", "chimes", "glock", 84, "pentatonic", 180, "1/.25 3/.25 5/.25 1'/1"),
    ("carillon", "Carillon", "chimes", "bell", 72, "major", 130, "1'/.5 5/.5 3/.5 1/1.5"),
    ("aurum", "Aurum", "chimes", "chime", 69, "major", 110, "1/.5 5/.5 3'/2"),
    ("solstice", "Solstice", "chimes", "crystal", 72, "major", 120, "1+5/.5 3'+5'/2"),
    ("tinsel", "Tinsel", "chimes", "glock", 88, "major", 200, "5/.25 3/.25 5/.25 1'/1"),
    ("knock", "Knock", "mallets", "woodblock", 79, "major", 200, "1/.5 1/1"),
    ("tumble", "Tumble", "mallets", "marimba", 72, "major", 200, "5/.25 3/.25 2/.25 1/1"),
    ("hopper", "Hopper", "mallets", "marimba", 67, "major", 180, "1/.5 5/.5 1'/1"),
    ("cascade", "Cascade", "mallets", "marimba", 76, "major", 220, "1'/.25 6/.25 5/.25 3/.25 2/.25 1/1"),
    ("amber", "Amber", "mallets", "vibes", 69, "major", 110, "3/1 5/2"),
    ("shoal", "Shoal", "mallets", "steeldrum", 70, "major", 160, "1/.5 3/.5 5/1.5"),
    ("tapper", "Tapper", "mallets", "woodblock", 84, "major", 240, "1/.25 1/.25 5/.75"),
    ("mallow", "Mallow", "mallets", "vibes", 65, "lydian", 100, "1+5/1 4'/2"),
    ("cocoa", "Cocoa", "mallets", "marimba", 60, "dorian", 150, "1/.5 3/.5 4/.5 5/1.5"),
    ("rattan", "Rattan", "mallets", "steeldrum", 74, "mixolydian", 190, "5/.25 7/.25 1'/1"),
    ("velour", "Velour", "keys", "epiano", 64, "major", 100, "1+3+5+7/2"),
    ("foyer", "Foyer", "keys", "celesta", 76, "major", 160, "3/.5 5/.5 1'/1.5"),
    ("reverie", "Reverie", "keys", "musicbox", 79, "major", 120, "5/.5 3/.5 1/.5 2/1.5"),
    ("salon", "Salon", "keys", "epiano", 60, "major", 110, "5/.5 6/.5 1'+3'/2"),
    ("hush", "Hush", "keys", "epiano", 57, "minor", 80, "3/1 1/2"),
    ("windup", "Wind-up", "keys", "musicbox", 84, "major", 170, "1/.25 2/.25 3/.25 5/.25 1'/1"),
    ("gala", "Gala", "keys", "celesta", 72, "major", 190, "1/.25 3/.25 5/.25 1'/.25 3'/1"),
    ("etude", "Etude", "keys", "epiano", 67, "major", 140, "1/.5 3/.5 2/.5 5/1.5"),
    ("lounge", "Lounge", "keys", "epiano", 62, "dorian", 100, "1+3+7/1 4+6+1'/2"),
    ("postcard", "Postcard", "keys", "celesta", 81, "major", 150, "5/.5 1'/1.5"),
    ("lyric", "Lyric", "plucks", "harp", 67, "major", 150, "1/.25 3/.25 5/.25 1'/.25 3'/1.5"),
    ("petal", "Petal", "plucks", "koto", 69, "pentatonic", 140, "5/.5 3/.5 2/1.5"),
    ("tine", "Tine", "plucks", "kalimba", 72, "major", 160, "1/.5 5/.5 3'/1.5"),
    ("bramble", "Bramble", "plucks", "harp", 60, "major", 100, "1+3+5+1'/2"),
    ("zither", "Zither", "plucks", "koto", 62, "dorian", 170, "1/.25 2/.25 3/.25 5/1"),
    ("thimble", "Thimble", "plucks", "kalimba", 79, "pentatonic", 200, "1/.25 3/.25 5/1"),
    ("quill", "Quill", "plucks", "harp", 74, "major", 130, "5/.5 1'/1.5"),
    ("fable", "Fable", "plucks", "koto", 64, "minor", 120, "5/.5 3/.5 1/1.5"),
    ("lute", "Lute", "plucks", "harp", 62, "mixolydian", 140, "1/.5 7,/.5 1/1.5"),
    ("sprig", "Sprig", "plucks", "kalimba", 67, "major", 180, "3/.25 5/.25 1'/.25 5/1"),
    ("drift", "Drift", "soft", "air", 60, "major", 70, "1+3+5/2"),
    ("breath", "Breath", "soft", "flute", 72, "major", 100, "5/.5 3/1.5"),
    ("dew", "Dew", "soft", "drop", 84, "major", 200, "1/.5 5/1"),
    ("plume", "Plume", "soft", "flute", 67, "lydian", 110, "1/.5 4/.5 5/1.5"),
    ("feather", "Feather", "soft", "sine", 79, "major", 150, "5/.5 1'/1"),
    ("murmur", "Murmur", "soft", "air", 57, "minor", 80, "1+3+5/2"),
    ("wavelet", "Wavelet", "soft", "drop", 76, "pentatonic", 220, "1/.25 2/.25 3/.25 5/1"),
    ("lull", "Lull", "soft", "sine", 72, "major", 90, "3/1 1/1.5"),
    ("mellow", "Mellow", "soft", "vibes", 60, "major", 90, "1+5/2"),
    ("nimbus", "Nimbus", "soft", "pad", 64, "major", 70, "1+3+5/2"),
    ("blip", "Blip", "digital", "sine", 84, "major", 260, "1/.25 5/.75"),
    ("glyph", "Glyph", "digital", "synthpluck", 76, "major", 220, "1/.25 3/.25 5/.25 1'/1"),
    ("relay", "Relay", "digital", "synthpluck", 72, "mixolydian", 200, "5/.5 1'/.5 5/1"),
    ("beam", "Beam", "digital", "sine", 88, "major", 300, "1/.25 1/.25 1/.75"),
    ("vector", "Vector", "digital", "synthpluck", 64, "minor", 180, "1/.25 5/.25 1'/.25 3'/1"),
    ("arcade", "Arcade", "digital", "sine", 72, "major", 320, "1/.25 3/.25 5/.25 1'/.25 5/.25 1'/1"),
    ("holo", "Holo", "digital", "crystal", 79, "lydian", 200, "1/.25 4/.25 5/1"),
    ("uplink", "Uplink", "digital", "synthpluck", 67, "major", 240, "1/.25 2/.25 3/.25 5/.25 1'/1"),
    ("downlink", "Downlink", "digital", "synthpluck", 79, "major", 240, "1'/.25 5/.25 3/.25 2/.25 1/1"),
    ("notch", "Notch", "digital", "sine", 91, "major", 300, "1/.25 5,/.75"),
]

ALERT_GROUPS = [("chimes", "Chimes"), ("mallets", "Mallets"), ("keys", "Keys"),
                ("plucks", "Plucks"), ("soft", "Soft"), ("digital", "Digital")]


def alert_sound(spec, room):
    aid, _, _, inst, root, scale, bpm, line = spec
    rng = np.random.default_rng(sum(map(ord, "alert/" + aid)))
    key = Key(root, scale)
    beat = 60.0 / bpm
    notes, total = parse_line(line, key, roll=0.03)
    mix = Mix(total * beat + 6)
    count = len(notes)
    for i, (b, m, dur) in enumerate(notes):
        v = 0.65 + 0.25 * (i + 1) / count
        pan = 0.2 * np.sin(m * 0.9)
        mix.add(INSTRUMENTS[inst](midi(m), dur * beat, v, rng), b * beat, pan, 0.6, 0.24, 0.25)
    last = max(b + dur for b, _, dur in notes) * beat
    return master(mix.render(room), rms_db=-18.5, end=last + 1.0, fade=0.65)


# ================================================================ output

def write_wav(path, x):
    data = (np.clip(x.T, -1, 1) * 32767).astype("<i2").tobytes()
    with wave.open(str(path), "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)


def encode(wav, ogg, quality):
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", str(wav), "-ac", "2", "-ar", str(RATE),
                    "-c:a", "libvorbis", "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact",
                    "-flags:a", "+bitexact", str(ogg)], check=True)


def main():
    args = sys.argv[1:]
    only = None
    keep_wav = "--wav" in args
    if "--only" in args:
        only = args[args.index("--only") + 1]
    rest = [a for i, a in enumerate(args) if not a.startswith("--") and (i == 0 or args[i - 1] != "--only")]
    out = Path(rest[0]) if rest else ROOT / "assets" / "sounds"
    if not shutil.which("ffmpeg"):
        sys.exit("ffmpeg is needed to encode the sounds")
    out.mkdir(parents=True, exist_ok=True)
    index_path = out / "index.json"
    index = json.loads(index_path.read_text()) if index_path.exists() else {"packs": []}
    hall = Room(seconds=1.9, predelay=0.02, damping=5000, seed=11)
    small = Room(seconds=1.1, predelay=0.012, damping=6000, seed=5)
    with tempfile.TemporaryDirectory() as tmp:
        tmp = Path(tmp)

        def save(x, rel, quality):
            target = out / rel
            target.parent.mkdir(parents=True, exist_ok=True)
            wav = (target.with_suffix(".wav") if keep_wav else tmp / (rel.replace("/", "-") + ".wav"))
            write_wav(wav, x)
            encode(wav, target, quality)
            return round(x.shape[1] / RATE, 2)

        if only in (None, "ring"):
            rings = []
            for spec in RINGTONES:
                seconds = save(ringtone(spec, hall), f"ringtones/{spec['id']}.ogg", 1)
                rings.append({"id": spec["id"], "name": spec["name"], "mood": spec["mood"], "seconds": seconds})
                print("ringtone", spec["id"], seconds, flush=True)
            index["ringtones"] = rings
        if only in (None, "packs"):
            old = [p for p in index.get("packs", []) if p["id"] not in {s[0] for s in NEW_PACKS}]
            packs = []
            for spec in NEW_PACKS:
                sounds = []
                for sound in sorted(GESTURES):
                    seconds = save(pack_sound(spec, sound, small), f"{spec[0]}/{sound}.ogg", 0)
                    sounds.append({"id": sound, "seconds": seconds})
                packs.append({"id": spec[0], "name": spec[1], "sounds": sounds})
                print("pack", spec[0], flush=True)
            index["packs"] = old + packs
        if only in (None, "alerts"):
            alerts = []
            for spec in ALERTS:
                seconds = save(alert_sound(spec, small), f"alerts/{spec[0]}.ogg", 0)
                alerts.append({"id": spec[0], "name": spec[1], "group": spec[2], "seconds": seconds})
            index["alerts"] = alerts
            print("alerts", len(alerts), flush=True)
    index_path.write_text(json.dumps(index, indent=1) + "\n")
    print(out)


if __name__ == "__main__":
    main()
