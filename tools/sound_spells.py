#!/usr/bin/env python3
import argparse
import os
import subprocess
import sys
import tempfile

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from bake.shared import paths as store_paths  # noqa: E402
from tools import sound_choir as C  # noqa: E402
from tools import sound_loops  # noqa: E402

SR = 44100
FOLDER = 'spell'
TAIL_ZEROS = 400
LIB = os.path.join(store_paths.keep(), sound_loops.LIBRARY) + '/'
O = LIB + 'opengameart/'
K = LIB + 'kenney/impact-sounds/Audio/'
FS = LIB + 'freesound/'
H = 0.09
LEAD_AT = 0.015
RMS_WINDOW = 0.05
cache = {}


def load(p, a=0, b=None):
    k = (p, a, b)
    if k not in cache:
        c = ['ffmpeg', '-v', 'error', '-ss', str(a)] + (['-t', str(b - a)] if b else []) + ['-i', p, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-']
        x = np.frombuffer(subprocess.run(c, capture_output=True, check=True).stdout, np.float32).astype(float)
        assert len(x), p
        cache[k] = x / np.abs(x).max()
    return cache[k].copy()


def stored(y):
    x = np.concatenate([y, np.zeros(TAIL_ZEROS)]).astype(np.float32).astype(float)
    return x / np.abs(x).max()


def pitch(x, f): return np.interp(np.arange(0, len(x) - 1, f), np.arange(len(x)), x)


def filt(x, lo=0, hi=20000):
    X = np.fft.rfft(x, len(x) + 4096)
    f = np.fft.rfftfreq(len(x) + 4096, 1 / SR)
    g = 1 / np.sqrt(1 + (f / hi) ** 6)
    if lo: g = g * (f / lo) ** 2 / np.sqrt(1 + (f / lo) ** 4)
    return np.fft.irfft(X * g)[:len(x)]


def db(v): return 10 ** (v / 20)


def strike(x, hit, tau, rise=0.05):
    t = np.arange(len(x)) / SR
    return x * np.where(t < hit, np.exp((t - hit) / rise), np.exp(-(t - hit) / tau))


def ir(rt, hi, seed, pre=0.012):
    n = int(rt * 1.1 * SR)
    r = np.random.default_rng(seed).standard_normal(n)
    t = np.arange(n) / SR
    y = filt(r, 120, hi) * 0.6 * np.exp(-6.9 * t / rt) + filt(r, 120, hi / 3) * np.exp(-6.9 * t / rt)
    y *= np.minimum(1, t / 0.004)
    y = np.concatenate([np.zeros(int(pre * SR)), y])
    return y / np.sqrt((y ** 2).sum())


def conv(x, h):
    n = len(x) + len(h)
    return np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(h, n), n)


def mix(length, layers, rt, wet, hi=5000, seed=1):
    n = int(length * SR)
    y = np.zeros(n)
    for x, at, g in layers:
        if at < 0:
            x = x[int(-at * SR):]
            at = 0
        i = int(at * SR)
        m = min(len(x), n - i)
        x = x[:m].copy()
        f = min(m, int(.004 * SR))
        x[:f] *= np.linspace(0, 1, f)
        e = min(m, int(.03 * SR))
        x[-e:] *= np.linspace(1, 0, e)
        y[i:i + m] += x * db(g)
    w = conv(y, ir(rt, hi, seed))[:n]
    w *= np.abs(y).max() / np.abs(w).max() * db(wet)
    y = y + w
    e = int(min(.5, length * .3) * SR)
    y[-e:] *= np.cos(np.linspace(0, np.pi / 2, e)) ** 2
    return y / np.abs(y).max() * .5


def sub(f=.8, g=0): return (pitch(load(K + 'impactSoft_heavy_001.ogg'), f), H, g)


def sub2(f=.7, g=0): return (pitch(load(K + 'impactSoft_heavy_000.ogg'), f), H, g)


