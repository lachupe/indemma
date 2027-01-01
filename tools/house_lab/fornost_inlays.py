"""The floor pictures of Fornost, set in stone: Ulmo's mosaic in the thermal baths (3914) and the arms of the seven houses in Arnor Lane.

    python3 -m tools.house_lab.fornost_inlays [--only NAME] [--out FOLDER]

Writes NAME.glb and the two pictures it links, NAME.png and NAME-normal.png, to assets/house_parts/fornost_inlays."""
from __future__ import annotations

import argparse
import math
from pathlib import Path

from tools.house_lab.inlay_stones import Drawing, Wear, curve, lay, pictures, ring, sheet

OUT_DIR = Path(__file__).resolve().parents[2] / "assets" / "house_parts" / "fornost_inlays"
FLOOR = 11.6
ARMS_WIDE, ARMS_DEEP = 3.9, 4.7


def mirrored(points):
    return [(-x, y) for x, y in points]


def wave_scroll(d, half, band, back, crest, foam):
    """A running wave along each side of the square, its crests curling the way it runs."""
    count = 18
    step = 2 * half / count
    for side in range(4):
        c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][side]
        put = lambda x, y, c=c, s=s: (x * c - y * s, x * s + y * c)
        low = half - band / 2
        for k in range(count):
            x = -half + step * (k + 0.5)
            swell = curve([(x - step * 0.62, low), (x - step * 0.2, low + band * 0.2), (x + step * 0.1, low + band * 0.78), (x + step * 0.42, low + band * 0.74), (x + step * 0.5, low + band * 0.45)])
            d.shape([put(*p) for p in [*swell, (x + step * 0.25, low + band * 0.36), (x + step * 0.3, low + band * 0.1), (x + step * 0.5, low)]], crest)
            d.stroke([put(x - step * 0.05, low + band * 0.62), put(x + step * 0.14, low + band * 0.86), put(x + step * 0.42, low + band * 0.78), put(x + step * 0.52, low + band * 0.5)], 0.09, 0.06, foam)


def fish(d, x, y, turn, long, body, back, fin, eye):
    c, s = math.cos(turn), math.sin(turn)
    put = lambda a, b: (x + (a * c - b * s) * long, y + (a * s + b * c) * long)
    d.shape([put(*p) for p in curve([(-0.32, 0.0), (-0.62, 0.26), (-0.52, 0.0), (-0.62, -0.26), (-0.32, 0.0)])], fin)
    d.shape([put(*p) for p in curve([(0.05, 0.15), (-0.08, 0.32), (-0.2, 0.12)])], fin)
    d.shape([put(*p) for p in curve([(-0.38, 0.0), (0.0, 0.2), (0.34, 0.11), (0.5, 0.0), (0.34, -0.11), (0.0, -0.18), (-0.38, 0.0)])], body)
    d.shape([put(*p) for p in curve([(-0.38, 0.0), (0.0, 0.2), (0.34, 0.11), (0.5, 0.0), (0.2, 0.05), (-0.38, 0.0)])], back)
    d.disc(*put(0.33, 0.025), 0.035 * long, 0.035 * long, eye)


def shell(d, x, y, turn, reach, light, dark):
    c, s = math.cos(turn), math.sin(turn)
    put = lambda a, b: (x + (a * c - b * s) * reach, y + (a * s + b * c) * reach)
    for k in range(7):
        low, high = (math.radians(-66 + 132 * i / 7) for i in (k, k + 1))
        mid = (low + high) / 2
        d.shape([put(0, -0.45), put(math.sin(low) * 0.93, math.cos(low) * 0.93 - 0.45 + 0.1), put(math.sin(mid) * 1.06, math.cos(mid) * 1.06 - 0.45 + 0.1), put(math.sin(high) * 0.93, math.cos(high) * 0.93 - 0.45 + 0.1)], light if k % 2 == 0 else dark)
    d.shape([put(-0.24, -0.62), put(0.24, -0.62), put(0.14, -0.36), put(-0.14, -0.36)], dark)


