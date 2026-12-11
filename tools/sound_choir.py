#!/usr/bin/env python3
"""The Elbereth cry (FEAT.581): a choir of men and women with a few organ pipes, rising to a held chord in a chapel.

    python3 tools/sound_choir.py

Writes MADE into keep/audio-libraries; tools/sound_loops.py cuts the shipped file from it. Seeded: the same file each run.
"""
import os
import sys
import wave

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402

LIBRARY = 'audio-libraries'
MADE = 'made/elbereth_cry.wav'
RATE = 44100
SEED = 11
WOMAN = [(850, 90, 1.0), (1220, 100, 0.55), (2810, 130, 0.3), (3900, 150, 0.12)]
MAN = [(700, 80, 1.0), (1100, 90, 0.5), (2600, 120, 0.3), (3300, 140, 0.12)]
RANKS = ((0.5, 0.7), (1, 1.0), (2, 0.7), (3, 0.35), (4, 0.45), (6, 0.18), (8, 0.22))
REFLECTIONS = ((0.017, 0.6), (0.029, 0.5), (0.043, 0.45), (0.061, 0.35), (0.089, 0.3))
RISE = (([55, 62, 67], 0.11), ([60, 64, 67, 72], 0.44))
SINGERS = 8
ORGAN = 0.28
ECHO_S = 2.0
WET = 0.75
LENGTH = 2.13


def hertz(midi):
    return 440 * 2 ** ((midi - 69) / 12)


def singer(rng, line, total, formants):
    n = int(RATE * total)
    t = np.arange(n) / RATE
    pitch = np.zeros(n)
    sung = np.zeros(n)
    late = rng.uniform(0, 0.025)
    tune = 2 ** (rng.normal(0, 9) / 1200)
    for at, length, midi in line:
        a, b = int(RATE * (at + late)), min(n, int(RATE * (at + late + length)))
        pitch[a:b] = hertz(midi) * tune
        sung[a:b] = 1
    voiced = np.where(pitch > 0)[0]
    pitch = np.interp(np.arange(n), voiced, pitch[voiced])
    glide = int(RATE * 0.03)
    pitch = np.convolve(pitch, np.ones(glide) / glide, 'same')
    swell = np.hanning(int(RATE * 0.025))
    sung = np.convolve(sung, swell / swell.sum(), 'same')
    vibrato = 1 + 0.006 * np.clip(t / 0.4, 0, 1) * np.sin(2 * np.pi * rng.uniform(4.8, 6.2) * t + rng.uniform(0, 6))
    phase = 2 * np.pi * np.cumsum(pitch * vibrato) / RATE + rng.uniform(0, 6)
    base = np.median(pitch)
    out = np.zeros(n)
    for h in range(1, int(8000 // base)):
        gain = sum(w / (1 + ((base * h - c) / b) ** 2) for c, b, w in formants) / h ** 0.7
        out += gain * np.sin(h * phase)
    return (out + rng.normal(0, 0.02, n) * np.abs(out).max()) * sung


def pipes(rng, line, total):
    n = int(RATE * total)
    out = np.zeros(n)
    for at, length, midi in line:
        a, b = int(RATE * at), min(n, int(RATE * (at + length)))
        t = np.arange(b - a) / RATE
        for rank, gain in RANKS:
            f = hertz(midi) * rank * 2 ** (rng.normal(0, 4) / 1200)
            speaks = 1 - np.exp(-t / rng.uniform(0.012, 0.03))
            tone = sum(np.sin(2 * np.pi * f * h * t + rng.uniform(0, 6)) / h ** 1.6 for h in range(1, 7) if f * h < 12000)
            chiff = rng.normal(0, 0.25, b - a) * np.exp(-t / 0.02)
            out[a:b] += gain * (tone + chiff) * speaks * np.minimum(1, (b - a - np.arange(b - a)) / (RATE * 0.04))
    return out


def chapel(rng, dry):
    n = int(RATE * ECHO_S)
    t = np.arange(n) / RATE
    room = rng.normal(0, 1, n) * np.exp(-t / (ECHO_S / 6.9)) * np.clip(t / 0.03, 0, 1)
    room = np.fft.irfft(np.fft.rfft(room) / (1 + (np.fft.rfftfreq(n, 1 / RATE) / 4500) ** 2), n)
    loud = np.abs(room).max()
    for delay, gain in REFLECTIONS:
        room[int(RATE * delay)] += gain * loud * 6
    m = len(dry) + n
    size = 1 << (m - 1).bit_length()
    wet = np.fft.irfft(np.fft.rfft(dry, size) * np.fft.rfft(room, size), size)[:m]
    return np.concatenate([dry, np.zeros(n)]) * (1 - WET) * 0.6 + wet * WET * np.abs(dry).max() / np.abs(wet).max()


def cry():
    rng = np.random.default_rng(SEED)
    chords = []
    at = 0.0
    for chord, length in RISE:
        chords.append((at, length, chord))
        at += length
    voices = np.zeros(int(RATE * at))
    for i in range(SINGERS):
        voices += singer(rng, [(a, l, c[-1 - i % 2]) for a, l, c in chords], at, WOMAN)
    for i in range(SINGERS):
        voices += 0.9 * singer(rng, [(a, l, c[i % 2] - (12 if c[i % 2] > 60 else 0)) for a, l, c in chords], at, MAN)
    organ = pipes(rng, [(a, l, m) for a, l, c in chords for m in c], at)
    mix = voices / np.abs(voices).max() + ORGAN * organ / np.abs(organ).max()
    release = int(RATE * 0.12)
    mix[-release:] *= np.linspace(1, 0, release)
    out = chapel(rng, mix)[:int(RATE * LENGTH)]
    fade = int(RATE * LENGTH / 3)
    out[-fade:] *= np.linspace(1, 0, fade)
    return out / np.abs(out).max() * 0.8


def main():
    target = os.path.join(store_paths.keep(), LIBRARY, MADE)
    os.makedirs(os.path.dirname(target), exist_ok=True)
    with wave.open(target, 'wb') as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((cry() * 32767).astype('<i2').tobytes())
    print(MADE)
    return 0


if __name__ == '__main__':
    sys.exit(main())