def boom(g=-4, f=.8): return (filt(pitch(load(O + 'explosion-8/explosion_1.wav'), f), 0, 900), H, g)


def crack(g=-6, f=1.):
    x = load(O + 'explosion-0/explosion.wav', 0, .5)
    return (pitch(x, f) * np.exp(-np.arange(int(np.ceil((min(.5 * SR, len(x)) - 1) / f))) / SR / .09), H, g)


def rush(g=-9): return (strike(filt(load(O + 'air-whoosh/whoosh2_0.wav', .9, 1.9), 0, 4000), H, .12, .03), 0, g)


def el(p, a, b, hit, tau, f=1., lo=0, hi=20000): return strike(filt(pitch(load(O + p, a, b), f), lo, hi), hit, tau)


def hot(t, f=1.): return (el(FB, .2, 1.9, .1, t, f), H - .1, 0)


def crk(i, t, g): return (el(SF % i, .05, 1.8, .1, t), H - .05, g)


FB = 'fireball-1/105016__julien-matthey__jm-fx-fireball-01.wav'
SF = '80-cc0-rpg-sfx/unpacked/spell_fire_0%d.ogg'
EL = 'electricity-game-sound-pack/'
TH = 'rain-long-thunder/rain-thunder.ogg'
ICE = 'ice-breakingshattering/unpacked/IceShatters/LedasLuzta%s.ogg'
IS = 'ice-spells/unpacked/'
MG = 'magic-spell-sfx/magical_%s.ogg'
PD = 'energy-drain/unpacked/qubodup-PowerDrain/flac/qubodup-PowerDrain.flac'
DM = '3-dark-magic-spells/unpacked/dark_magic/fout-0%d.flac'
GB = 'ghost-breath/ghostbreath.flac'
BELL = 'bell-dingschimes/bell_ding%d.wav'
CU = 'cure-magic/unpacked/Cure%d.wav'
SH = 'space-ship-shield-sounds/unpacked/space shield sounds - %d.wav'
ET = 'creepy-incoherent-chanting/unpacked/ethereal_chant_Subclip 01_01.wav'
TE = 'teleport/172206__fins__teleport.wav'
TS = 'teleport-spell/teleport.wav'
FM = 'fantasy-magic-spell/fantasy_magic_button_1.mp3'
SHADOW_CUT = FS + '730959-SoundBiterSFX/hq.mp3'
GLASS = O + '100-cc0-sfx/unpacked/glass_0%d.ogg'
SNAP = O + EL + 'snaploop.wav'
BUZZ = O + 'electric-buzz/buzz_0.ogg'
OH = [(480, 70, 1.), (820, 80, .6), (2500, 120, .15), (3200, 140, .06)]
AH = C.MAN
OO = [(330, 60, 1.), (700, 70, .35), (2300, 120, .05)]


def rng(s): return np.random.default_rng(s)


def n1(x): return x / np.abs(x).max()


def hz(m): return C.hertz(m)


def monks(chords, form, seed, men=9, tail=.12):
    r = rng(seed)
    tot = sum(length for _, length in chords)
    at = 0
    c = []
    for m, length in chords:
        c.append((at, length, m))
        at += length
    v = sum(C.singer(r, [(a, length, m[i % len(m)]) for a, length, m in c], tot, form) for i in range(men))
    k = int(SR * tail)
    v[-k:] *= np.linspace(1, 0, k) ** 2
    return n1(v)


def organ(chords, seed, tail=.15):
    r = rng(seed)
    tot = sum(length for _, length in chords)
    at = 0
    c = []
    for ms, length in chords:
        c += [(at, length, m) for m in ms]
        at += length
    v = C.pipes(r, c, tot)
    k = int(SR * tail)
    v[-k:] *= np.linspace(1, 0, k)
    return n1(v)


def chap(x, length, wet=.6, seed=5):
    C.WET = wet
    y = C.chapel(rng(seed), x)[:int(length * SR)]
    e = int(length * .4 * SR)
    y[-e:] *= np.cos(np.linspace(0, np.pi / 2, e)) ** 2
    return y / np.abs(y).max() * .5