def ulmo():
    d = Drawing(2048, FLOOR, FLOOR)
    navy, cream = d.stone("22384c", "1d3044", "2b4457"), d.stone("d8cba9", "cfc09b", "e0d5b8", "c8b994")
    teal, foam = d.stone("3f7f84", "478a8c", "37737b"), d.stone("e6e6da", "dadfd6", "f0eee2")
    gold, rust = d.stone("b98d3e", "c89c4a", "a67c34"), d.stone("8d4a34", "9a553c")
    air = [d.stone("8fb0ac", "9ab8b1", "87a8a6"), d.stone("a5c0b5", "b0c8ba", "9cb8af"), d.stone("bccfbe", "c6d6c4", "b3c8b8")]
    deep = [d.stone("2f6474", "296070", "356b79"), d.stone("26546a", "214c62", "2c5c70"), d.stone("1f4459", "1b3d51", "254c60")]
    skin, shade = d.stone("cfa67f", "c79d77", "d6af8a"), d.stone("a47856", "9c7150")
    beard, lock, dark_lock = d.stone("d5ddd2", "c9d4cb", "e0e5da"), d.stone("9fb9af", "93b0a7"), d.stone("5f8883", "557e7a")
    steel, green, moss = d.stone("aab8b9", "b7c3c2", "9eadb0"), d.stone("5f9480", "559077", "6a9e89"), d.stone("2f6652", "2a5d4a", "357059")
    cloak, fold, ink = d.stone("245159", "1f4a53", "2a5860"), d.stone("183a45", "14333d"), d.stone("1a2429", "20292e")
    white = d.stone("ece7d8", "e4ddcb", "f3efe3")
    half = FLOOR / 2
    square = lambda reach, stone: d.shape([(-reach, -reach), (reach, -reach), (reach, reach), (-reach, reach)], stone)
    for reach, stone in ((half - 0.04, navy), (half - 0.25, cream)):
        square(reach, stone)
    wave_scroll(d, half - 0.55, 0.62, cream, teal, navy)
    for reach, stone in ((half - 0.98, navy), (half - 1.12, gold), (half - 1.26, navy), (half - 1.36, cream)):
        square(reach, stone)
    for k in range(4):
        turn = math.pi / 4 + k * math.pi / 2
        out = 5.05
        x, y = out * math.cos(turn), out * math.sin(turn)
        shell(d, x, y, turn - math.pi / 2, 0.72, rust, gold)
    big = 4.28
    for reach, stone in ((big, navy), (big - 0.14, gold), (big - 0.3, navy), (big - 0.42, foam), (big - 0.52, air[0])):
        d.disc(0, 0, reach, reach, stone)
    inner = big - 0.52
    for k in range(24):
        a, b = math.tau * k / 24, math.tau * (k + 0.5) / 24
        if math.sin((a + b) / 2) > -0.3:
            d.shape([(0, 1.5), (inner * math.cos(a), inner * math.sin(a)), (inner * math.cos(b), inner * math.sin(b))], air[1])
    d.disc(0, 1.55, 1.62, 1.62, air[2])
    d.disc(0, 1.55, 1.5, 1.5, gold)
    d.disc(0, 1.55, 1.4, 1.4, air[2])

    torso = curve([(-0.45, 0.95), (-1.05, 0.72), (-1.55, 0.3), (-1.62, -0.4), (-1.35, -1.2), (-1.3, -2.6)])
    d.shape([*torso, *mirrored(torso)[::-1]], cloak)
    for side in (-1, 1):
        for a, b in (((1.0, 0.6), (1.32, -0.6)), ((1.28, 0.35), (1.5, -0.35)), ((1.1, -0.4), (1.12, -1.7))):
            d.stroke([(side * a[0], a[1]), (side * (a[0] + b[0]) / 2 + side * 0.08, (a[1] + b[1]) / 2), (side * b[0], b[1])], 0.07, 0.12, fold)
    chest = curve([(-0.42, 0.85), (-0.86, 0.5), (-0.98, -0.3), (-0.86, -1.2), (-0.92, -2.4)])
    d.shape([*chest, *mirrored(chest)[::-1]], ink)
    for row in range(15):
        y = 0.72 - row * 0.21
        reach = 0.5 + min(row, 3) * 0.13
        count = round(reach / 0.15)
        for k in range(-count, count + 1):
            x = (k + 0.5 * (row % 2)) * 0.29
            if abs(x) < reach + 0.02:
                d.disc(x, y, 0.125, 0.15, steel if row < 4 else green if row < 8 else moss)
    d.stroke([(-0.9, 0.42), (-0.5, 0.18), (0.0, 0.08), (0.5, 0.18), (0.9, 0.42)], 0.14, 0.14, gold)

    horn_arm = [(-1.3, 0.35), (-1.95, -0.35), (-2.2, -0.05), (-2.05, 0.55)]
    d.stroke(horn_arm, 0.72, 0.36, fold)
    d.stroke(horn_arm, 0.58, 0.26, cloak)
    d.stroke([(-2.16, 0.0), (-2.05, 0.5)], 0.3, 0.26, gold)
    spire = curve([(-1.62, 0.62), (-1.75, 1.0), (-2.15, 1.6), (-2.75, 2.05), (-3.05, 1.75), (-2.75, 1.1), (-2.2, 0.68), (-1.78, 0.44)])
    d.shape(spire, white)
    d.disc(-2.72, 1.66, 0.28, 0.46, rust, -0.75)
    d.disc(-2.68, 1.62, 0.17, 0.33, ink, -0.75)
    for a, b in (((-1.68, 0.8), (-1.86, 0.5)), ((-1.86, 1.12), (-2.18, 0.7)), ((-2.1, 1.44), (-2.5, 0.94))):
        d.stroke([a, ((a[0] + b[0]) / 2 - 0.06, (a[1] + b[1]) / 2 - 0.02), b], 0.07, 0.07, rust)
    d.disc(-2.02, 0.64, 0.23, 0.19, skin, 0.4)
    for k in range(4):
        d.disc(-2.16 + k * 0.1, 0.74 - k * 0.03, 0.045, 0.13, shade if k % 2 else skin, 0.5)
    far_arm = [(1.3, 0.35), (1.95, -0.2), (2.35, 0.25), (2.55, 0.95)]
    d.stroke(far_arm, 0.72, 0.36, fold)
    d.stroke(far_arm, 0.58, 0.26, cloak)
    d.stroke([(2.42, 0.45), (2.52, 0.85)], 0.3, 0.26, gold)
    d.disc(2.6, 1.12, 0.2, 0.24, skin, -0.2)
    for k, lean in enumerate((0.5, 0.2, -0.05, -0.3)):
        x = 2.5 + k * 0.09
        d.stroke([(x, 1.2), (x - lean * 0.45, 1.62 - 0.06 * abs(k - 1.5))], 0.1, 0.07, skin)
    d.stroke([(2.74, 1.1), (2.95, 1.32)], 0.1, 0.07, skin)

    for side in (-1, 1):
        for reach, fall, stone in ((0.95, 0.35, dark_lock), (0.8, 0.1, lock), (0.66, -0.05, beard)):
            d.stroke([(side * 0.36, 2.0), (side * (reach - 0.2), 1.5), (side * (reach - 0.3), 1.05), (side * reach, fall + 0.35), (side * (reach + 0.18), fall)], 0.3, 0.08, stone)
    d.shape(curve([(-0.45, 1.95), (-0.45, 1.5), (-0.3, 1.18), (0.0, 1.05), (0.3, 1.18), (0.45, 1.5), (0.45, 1.95)]), skin)
    for k, (root, foot, tip) in enumerate(((0.42, 0.62, -0.1), (0.36, 0.48, -0.5), (0.28, 0.3, -0.85), (0.16, 0.14, -1.1), (0.0, 0.0, -1.25))):
        for side in (-1, 1):
            bend = 0.12 if k % 2 else -0.1
            d.stroke([(side * root, 1.42 - k * 0.045), (side * (foot + 0.06), 0.85), (side * (foot + bend), 0.3), (side * foot * 0.9, tip)], 0.24, 0.07, (lock, beard, dark_lock, beard, lock)[k])
    d.stroke([(-0.33, 1.3), (-0.15, 1.36), (0.0, 1.4), (0.15, 1.36), (0.33, 1.3)], 0.13, 0.13, beard)
    d.stroke([(-0.12, 1.26), (0.0, 1.24), (0.12, 1.26)], 0.055, 0.055, rust)
    for side in (-1, 1):
        d.disc(side * 0.19, 1.74, 0.1, 0.06, foam)
        d.disc(side * 0.19, 1.74, 0.045, 0.055, navy)
        d.stroke([(side * 0.07, 1.84), (side * 0.2, 1.88), (side * 0.34, 1.82)], 0.07, 0.05, ink)
    d.shape([(-0.045, 1.78), (0.03, 1.8), (0.09, 1.5), (-0.06, 1.48)], shade)
    helm = curve([(-0.52, 1.78), (-0.52, 2.15), (-0.32, 2.5), (0.0, 2.62), (0.32, 2.5), (0.52, 2.15), (0.52, 1.78)])
    d.shape([*helm, (0.4, 1.94), (0.0, 2.02), (-0.4, 1.94)], steel)
    d.stroke([(-0.5, 1.9), (-0.25, 2.05), (0.0, 2.09), (0.25, 2.05), (0.5, 1.9)], 0.13, 0.13, gold)
    d.stroke([(0, 2.1), (0, 2.6)], 0.1, 0.1, gold)
    for k in range(-3, 4):
        side = 1 if k >= 0 else -1
        x = k * 0.17
        root = 2.62 - 0.045 * k * k
        high = 0.72 - 0.05 * k * k
        curl = [(x, root), (x * 1.5, root + high * 0.62), (x * 1.75 + side * 0.13, root + high), (x * 1.75 + side * 0.33, root + high * 0.86), (x * 1.75 + side * 0.3, root + high * 0.62)]
        d.stroke(curl, 0.24, 0.1, teal)
        d.stroke(curl, 0.14, 0.06, foam)

    for row, (level, tall, stone) in enumerate(((-1.35, 0.42, deep[0]), (-1.95, 0.42, deep[1]), (-2.6, 0.42, deep[2]))):
        reach = math.sqrt(max(0.0, inner ** 2 - level ** 2))
        count = 6 - row
        step = 2 * reach / count
        d.shape([(x, y) for x, y in ring(0, 0, inner, inner, steps=240) if y < level + 0.02], stone)
        for k in range(count):
            side = -1 if k < count / 2 else 1
            x = -reach + step * (k + 0.5)
            lift = [(x - side * step * 0.55, level - 0.02), (x - side * step * 0.15, level + tall * 0.55), (x + side * step * 0.14, level + tall), (x + side * step * 0.36, level + tall * 0.75), (x + side * step * 0.3, level + tall * 0.4)]
            if max(math.hypot(*p) for p in lift) < inner:
                d.shape([*curve(lift), (x + side * step * 0.2, level + tall * 0.2), (x + side * step * 0.5, level - 0.02)], stone)
                d.stroke(lift, 0.07, 0.13, foam)
    for x, y, turn, long in ((-1.35, -2.3, 0.12, 0.95), (1.4, -2.3, math.pi - 0.12, 0.95), (0.0, -3.05, 0.0, 1.05)):
        fish(d, x, y, turn, long, gold, rust, foam, ink)
    return d, Wear(lost=0.006, edge=0.25, dirt=0.24, stone_size=0.078, joint=0.17, seed=3914)


