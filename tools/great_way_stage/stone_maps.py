#!/usr/bin/env python3
import sys
from pathlib import Path

import numpy as np
from PIL import Image

SIZE = 4096
METRES = 24.0
ROWS = 256
STONES = ("granite", "gabbro", "marble", "plaza")


def hashed(x, y, seed):
    value = (x.astype(np.uint32) * np.uint32(374761393)) ^ (y.astype(np.uint32) * np.uint32(668265263)) ^ np.uint32(seed * 1274126177 & 0xFFFFFFFF)
    value = (value ^ (value >> np.uint32(13))) * np.uint32(1274126177)
    return ((value ^ (value >> np.uint32(16))) & np.uint32(0xFFFFFF)).astype(np.float32) / 16777216.0


def smooth(x, y, cells, seed):
    u, v = x / METRES * cells, y / METRES * cells
    i, j = np.floor(u).astype(np.int64), np.floor(v).astype(np.int64)
    a, b = u - i, v - j
    a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
    i0, i1, j0, j1 = i % cells, (i + 1) % cells, j % cells, (j + 1) % cells
    low = hashed(i0, j0, seed) * (1 - a) + hashed(i1, j0, seed) * a
    high = hashed(i0, j1, seed) * (1 - a) + hashed(i1, j1, seed) * a
    return (low * (1 - b) + high * b).astype(np.float32)


def clouds(x, y, cells, octaves, seed):
    total, weight, scale = 0.0, 0.0, 1.0
    for k in range(octaves):
        total = total + smooth(x, y, cells * 2**k, seed + k) * scale
        weight += scale
        scale *= 0.55
    return total / weight


def grains(x, y, cells, seed):
    u, v = x / METRES * cells, y / METRES * cells
    i, j = np.floor(u).astype(np.int64), np.floor(v).astype(np.int64)
    best = np.full(x.shape, 9.0, np.float32)
    second = best.copy()
    pick = np.zeros(x.shape, np.float32)
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            ci, cj = (i + di) % cells, (j + dj) % cells
            away = np.hypot(i + di + hashed(ci, cj, seed) - u, j + dj + hashed(ci, cj, seed + 1) - v).astype(np.float32)
            nearer = away < best
            second = np.where(nearer, best, np.minimum(second, away))
            pick = np.where(nearer, hashed(ci, cj, seed + 2), pick)
            best = np.where(nearer, away, best)
    return pick, second - best


def laths(x, y, cells, seed, share, long, wide):
    u, v = x / METRES * cells, y / METRES * cells
    i, j = np.floor(u).astype(np.int64), np.floor(v).astype(np.int64)
    step = METRES / cells
    found = np.zeros(x.shape, np.float32)
    for di in (-1, 0, 1):
        for dj in (-1, 0, 1):
            ci, cj = (i + di) % cells, (j + dj) % cells
            dx = (u - i - di - hashed(ci, cj, seed)) * step
            dy = (v - j - dj - hashed(ci, cj, seed + 1)) * step
            turn = -0.8 + (hashed(ci, cj, seed + 2) + hashed(ci, cj, seed + 6) - 1.0) * 1.7
            size = 0.3 + 0.9 * hashed(ci, cj, seed + 3) ** 2
            stout = 0.6 + 0.9 * hashed(ci, cj, seed + 7)
            run = dx * np.cos(turn) + dy * np.sin(turn)
            side = -dx * np.sin(turn) + dy * np.cos(turn)
            along = np.abs(run + side * 0.6) / (long * size)
            across = np.abs(side) / (wide * size * stout)
            inside = np.clip((1.0 - np.maximum(along, across) - 0.25 * along * across) * 4.0, 0, 1)
            grain = 0.75 + 0.25 * np.sin(side * 1400.0 + hashed(ci, cj, seed + 8) * 6.3)
            bright = (0.25 + 0.75 * hashed(ci, cj, seed + 4)) * grain
            found = np.maximum(found, inside * bright * (hashed(ci, cj, seed + 5) < share))
    return found


def warped(x, y, seed, reach):
    return (x + (clouds(x, y, 12, 4, seed) - 0.5) * reach, y + (clouds(x, y, 12, 4, seed + 40) - 0.5) * reach)


def step(low, high, value):
    share = np.clip((value - low) / (high - low), 0, 1)
    return share * share * (3 - 2 * share)


def mixed(a, b, share):
    return a + (np.asarray(b, np.float32) - a) * share[..., None]


def flat(x, colour):
    return np.broadcast_to(np.asarray(colour, np.float32), x.shape + (3,))


def streaks(x, y, seed):
    wx, wy = warped(x, y, seed, 2.4)
    return clouds((wx + wy) * 3.0, (wy - wx) * 1.0, 14, 3, seed + 7)


def veins(x, y, cells, seed, wide, gate):
    wx, wy = warped(x, y, seed + 3, 1.3)
    line = np.abs(clouds(wx + wy, (wy - wx) * 3.0, cells, 4, seed) - 0.5)
    shown = step(gate, gate + 0.14, clouds(x, y, 10, 2, seed + 90))
    return np.maximum(1 - step(0.0, wide, line), (1 - step(0.0, wide * 7, line)) * 0.3) * shown