def add(a, b, g=0, at=0):
    n = max(len(a), len(b) + int(at * SR))
    y = np.zeros(n)
    y[:len(a)] += a
    i = int(at * SR)
    y[i:i + len(b)] += b * db(g)
    return y


def dec(x, tau, hold=0):
    t = np.arange(len(x)) / SR
    return x * np.exp(-np.maximum(0, t - hold) / tau)


def tone(fs, length, tau, harm=((1, 1), (2, .25), (3, .08)), att=.02, seed=1, drift=.003):
    t = np.arange(int(length * SR)) / SR
    r = rng(seed)
    y = 0
    for f in fs:
        for h, g in harm: y = y + g * np.sin(2 * np.pi * f * h * t * (1 + r.normal(0, drift / 3)) + r.uniform(0, 6))
    return n1(y * np.minimum(1, t / att) * np.exp(-t / tau))


def pluck(f, length, damp=.996, seed=1, soft=6):
    n = int(length * SR)
    p = int(SR / f)
    b = rng(seed).uniform(-1, 1, p)
    b = np.convolve(np.tile(b, 3), np.ones(soft) / soft, 'same')[p:2 * p]
    y = np.zeros(n)
    y[:p] = b
    for i in range(p, n): y[i] = damp * .5 * (y[i - p] + y[i - p - 1])
    return n1(y)


def glide(x, f0, f1):
    f = np.geomspace(f0, f1, len(x))
    pos = np.cumsum(f)
    pos = pos[pos < len(x) - 1]
    return np.interp(pos, np.arange(len(x)), x)


def pre(x, s=.02): return np.concatenate([np.zeros(int(s * SR)), x])


def P(n, f=1.): return pitch(load(K + n + '.ogg'), f)


def warm(ms, length, tau, seed=1): return tone([hz(m) for m in ms], length, tau, ((1, 1), (2, .22), (3, .05)), .03, seed)


def touch(c=400): return filt(load(K + 'impactSoft_medium_001.ogg'), 0, c)


def low(f, c=300): return filt(pitch(load(K + 'impactSoft_heavy_001.ogg'), f), 0, c)


def stack(length, parts, wet):
    y = np.zeros(int(length * SR))
    for x, g, at in parts: y = add(y, x, g, at)
    return chap(pre(y), length, wet)


def ring(ms, tau, seed, g2=.25): return tone([hz(m) for m in ms], 1.4, tau, ((1, 1), (2, g2), (3, .1)), .015, seed)


def sh(n, f, t): return (el(SH % n, .15, 1.5, .05, t, f), H - .05, 0)