def shield(shrink):
    sides = [(1.75, 2.15), (1.75, 0.3), (1.52, -0.65), (0.95, -1.5), (0.0, -2.2)]
    side = [(1.75, 2.15), *curve(sides[1:], 12)]
    out = [(x * (1 - shrink / 1.75), y * (1 - shrink / 2.17)) for x, y in side]
    return [*out, *mirrored(out)[::-1]]


def star(points, reach, waist, x=0.0, y=0.0, turn=0.0):
    return [(x + (reach if k % 2 == 0 else waist) * math.sin(turn + math.pi * k / points), y + (reach if k % 2 == 0 else waist) * math.cos(turn + math.pi * k / points)) for k in range(2 * points)]


def facets(d, points, x, y, light, dark):
    """A pointed shape cut into halves of two tones about its middle, as an inlayer cuts a star."""
    for k, (a, b) in enumerate(zip(points, [*points[1:], points[0]], strict=True)):
        d.shape([(x, y), a, b], light if k % 2 else dark)


def arms(field, *charge):
    d = Drawing(1024, ARMS_WIDE, ARMS_DEEP)
    dark, pale = d.stone("4a4742", "545049", "403e3a"), d.stone("cfc7b4", "c5bda9", "d8d1c0")
    d.shape(shield(0.0), dark)
    d.shape(shield(0.13), pale)
    d.shape(shield(0.27), dark)
    ground = d.stone(*field)
    d.shape(shield(0.33), ground)
    return d, dark, ground, [d.stone(*tones) for tones in charge]