def granite(x, y):
    pick, edge = grains(x, y, 1900, 11)
    colour = mixed(flat(x, (82, 82, 83)), (101, 101, 101), step(0.3, 0.75, pick))
    colour = mixed(colour, (123, 123, 122), step(0.88, 0.93, pick))
    dark, _ = grains(x, y, 1500, 21)
    patches = clouds(x, y, 40, 3, 31)
    colour = mixed(colour, (47, 47, 49), step(0.93, 0.96, dark + (patches - 0.5) * 0.12) * 0.6)
    colour = colour * (0.95 + 0.05 * step(0.0, 0.12, edge))[..., None]
    broad = clouds(*warped(x, y, 51, 1.6), 14, 4, 53)
    colour = colour * (0.7 + 0.6 * broad)[..., None]
    colour = mixed(colour, (136, 136, 136), step(0.52, 0.74, streaks(x, y, 61)) * 0.36)
    colour = mixed(colour, (170, 170, 170), veins(x, y, 7, 71, 0.007, 0.42) * 0.5)
    return mixed(colour, (152, 152, 152), veins(x, y, 16, 81, 0.007, 0.45) * 0.35)


def gabbro(x, y):
    pick, edge = grains(x, y, 900, 111)
    colour = mixed(flat(x, (24, 29, 29)), (50, 62, 58), pick)
    colour = colour * (0.86 + 0.14 * step(0.0, 0.14, edge))[..., None]
    broad = clouds(*warped(x, y, 151, 2.0), 16, 4, 153)
    colour = mixed(colour, (82, 95, 88), step(0.46, 0.78, broad) * 0.62)
    band = step(0.53, 0.74, streaks(x, y, 161))
    colour = mixed(colour, (112, 122, 118), band * 0.5)
    crowd = 0.3 + 0.7 * band
    colour = mixed(colour, (138, 150, 145), laths(x, y, 380, 171, 0.45, 0.05, 0.014) * crowd)
    return mixed(colour, (160, 170, 166), laths(x, y, 150, 181, 0.3, 0.1, 0.03) * 0.8)


def marble(x, y):
    broad = clouds(*warped(x, y, 251, 2.4), 12, 5, 253)
    fine = clouds(x, y, 120, 3, 257)
    colour = mixed(flat(x, (190, 190, 190)), (222, 220, 215), step(0.3, 0.68, broad))
    colour = colour * (0.95 + 0.1 * fine)[..., None]
    for cells, seed, wide, deep, gate in ((4, 261, 0.009, 0.62, 0.36), (8, 271, 0.007, 0.42, 0.46), (18, 281, 0.008, 0.2, 0.5)):
        colour = mixed(colour, (92, 96, 102), veins(x, y, cells, seed, wide, gate) * deep)
    return colour


def plaza(x, y):
    pick, edge = grains(x, y, 1100, 311)
    colour = mixed(flat(x, (58, 65, 61)), (92, 99, 93), pick)
    rose = clouds(*warped(x, y, 361, 1.8), 20, 4, 363)
    colour = mixed(colour, (134, 108, 102), step(0.5, 0.74, rose) * 0.75)
    black = clouds(*warped(x, y, 391, 1.8), 24, 4, 393)
    colour = mixed(colour, (34, 36, 38), step(0.52, 0.74, black) * 0.8)
    band = step(0.52, 0.74, streaks(x, y, 371))
    colour = mixed(colour, (158, 157, 151), band * 0.65)
    speck, _ = grains(x, y, 800, 321)
    colour = mixed(colour, (30, 32, 34), step(0.9, 0.93, speck) * 0.6)
    colour = mixed(colour, (150, 121, 114), step(0.1, 0.07, speck) * 0.6)
    colour = colour * (0.92 + 0.08 * step(0.0, 0.14, edge))[..., None]
    colour = mixed(colour, (176, 176, 170), laths(x, y, 330, 341, 0.5, 0.055, 0.016) * 0.7)
    colour = mixed(colour, (184, 183, 177), laths(x, y, 140, 345, 0.35, 0.11, 0.032) * 0.75)
    return mixed(colour, (186, 184, 178), veins(x, y, 9, 381, 0.006, 0.46) * 0.4)


def drawn(name):
    at = (np.arange(SIZE, dtype=np.float32) + 0.5) * METRES / SIZE
    out = np.zeros((SIZE, SIZE, 3), np.uint8)
    for top in range(0, SIZE, ROWS):
        x, y = np.meshgrid(at, at[top:top + ROWS])
        out[top:top + ROWS] = np.clip(globals()[name](x, y), 0, 255)
    return Image.fromarray(out)


def main():
    folder = Path(sys.argv[1])
    folder.mkdir(parents=True, exist_ok=True)
    for name in sys.argv[2:] or STONES:
        picture = drawn(name)
        picture.save(folder / f"{name}.png", compress_level=3)
        print(name, np.asarray(picture).reshape(-1, 3).mean(axis=0).round(1))


if __name__ == "__main__":
    main()