def short(x, length):
    n = int(length * SR)
    x = x[:n].copy()
    k = int(length * .55 * SR)
    x[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    return x


def faster(y, f):
    raw = np.concatenate([y, np.zeros(TAIL_ZEROS)]).astype(np.float32).tobytes()
    out = subprocess.run(['ffmpeg', '-v', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-af', 'atempo=%s' % f, '-ar', str(SR), '-f', 'f32le', '-'],
                         input=raw, capture_output=True, check=True).stdout
    return np.frombuffer(out, np.float32).astype(float)


def air(t, g): return (strike(filt(load(O + 'air-whoosh/whoosh2_0.wav', .9, 2.2), 900, 7000), .08, t, .03), 0, g)


def over(parts, lightning, length=2.0):
    y = np.zeros(int(length * SR))
    b = stored(lightning())
    y[:len(b)] += b[:len(y)]
    for x, t, g in parts:
        i = int(t * SR)
        x = x[:len(y) - i] * db(g)
        y[i:i + len(x)] += x
    y[-4000:] *= np.linspace(1, 0, 4000)
    return y / np.abs(y).max() * .5


def fast(x, tau): return x * np.exp(-np.arange(len(x)) / SR / tau)


def shards(seed, n, span, g):
    return [(fast(pitch(load(GLASS % (1 + k % 5), (.09 if k % 5 == 4 else .045 if k % 5 == 3 else 0)), 1.2 + .5 * rng(seed + k).random()), .05),
             LEAD_AT + span * (k / n) ** 1.5, g - 9 * k / n) for k in range(n)]


def snap(f=1.3, g=-2): return (crack(0, f)[0], LEAD_AT, g)


def bell(n, f, tau, g): return (fast(P(n, f), tau), LEAD_AT, g)


def fall(x, tau, cut=9000):
    t = np.arange(len(x)) / SR
    return n1(filt(x, 120, cut) * np.exp(-t / tau))


def hum(length, f0, f1, seed):
    n = int(length * SR)
    t = np.arange(n) / SR
    f = f0 * (f1 / f0) ** (t / length)
    p = np.cumsum(f) / SR
    r = rng(seed).standard_normal(n)
    gate = np.clip(.75 + .6 * n1(filt(r, 8, 60)), .1, 1)
    return n1(np.tanh(3 * np.sin(2 * np.pi * p) + 1.2 * np.sin(4 * np.pi * p)) * gate)


def stutter(x, times):
    y = x.copy()
    t = np.arange(len(x)) / SR
    g = np.ones(len(x))
    for a, z in times: g[(t >= a) & (t < z)] = .06
    k = int(.004 * SR)
    return y * np.convolve(g, np.ones(k) / k, 'same')


def boomer(length, f0, f1, tfall, tau, drive, lo, hi):
    n = int(length * SR)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t / tfall)
    p = np.cumsum(f) / SR
    y = sum(np.sin(2 * np.pi * k * p) * a for k, a in ((1, 1), (2, .9), (3, .7), (4, .5), (5, .35), (6, .2)))
    return n1(filt(np.tanh(drive * n1(y)), lo, hi) * np.minimum(1, t / .005) * np.exp(-t / tau))


RECIPES = {
    'lightning_1': lambda: mix(1.4, [(el(EL + 'snaploop.wav', 0, 1, .3, .12), H - .3, -5), (load(O + EL + 'groundhit.wav'), H, 0), (el(EL + 'death_1.wav', 0, 1.2, .0, .18), H, -6), sub()], .9, -9, 9000),
    'lightning_2': lambda: mix(2.0, [(load(O + EL + 'groundhit.wav'), H, 0), (pitch(load(O + EL + 'groundhit.wav'), .6), H, -2), (el(EL + 'death_1.wav', 0, 1.7, 0, .35, .8), H, -5), (el(TH, 25.2, 27.2, .1, .6), H - .1, -5), crack(-3), sub()], 1.6, -7, 8000),
    'sanctuary_drop_1': lambda: chap(pre(add(dec(glide(monks([([48, 55, 60, 63], 1.1)], AH, 11, 12), 1.05, .6), .4, .1), load(K + 'impactSoft_heavy_000.ogg'), -2)), 1.9, .6),
    'fire_2': lambda: mix(2.1, [rush(), hot(.45, .8), crk(3, .6, -3), boom(-3), sub(.7)], 1.6, -7, 4000),
    'fire_3': lambda: mix(2.4, [rush(-6), hot(.5, .65), crk(4, .7, -4), crk(3, .7, -5), boom(0, .65), sub2(.6), crack(-6, .8)], 2.2, -5, 3500),
    'frost_1': lambda: mix(1.4, [rush(-12), (load(O + ICE % '2'), H - .05, 0), (el(IS + 'coldsnap.wav', 0, 2.6, 0, .4), H, -5), sub(.9, -4)], 1.1, -8, 10000),
    'force_1': lambda: mix(1.1, [rush(-3), sub(1.1), crack(-6, 1.3), (el('rpg-sound-pack/unpacked/RPG Sound Pack/battle/magic1.wav', 0, .8, .05, .2), H - .05, -4)], .8, -9, 6000),
    'force_3': lambda: mix(2.0, [rush(0), sub2(.6), boom(-1, .8), crack(-4, .9), (el(EL + 'shieldhit.wav', .05, 1.5, .05, .4, .8), H - .05, -3)], 2.0, -5, 4500),
    'earth_2': lambda: mix(2.3, [sub2(.5), boom(0, .55), (el('chunky-explosion/Chunky%20Explosion.mp3', 0, 3, 0, .7, .8), H, -1), (el('rumble-fx/rumble.wav', 8, 10.3, .1, 1.2), H - .1, -5)], 2.0, -7, 2000),
    'bane_1': lambda: mix(1.4, [rush(-9), sub(.8), (el(PD, .03, 2, .05, .3), H - .05, -2)], 1.1, -7, 3500),
    'shadow_1': lambda: mix(1.7, [(strike(load(SHADOW_CUT, 6.85, 8.8), .2, .3, .03), H - .2, 0), sub(.7, -2), (el(GB, .8, 3.2, .1, .5), H - .1, -5)], 1.5, -6, 3500),
    'shadow_2': lambda: mix(2.3, [rush(-5), (el(DM % 1, 0, 2.8, .05, .6, .8), H - .05, 0), (el(GB, .8, 3.3, .1, .9, .8), H - .1, -3), sub(.6)], 2.3, -4, 3000),
    'shadow_3': lambda: mix(2.4, [(strike(pitch(load(SHADOW_CUT, 6.85, 8.8), .8), .25, .45, .03), H - .25, 0), (el(DM % 2, 0, 1.2, .05, .4, .7), H, -3), boom(-5, .6), sub2(.5)], 2.4, -4, 2800),
    'colour_3': lambda: mix(2.2, [(el(EL + 'killconfirmed.wav', .05, 2, .05, .5), H - .05, 0), (el(MG % '2', 0, 1.3, .05, .5, 1.5), H, -4), sub(.8, -4), rush(-6)], 2.2, -4, 11000),
    'ward_1': lambda: mix(1.5, [sub(.8, -1), (el(SH % 4, .2, 1.5, .05, .3), H - .05, 0), (load(K + 'impactPlate_medium_000.ogg'), H, -12)], 1.3, -7, 4000),
    'travel_1': lambda: mix(1.6, [rush(-2), (load(O + TE), H - .03, -1), sub(.8), crack(-9)], 1.6, -5, 5000),
    'travel_2': lambda: mix(2.2, [rush(0), (el(TS, .2, 1.6, .05, .4, .8), H - .05, 0), boom(-4, .7), sub(.6)], 2.4, -4, 4000),
    'make_1': lambda: mix(1.2, [(el('80-cc0-rpg-sfx/unpacked/spell_02.ogg', 0, None, 0, .3), H, 0), sub(1.1, -5)], 1.2, -5, 8000),
    'make_2': lambda: mix(1.7, [(el(CU % 1, 0, 1.8, .05, .25, .8), H - .05, 0), (el(BELL % 2, .05, 1.4, 0, .4), H, -5), sub(.8, -3)], 1.8, -4, 8000),
    'light_2': lambda: chap(pre(add(monks([([50], .15), ([53], .13), ([55], .13), ([50, 57], .6)], OH, 3), dec(organ([([38, 50, 57, 62], 1.1)], 4), .6, .2), -3)), 2.1, .65),
    'light_3': lambda: chap(pre(add(add(dec(organ([([48, 60, 64, 67, 72], 1.)], 5), .4, .12), n1(el(ET, 0, 1.6, .05, .6)), -3), monks([([48, 55], .75)], OH, 6), -4)), 2.0, .6),
    'light_4': lambda: chap(pre(add(add(n1(el(FM, 0, 1.8, .02, .4)), dec(organ([([48, 55, 60, 64], 1.)], 7), .5, .2), 0), monks([([55], .14), ([48, 60], .6)], AH, 8), -2)), 2.1, .6),
    'sanctuary_2': lambda: chap(pre(add(add(monks([([48, 55, 60, 64], .9)], AH, 10, 12), P('impactSoft_heavy_000', .6), -1), n1(el(SH % 4, .2, 1.5, .05, .5, .8)), -3)), 2.3, .65),
    'mend_1': lambda: mix(.9, [(tone([hz(m) for m in (48, 55, 60, 64)], .9, .25, ((1, 1), (2, .2)), .03), .0, 0), (filt(load(K + 'impactSoft_medium_001.ogg'), 0, 400), .02, -6)], .8, -8, 2000),
    'mend_2': lambda: mix(1.0, [(dec(monks([([48, 55, 60, 64], .6)], OO, 13, 8), .3, .15), .0, 0), (tone([hz(48), hz(55)], .8, .25), 0, -6)], 1.0, -7, 2500),
    'sight_1': lambda: mix(1.1, [air(.12, -4), (pluck(hz(72), 1., .997, 4, 8), .05, -2), (pluck(hz(79), 1., .997, 5, 8), .12, -2)], 1.3, -4, 6000),
    'cure_light_1': lambda: mix(.9, [(warm((48, 55, 60, 64), .9, .25), 0, 0), (touch(), .02, -6)], .8, -8, 2000),
    'cure_light_2': lambda: mix(.9, [(dec(monks([([48, 55, 60, 64], .6)], OO, 13, 8), .25, .12), 0, 0), (warm((48, 55), .8, .25), 0, -6)], .9, -8, 2500),
    'cure_serious_1': lambda: stack(1.15, [(warm((48, 55, 60, 64, 67), 1.1, .32), 0, 0), (dec(monks([([60, 64], .6)], OO, 21, 6), .3, .1), -7, 0), (low(.9), -5, 0)], .35),
    'cure_serious_2': lambda: stack(1.2, [(dec(monks([([50, 57], .12), ([50, 57, 62, 66], .7)], OO, 26, 9), .35, .2), 0, 0), (warm((50, 57, 62), 1., .3), -6, 0), (low(.9), -6, 0)], .4),
    'cure_critic_1': lambda: stack(1.5, [(warm((48, 55, 60, 64, 67, 72), 1.4, .4), 0, 0), (dec(monks([([55], .12), ([60, 64, 67], .8)], OH, 22, 8), .4, .2), -4, 0), (dec(organ([([48, 60, 64], 1.)], 23), .35, .1), -9, 0), (low(.8), -3, 0)], .5),
    'cure_critic_2': lambda: stack(1.55, [(dec(monks([([52, 59], .12), ([52, 59, 64, 68], .95)], OH, 27, 11), .45, .25), 0, 0), (warm((52, 59, 64, 68), 1.2, .4), -6, 0), (low(.75), -3, 0)], .55),
    'heal_1': lambda: stack(2.2, [(warm((48, 55, 60, 64, 67, 72, 76), 1.9, .5), -2, 0), (dec(monks([([55, 60], .13), ([60, 64], .13), ([60, 64, 67, 72], 1.)], AH, 24, 14), .6, .4), 0, 0), (dec(organ([([48, 55, 60, 64, 67, 72], 1.3)], 25), .55, .3), -4, .02), (low(.65), -1, 0)], .6),
    'heal_2': lambda: stack(2.3, [(dec(monks([([53, 60], .12), ([57, 65], .14), ([53, 60, 65, 69, 72], 1.2)], AH, 28, 16), .7, .4), 0, 0), (dec(organ([([41, 53, 60, 65, 69], 1.4)], 29), .6, .3), -5, .02), (warm((65, 69, 72, 77), 1.4, .5), -9, .1), (low(.6), -1, 0)], .65),
    'shield_4': lambda: mix(1.4, [rush(-8), sub(.85, -1), sh(7, 1.5, .3), (P('impactPlate_medium_000', 1.2), H, -10), (ring((57, 64, 69), .35, 44, .4), H, -6)], 1.4, -6, 6000),
    'charm_2': lambda: mix(1.1, [(n1(el(ET, 1., 2.1, .05, .3, 1.25)), 0, 0), (low(.8, 300), .05, -3), (glide(tone([hz(64), hz(71)], 1., .3, att=.04), .9, 1.05), .03, -5)], 1.4, -4, 5000),
    'grasp_1': lambda: short(stored(RECIPES['lightning_1']()) * .5, .35),
    'bolt_zap_2': lambda: over([(n1(strike(filt(load(SNAP, .3, 2.0), 800), .02, .6)), .12, -4), (n1(strike(filt(load(BUZZ), 300, 9000), .05, .35)), .14, -7)], RECIPES['lightning_2']),
    'bolt_zap_3': lambda: over([(load(O + EL + 'groundhit.wav'), t, g) for t, g in ((.24, -3), (.33, -6), (.49, -5), (.57, -10), (.8, -9))] + [(n1(strike(filt(load(SNAP, .3, 2.0), 1200), .02, .45)), .12, -9)], RECIPES['lightning_2']),
    'armour_burst_3': lambda: mix(1.2, [snap(1., 0), (fast(pitch(load(GLASS % 5, .09), .85), .08), LEAD_AT, 0), bell('impactPlate_heavy_001', .85, .35, -3), bell('impactMetal_heavy_001', .8, .3, -5), (low(.7, 600), LEAD_AT, -1)] + shards(21, 7, .1, -5), 1.4, -5, 7000),
    'shield_buzz_2': lambda: mix(1.0, [(load(O + EL + 'groundhit.wav'), 0, -7), (stutter(fall(load(BUZZ, .05, 1.05), .5), ((.36, .41), (.5, .58), (.66, .76))), .01, 0), (fall(hum(.9, 110, 70, 3), .35, 2500), .01, -6)], .7, -11, 7000),
    'sanctuary_drop_2': lambda: faster(RECIPES['sanctuary_drop_1'](), 1.65),
    'silence_boom2_1': lambda: mix(1.2, [(boomer(1.1, 190, 82, .09, .32, 1.8, 70, 900), 0, 0), (low(1.1, 900), 0, -2)], .9, -10, 900),
}
ROUNDS = {3: ['fire_2', 'fire_3', 'frost_1', 'force_1', 'force_3', 'earth_2', 'bane_1', 'shadow_1', 'shadow_2', 'shadow_3', 'colour_3', 'ward_1', 'travel_1', 'travel_2', 'make_1', 'make_2', 'lightning_1', 'lightning_2'],
          4: ['light_2', 'light_3', 'light_4', 'sanctuary_2', 'mend_1', 'mend_2', 'sight_1', 'sanctuary_drop_1']}
ROUND = {name: r for r, names in ROUNDS.items() for name in names}
MADE = ['fire_2', 'fire_3', 'frost_1', 'force_1', 'force_3', 'earth_2', 'bane_1', 'shadow_1', 'shadow_2', 'shadow_3', 'colour_3', 'ward_1', 'travel_1', 'travel_2', 'make_1', 'make_2',
        'light_2', 'light_3', 'light_4', 'sanctuary_2', 'mend_1', 'mend_2', 'sight_1', 'cure_light_1', 'cure_light_2', 'cure_serious_1', 'cure_serious_2', 'cure_critic_1',
        'cure_critic_2', 'heal_1', 'heal_2', 'shield_4', 'charm_2', 'grasp_1', 'bolt_zap_2', 'bolt_zap_3', 'silence_boom2_1', 'armour_burst_3', 'shield_buzz_2', 'sanctuary_drop_2']
LOST = {'armour_burst_3': 'lost_armour', 'shield_buzz_2': 'lost_shield', 'sanctuary_drop_2': 'lost_sanctuary'}
INTERMEDIATE = ['lightning_1', 'lightning_2', 'sanctuary_drop_1']


def stem(name): return LOST.get(name, 'land_' + name)


def reference(name): return '%s/%s.wav' % ('round%d' % ROUND.get(name, 5), name)


def files(): return {'%s/%s.ogg' % (FOLDER, stem(name)): name for name in MADE}


def write_wav(path, y):
    y = np.concatenate([y, np.zeros(TAIL_ZEROS)]).astype(np.float32)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-c:a', 'pcm_f32le', path], input=y.tobytes(), check=True)


def rms_peak(path, window=RMS_WINDOW):
    x = decoded(path)
    n = min(int(window * SR), len(x))
    c = np.cumsum(np.r_[0, x ** 2])
    return float(10 * np.log10(((c[n:] - c[:-n]) / n).max()))


def encode(y, target):
    with tempfile.TemporaryDirectory() as scratch:
        raw, trimmed = os.path.join(scratch, 'raw.wav'), os.path.join(scratch, 'trimmed.wav')
        write_wav(raw, y)
        subprocess.run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-i', raw, '-af', sound_loops.LEAD, '-c:a', 'pcm_f32le', trimmed], check=True)
        gain = sound_loops.PEAKS[FOLDER] - sound_loops.loudness(trimmed)[1]
        staged = target + '.part'
        try:
            subprocess.run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y', '-i', trimmed, '-af', 'volume=%.2fdB' % gain, '-c:a', 'libvorbis', '-q:a', sound_loops.QUALITY,
                            '-map_metadata', '-1', '-f', 'ogg', staged], check=True)
            os.replace(staged, target)
        finally:
            if os.path.exists(staged): os.remove(staged)
    return gain