def worn(seed, **more):
    return Wear(**({"lost": 0.02, "edge": 0.3, "fade": 0.22, "dirt": 0.24, "cut": True, "stone_size": 0.19, "joint": 0.05, "mortar": (120, 114, 103), "seed": seed} | more))


GOLD, GOLD_DARK = ("c4a058", "b8944c", "cfad68"), ("9c7a38", "927033", "a68442")
SILVER, SILVER_DARK = ("d2d1c8", "c6c6be", "dcdad0"), ("a3a5a0", "989b97", "adaea8")


def eketta():
    d, dark, _, (gold, shade, light, steel) = arms(("41607f", "3a5875", "4a6a89"), GOLD, GOLD_DARK, SILVER, SILVER_DARK)
    blade = [(0.0, -0.62), *curve([(0.25, -0.62), (0.17, 0.1), (0.36, 0.72), (0.0, 1.62)], 14)]
    d.shape(blade, steel)
    d.shape(mirrored(blade), light)
    d.shape([(-0.075, -1.42), (0.075, -1.42), (0.095, -0.7), (-0.095, -0.7)], dark)
    guard = [*curve([(0.0, -0.76), (0.3, -0.76), (0.52, -0.62), (0.66, -0.3)], 10), *curve([(0.5, -0.34), (0.36, -0.5), (0.2, -0.56), (0.0, -0.56)], 10)]
    d.shape(guard, shade)
    d.shape(mirrored(guard), gold)
    d.disc(0.0, -1.5, 0.15, 0.15, gold)
    for k in range(-3, 4):
        if k:
            x, y = 1.02 * math.sin(k * 0.62), 0.46 + 1.02 * math.cos(k * 0.62)
            facets(d, star(5, 0.23, 0.095, x, y), x, y, light, steel)
    return d, worn(104201, fade=0.38)


def noirins():
    d, _, _, (light, dark) = arms(("7c3a37", "713330", "87433e"), SILVER, SILVER_DARK)
    facets(d, star(8, 0.98, 0.4, 0, 0.4, math.pi / 8), 0, 0.4, dark, light)
    facets(d, star(8, 1.3, 0.34, 0, 0.4), 0, 0.4, light, dark)
    return d, worn(104206, lost=0.035, fade=0.3)


def tarma():
    d, dark, ground, (light, shade, slate) = arms(("47674a", "3f5e43", "517252"), GOLD, GOLD_DARK, ("5b6167", "656b70"))
    d.shape([(-0.78, -0.85), (0.78, -0.85), (0.62, -0.5), (-0.62, -0.5)], shade)
    d.shape([(-0.56, -0.5), (0.56, -0.5), (0.47, 0.95), (-0.47, 0.95)], light)
    d.shape([(0.2, -0.5), (0.56, -0.5), (0.47, 0.95), (0.18, 0.95)], shade)
    d.shape([(-0.68, 0.95), (0.68, 0.95), (0.68, 1.2), (-0.68, 1.2)], light)
    for k in range(4):
        x = -0.68 + k * 0.3866
        d.shape([(x, 1.2), (x + 0.2, 1.2), (x + 0.2, 1.46), (x, 1.46)], light if k < 3 else shade)
    d.shape([(-0.2, -0.5), (0.2, -0.5), *[(0.2 * math.cos(a * math.pi / 10), 0.0 + 0.24 * math.sin(a * math.pi / 10)) for a in range(11)]], dark)
    for x, y in ((-0.18, 0.62), (0.2, 0.62)):
        d.shape([(x - 0.06, y - 0.17), (x + 0.06, y - 0.17), (x + 0.06, y + 0.12), (x, y + 0.2), (x - 0.06, y + 0.12)], dark)
    for side in (-1, 1):
        facets(d, star(5, 0.26, 0.105, side * 1.03, 0.35), side * 1.03, 0.35, light, shade)
    return d, worn(104207, lost=0.008, fade=0.12)