def decoded(path):
    out = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(out, np.float32).astype(float)


def compare(name, y, root):
    ref = decoded(os.path.join(root, reference(name)))
    mine = np.concatenate([y, np.zeros(TAIL_ZEROS)]).astype(np.float32).astype(float)
    n = min(len(ref), len(mine))
    diff = mine[:n] - ref[:n]
    err = np.sqrt((diff ** 2).sum() / max((ref[:n] ** 2).sum(), 1e-30))
    return len(mine) - len(ref), float(np.abs(diff).max()), float(20 * np.log10(max(err, 1e-12)))


def main(argv=None):
    parser = argparse.ArgumentParser(description='Makes the spell landing sounds (FEAT.584) in ' + sound_loops.OUT + '/' + FOLDER + ' from the downloads in keep/' + sound_loops.LIBRARY
                                     + '; --compare DIR reports how far each remake is from the auditioned wav; --levels prints the loudest 50 ms RMS of each written file; sizes only warn.')
    parser.add_argument('--only', default='')
    parser.add_argument('--compare', default='')
    parser.add_argument('--levels', action='store_true')
    parser.add_argument('--no-write', action='store_true')
    args = parser.parse_args(argv)
    out = os.path.join(store_paths.ROOT, sound_loops.OUT)
    wanted = [n for n in args.only.split(',') if n] or MADE
    for name in wanted:
        if name not in RECIPES:
            print('unknown ' + name, file=sys.stderr)
            return 1
        y = RECIPES[name]()
        line = name
        if args.compare:
            samples, peak, err = compare(name, y, args.compare)
            line += ': %+d samples, max difference %.2g, error %.1f dB below the take' % (samples, peak, -err)
        if not args.no_write and name in MADE:
            target = os.path.join(out, FOLDER, stem(name) + '.ogg')
            os.makedirs(os.path.dirname(target), exist_ok=True)
            gain = encode(y, target)
            seconds = sound_loops.length(target)
            line += ': %.2f s, %+.1f dB' % (seconds, gain)
            if seconds > sound_loops.longest(FOLDER + '/' + stem(name) + '.ogg') + 0.05:
                line += ' (WARNING over its limit of %.1f s)' % sound_loops.longest(FOLDER + '/' + stem(name) + '.ogg')
            if args.levels:
                line += ', rms peak %.1f dB' % rms_peak(target)
        print(line, flush=True)
    return 0


if __name__ == '__main__':
    sys.exit(main())