def orros():
    d, _, _, (blue, deep, light, dark) = arms(("b8934c", "ab8743", "c29e58"), ("456f8e", "3d6683", "4e7a99"), ("2f4f69", "294861"), SILVER, SILVER_DARK)
    facets(d, [(0, 1.75), (0.98, 0.35), (0, -1.35), (-0.98, 0.35)], 0, 0.35, blue, deep)
    d.shape([(0, 1.2), (0.62, 0.35), (0, -0.72), (-0.62, 0.35)], dark)
    d.shape([(0, 1.05), (0.52, 0.35), (0, -0.57), (-0.52, 0.35)], light)
    facets(d, star(5, 0.36, 0.15, 0, 0.35), 0, 0.35, blue, deep)
    for x, y in ((-1.02, 1.36), (1.02, 1.36), (-0.88, -0.62), (0.88, -0.62)):
        facets(d, [(x, y + 0.3), (x + 0.19, y), (x, y - 0.3), (x - 0.19, y)], x, y, blue, deep)
    return d, worn(104228, lost=0.012, fade=0.05, dirt=0.14)


def hyarrs():
    d, _, _, (light, dark, gold) = arms(("65516f", "5c4966", "6f5b79"), SILVER, SILVER_DARK, GOLD)
    far = [*curve([(0.1, 0.36), (0.3, 1.0), (0.62, 1.36), (1.2, 1.66)], 14), *curve([(1.02, 1.12), (0.86, 0.72), (0.6, 0.36), (0.34, 0.08)], 14)]
    near = [*curve([(-0.22, 0.42), (-0.34, 1.02), (-0.68, 1.42), (-1.2, 1.7)], 14), *curve([(-1.1, 1.1), (-0.88, 0.62), (-0.4, 0.2), (0.1, 0.0)], 14)]
    body = [*curve([(-0.78, 0.36), (-0.6, 0.56), (-0.34, 0.5), (0.1, 0.4)], 12), *curve([(0.4, 0.3), (0.66, 0.16), (0.8, 0.1), (1.14, 0.12)], 12),
            (1.0, -0.02), (1.1, -0.18), *curve([(0.66, -0.12), (0.2, -0.16), (-0.36, -0.06), (-0.62, 0.24)], 14)]
    d.shape(far, dark)
    d.shape(body, light)
    d.shape(near, light)
    d.shape([(-0.76, 0.42), (-1.06, 0.24), (-0.66, 0.24)], gold)
    for y, reach in ((-0.62, 1.22), (-1.02, 0.94), (-1.42, 0.58)):
        crest = [(reach * (k / 24 - 1), y + 0.13 * math.cos(math.pi * reach * (k / 24 - 1) / 0.32)) for k in range(49)]
        d.shape([*crest, *[(x, low - 0.17) for x, low in crest[::-1]]], light if y > -1.0 else dark)
    return d, worn(108501, fade=0.45)


def emeries():
    d, _, _, (slate, deep, light) = arms(("a8875a", "9c7c50", "b39365"), ("56685f", "4d5f57", "5f7268"), ("3c4b44", "36443e"), SILVER)
    for y in (0.95, 0.05, -0.85):
        for side in (-1, 1):
            inner = [(0, y + 0.42), (side * 1.36, y - 0.5), (side * 1.36, y - 0.88), (0, y + 0.04)]
            d.shape(inner, slate if side < 0 else deep)
    keep = Drawing(1024, ARMS_WIDE, ARMS_DEEP)
    keep.shape(shield(0.33), 1)
    whole, _, _, _ = arms(("a8875a",), ("56685f",), ("3c4b44",), SILVER)
    d.image.paste(whole.image, mask=keep.image.convert("L").point(lambda v: 0 if v else 255))
    for x in (-0.8, 0.0, 0.8):
        facets(d, star(5, 0.21, 0.085, x, 1.58), x, 1.58, light, light)
    return d, worn(108502, lost=0.02, dirt=0.78)


def foros():
    d, _, _, (light, dark, gold) = arms(("7a4540", "703d39", "854e48"), SILVER, SILVER_DARK, GOLD)
    facets(d, star(12, 1.18, 0.62, 0, 0.42), 0, 0.42, light, dark)
    d.disc(0, 0.42, 0.52, 0.52, gold)
    cracks = (([(0.2, 0.3), (0.7, 1.1), (1.1, 1.6), (1.5, 2.3)], 0.07), ([(0.2, 0.3), (-0.5, 0.9), (-0.9, 1.6), (-0.8, 2.3)], 0.055), ([(0.2, 0.3), (-0.6, -0.1), (-1.2, -0.2), (-1.9, 0.2)], 0.08),
              ([(0.2, 0.3), (0.1, -0.6), (0.4, -1.3), (0.3, -2.3)], 0.07), ([(0.2, 0.3), (1.0, 0.1), (1.9, -0.2)], 0.05), ([(-0.6, -0.1), (-0.7, -0.9), (-0.9, -1.6)], 0.04), ([(0.7, 1.1), (1.3, 0.8), (1.9, 0.9)], 0.04),
              ([(-0.5, 0.9), (-1.2, 1.0), (-1.9, 1.3)], 0.045))
    return d, worn(108503, lost=0.11, edge=0.6, fade=0.3, cracks=cracks)


PARTS = {"ulmo-floor-mosaic": ulmo, "arnor-arms-eketta": eketta, "arnor-arms-noirins": noirins, "arnor-arms-tarma": tarma, "arnor-arms-orros": orros,
         "arnor-arms-hyarrs": hyarrs, "arnor-arms-emeries": emeries, "arnor-arms-foros": foros}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--only", choices=PARTS)
    parser.add_argument("--out", type=Path, default=OUT_DIR)
    given = parser.parse_args()
    given.out.mkdir(parents=True, exist_ok=True)
    for name, draw in PARTS.items():
        if given.only in (None, name):
            drawing, wear = draw()
            for file, picture in pictures(name, *lay(drawing, wear)).items():
                picture.save(given.out / file, optimize=True)
            (given.out / f"{name}.glb").write_bytes(sheet(name, drawing.wide, drawing.deep))
            print(name, drawing.wide, drawing.deep)


if __name__ == "__main__":
    main()
