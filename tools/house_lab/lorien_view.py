from __future__ import annotations

import argparse
import base64
import json
import math
import random

import numpy as np

from tools.house_lab import lorien_parts as parts

FOLDER = "house_parts/lorien/"
HIGH = 18.0
DECK = (0.0, HIGH, -parts.CELL)
STRETCHES = 29
WALL_AT = STRETCHES * parts.WALL_LONG / math.tau
TREE_TURN = math.radians(200.0)
UPPER_STEPS = 46
STRAIGHT_FROM = 1.98
RAIL_IN = 0.17
FLETS = ((0.0, 0.0, 0.0, 1.0), (33.0, -47.0, 2.3, 0.8), (40.0, 37.0, 0.82, 0.8), (-35.0, 41.0, -0.7, 0.75), (-54.0, 8.0, -1.42, 0.56))
NEAR_TO, MID_TO, WALL_NEAR = 48.0, 130.0, 75.0
ROAD = (92.6, 96.4)
SLOPE_FROM, SLOPE_TO, FOREST_FLOOR = 97.0, 172.0, -30.0
FOREST_FROM, FOREST_TO, PICTURES_TO, FOREST_GAP, OUTER = 124.0, 292.0, 1080.0, 15.0, 9000.0
RIVER = ((-3600.0, 760.0), (-2000.0, 900.0), (-1000.0, 590.0), (-430.0, 440.0), (-60.0, 520.0), (300.0, 560.0), (560.0, 780.0), (900.0, 1400.0), (1700.0, 2300.0), (3400.0, 3600.0))
RIVER_HALF, RIVER_LEVEL = 38.0, -46.0
MEADOW_TURN, MEADOW_WIDE, LANE_WIDE = 0.215, 0.23, 7.5
LANE = ((6.9, -12.5), (62.0, 240.0))
REACH, SPACING = 170.0, 1.7
VIEWS = (
    "deck:5.8,-22.6,-0.6,19.6,-6.5,110,18.0",
    "deck-out:0.6,-22.2,8,9.5,-90,110,18.0",
    "deck-river:6.9,-12.5,62,6,240,60,18.0",
    "crown-below:3.2,-19.5,-2.5,27.5,-7.5,120,18.0",
    "leaves:%s",
    "ground-far:14,-58,-1,17,-8,150,0",
    "lawn:7,-40,3,0.2,-30,130,-0.35",
    "wall-outside:-21,-91.5,6,0.2,-80,110,0",
    "wall-out:0,-73.6,-38,-2,-190,110,1.2",
    "wall-top:8,-73.4,-9,7.4,-76,110,1.2",
    "above:-34,-128,4,8,14,110,72",
)


def piece(name, at, turn=0.0, scale=(1.0, 1.0, 1.0), **more):
    return {"file": FOLDER + name, "at": [round(float(v), 4) for v in at], "turn": round(turn, 5), "mid": [0.0, 0.0, 0.0], "scale": [round(float(v), 4) for v in scale], **more}


def stairs():
    out = []
    first = math.radians(50.0) - parts.STEP_TURN / 2
    count = round((HIGH - STRAIGHT_FROM) / parts.STEP_RISE)
    turn = first
    level = HIGH - parts.STEP_RISE
    for _ in range(count):
        turn += parts.STEP_TURN if out else parts.STEP_TURN / 2
        out.append(piece("flet-step", (0.0, level, 0.0), math.pi / 2 - turn))
        level -= parts.STEP_RISE
    turn += parts.STEP_TURN / 2
    run = 3.7 * parts.STEP_TURN
    back = np.array((math.cos(turn), math.sin(turn)))
    gone = run / 2
    while level > -0.05:
        out.append(piece("flet-step-straight", (back[0] * gone, level, back[1] * gone), math.pi / 2 - turn))
        level -= parts.STEP_RISE
        gone += run
    turn, level = -math.radians(50.0) - parts.STEP_TURN / 2, HIGH + parts.STEP_RISE
    for _ in range(UPPER_STEPS):
        out.append(piece("flet-step", (0.0, level, 0.0), math.pi / 2 - turn))
        turn -= parts.STEP_TURN
        level += parts.STEP_RISE
    return out


def rail_run(a, b, posts=(True, True)):
    a, b = np.array(a, float), np.array(b, float)
    long = float(np.linalg.norm(b - a))
    count = max(1, round(long / parts.RAIL_LONG))
    way = (b - a) / long
    turn = math.atan2(-way[1], way[0])
    out = []
    for i in range(count):
        middle = a + (b - a) * (i + 0.5) / count
        out.append(piece("flet-rail", (middle[0], HIGH, middle[1]), turn, (long / count / parts.RAIL_LONG, 1.0, 1.0)))
    for i in range(count + 1):
        if (i == 0 and not posts[0]) or (i == count and not posts[1]):
            continue
        at = a + (b - a) * i / count
        out.append(piece("flet-rail-post", (at[0], HIGH, at[1]), turn))
    return out


def rails():
    half, cut = parts.DECK_HALF - RAIL_IN, parts.DECK_CUT
    b = half - cut + 0.07
    z0 = DECK[2]
    ring = [(parts.GALLERY_HALF - 0.1, half), (b, half), (half, b), (half, -b), (b, -half), (-b, -half), (-half, -b), (-half, b), (-b, half), (-parts.GALLERY_HALF + 0.1, half)]
    out = []
    for i in range(len(ring) - 1):
        (xa, za), (xb, zb) = ring[i], ring[i + 1]
        out += rail_run((xa, z0 + za), (xb, z0 + zb), (True, i == len(ring) - 2))
    side = parts.GALLERY_HALF - 0.1
    for way in (-1, 1):
        out += rail_run((way * side, z0 + half), (way * side, -3.75), (False, True))
    return out


def wall_level(z):
    line = parts.PROFILE
    return float(np.interp(z, [p[0] for p in line], [p[1] for p in line]))


def land_level(x, z):
    far = math.hypot(x, z)
    here = far - WALL_AT
    first, last = parts.EDGE_IN, parts.EDGE_OUT
    if first < here < last:
        return min(wall_level(min(last, max(first, here + step))) for step in (-SPACING, 0.0, SPACING)) - 0.35
    swell = 0.35 * math.sin(x / 11.0 + 0.4) * math.sin(z / 13.0) + 0.12 * math.sin(x / 4.3) * math.cos(z / 5.1)
    away = min(1.0, max(0.0, far - 9.0) / 8.0) * min(1.0, max(0.0, min(abs(here - first), abs(here - last)) - 2.6) / 6.0)
    share = min(1.0, max(0.0, (far - SLOPE_FROM) / (SLOPE_TO - SLOPE_FROM)))
    return swell * away - 0.03 + FOREST_FLOOR * share * share * (3.0 - 2.0 * share)


def flet_sets():
    near = [piece("mallorn-bole", (0, -0.1, 0), TREE_TURN), piece("mallorn-crown", (0, -0.1, 0), TREE_TURN, wear="sprays"), piece("mallorn-sprays", (0, -0.1, 0), TREE_TURN, wear="sprays"),
            piece("flet-limbs", (0, HIGH, 0)), piece("flet-boughs", (0, HIGH, 0)), piece("flet-bough-sprays", (0, HIGH, 0), wear="sprays"), piece("flet-deck", DECK), piece("flet-gallery", (0, HIGH, 0))] + stairs() + rails()
    for i, spot in enumerate(parts.bough_points()):
        p = (spot[0], spot[1] + HIGH - 0.05, spot[2])
        near += [piece("flet-lamp", p), piece("flet-crystal", p, wear="crystal")] if i < 2 else [piece("flet-chime", p)]
    whole = {kind: [piece("flet-" + kind, (0, HIGH, 0)), piece("mallorn-crown-" + kind, (0, -0.1, 0), TREE_TURN, wear=wear)] for kind, wear in (("mid", "mass"), ("far", "mallorn"))}
    return {"near": near, **whole, "near_to": NEAR_TO, "mid_to": MID_TO, "stand": [[x, round(land_level(x, z), 3), z, turn, size] for x, z, turn, size in FLETS]}


def wall(rng):
    out, last = [], ""
    kinds = []
    for i in range(STRETCHES):
        last = rng.choice([k for k in "abcd" if k != last and (i < STRETCHES - 1 or k != kinds[0])])
        kinds.append(last)
    for i, kind in enumerate(kinds):
        turn = math.pi + math.tau * i / STRETCHES
        more = {"bend": round(WALL_AT, 5)}
        out.append(piece("rampart-" + kind, (0, 0, 0), turn, wear="turf", far=FOLDER + "rampart-%s-far" % kind, switch=WALL_NEAR, **more))
        if min(i, STRETCHES - i) <= 2:
            out.append(piece("rampart-blades-" + kind, (0, 0, 0), turn, wear="blades", **more))
    return out


def ease(value, low, high):
    share = np.clip((np.asarray(value, float) - low) / (high - low), 0.0, 1.0)
    return share * share * (3.0 - 2.0 * share)


def river_line():
    points = np.array(RIVER)
    padded = np.vstack([2 * points[0] - points[1], points, 2 * points[-1] - points[-2]])
    out = []
    for a, b, c, d in zip(padded, padded[1:], padded[2:], padded[3:], strict=False):
        steps = max(2, round(float(np.linalg.norm(c - b)) / 30.0))
        for t in np.arange(steps) / steps:
            out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array([*out, points[-1]])


def river_off(x, z, line):
    x, z = np.asarray(x, float), np.asarray(z, float)
    best = np.full(x.shape, 1e9)
    for a, b in zip(line[:-1], line[1:], strict=True):
        way = b - a
        t = np.clip(((x - a[0]) * way[0] + (z - a[1]) * way[1]) / float(way @ way), 0.0, 1.0)
        best = np.minimum(best, np.hypot(x - a[0] - way[0] * t, z - a[1] - way[1] * t))
    return best


def meadow(x, z, start=205.0):
    """The open meadow that falls from the foot of the hill to the river, as seen from the deck: 1 inside, 0 outside."""
    far = np.hypot(x, z)
    away = np.abs(np.arctan2(x, z) - MEADOW_TURN) + 0.03 * np.sin(far / 31.0) + 0.02 * np.sin(far / 13.0 + 1.0)
    return ease(MEADOW_WIDE - away, 0.0, 0.07) * ease(far, start, start + 85.0) * (1.0 - ease(far, 640, 760))


def valley(x, z, off):
    far = np.hypot(x, z)
    rolls = 7.0 * np.sin(x / 113 + 1.3) * np.sin(z / 141 + 0.4) + 5.0 * np.sin((0.8 * x + 0.6 * z) / 71 + 2.0) + 11.0 * np.sin(x / 330 + 0.5) * np.cos(z / 290 + 0.9) - 4.0
    hills = 34.0 * np.sin(x / 1130 + 2.1) * np.sin(z / 960 + 0.7) + 16.0 * np.sin((x - 0.7 * z) / 520)
    ground = FOREST_FLOOR + rolls * ease(far, 225, 460) + hills * ease(far, 900, 2300)
    share = np.maximum(np.exp(-(off / 190.0) ** 2) * ease(far, 250, 420), 0.92 * meadow(x, z))
    return ground * (1 - share) + (RIVER_LEVEL - 1.5 + 3.0 * np.minimum(off / 62.0, 3.0)) * share


def packed(rows):
    return base64.b64encode(np.round(np.array(rows, float)).astype("<i2").tobytes()).decode("ascii")


def forest(line):
    rng = np.random.default_rng(1224)
    steps = math.ceil(PICTURES_TO / FOREST_GAP / 0.866)
    j, i = np.meshgrid(np.arange(-steps, steps + 1), np.arange(-steps, steps + 1), indexing="ij")
    x = ((i + 0.5 * (j % 2)) * FOREST_GAP).ravel() + rng.uniform(-6, 6, i.size)
    z = (j * FOREST_GAP * 0.866).ravel() + rng.uniform(-6, 6, i.size)
    far = np.hypot(x, z)
    off = river_off(x, z, line)
    stay = (far > FOREST_FROM + 16 * rng.random(far.size)) & (far < PICTURES_TO) & (off > RIVER_HALF + 14 + 26 * rng.random(far.size)) & ((far < 620) | (rng.random(far.size) < 0.8))
    stay &= np.random.default_rng(7).random(far.size) > 0.97 * meadow(x, z, 60.0)
    x, z, far, off = x[stay], z[stay], far[stay], off[stay]
    size = np.where(far < 165, rng.uniform(0.42, 0.62, far.size), rng.uniform(0.6, 0.98, far.size)) * np.where(far > 620, 1.1, 1.0)
    inner = np.array([land_level(a, b) for a, b in zip(x[far < 172], z[far < 172], strict=True)])
    level = valley(x, z, off) - 0.3
    level[far < 172] = inner - 0.2
    turn, tone = rng.uniform(0, math.tau, far.size), rng.random(far.size)
    rows = np.stack([x * 20, level * 20, z * 20, turn * 1000, size * 1000, tone * 1000], axis=1)
    near, middle = far < 190, (far >= 190) & (far < FOREST_TO)
    groups = []
    for name, held in (("1", near), ("2", middle)):
        for wear, low, high in (("mallorn", 0.0, 0.5), ("mallorn_deep", 0.5, 0.78), ("mallorn_green", 0.78, 1.01)):
            chosen = packed(rows[held & (tone >= low) & (tone < high)])
            worn = (("mallorn-wood-trunk", "mallorn"), ("mallorn-wood-crown", wear.replace("mallorn", "mass"))) if name == "1" else ()
            groups += [{"file": FOLDER + file, "wear": own, "rows": chosen} for file, own in worn] or [{"file": "props/meshy-trees-1119/Tree_Mallorn_LOD2", "wear": wear, "rows": chosen}]
    return {"groups": groups, "pictures": packed(rows[far >= FOREST_TO]), "picture": FOLDER + "mallorn-far"}


def sheet(line):
    rings = [165.0 * (OUTER / 165.0) ** (i / 52) for i in range(53)]
    steps = 224
    turn = math.tau * np.arange(steps + 1) / steps
    x, z = (np.array([[r * f(t) for t in turn] for r in rings]) for f in (math.sin, math.cos))
    far, off = np.hypot(x, z), river_off(x, z, line)
    open_ = ease(off, RIVER_HALF + 18, RIVER_HALF + 70)
    leafy = ease(far, PICTURES_TO - 130, PICTURES_TO - 20)
    level = valley(x, z, off) - 0.7 + 20.5 * leafy * open_ + 70.0 * (far / OUTER) ** 2
    return {"steps": steps, "rings": [round(r, 2) for r in rings], "level": packed(level.ravel() * 20), "leafy": packed((leafy * open_).ravel() * 1000)}


def ribbon(line):
    way = np.gradient(line, axis=0)
    side = np.stack([way[:, 1], -way[:, 0]], axis=1) / np.linalg.norm(way, axis=1)[:, None]
    half = RIVER_HALF * (1.0 + 0.16 * np.sin(np.arange(len(line)) * 0.9))[:, None]
    lift = 70.0 * (np.hypot(line[:, 0], line[:, 1]) / OUTER) ** 2
    return [[round(float(v), 2) for v in (*a, RIVER_LEVEL + 0.5 + up, *b)] for a, b, up in zip(line - side * half, line + side * half, lift, strict=True)]


def free_spots(rng, count, reach, taken, gap):
    out = []
    for _ in range(40 * count):
        r, t = reach[0] + (reach[1] - reach[0]) * rng.random() ** 0.6, rng.uniform(0, math.tau)
        x, z = r * math.sin(t), r * math.cos(t)
        if all(math.hypot(x - a, z - b) > keep for a, b, keep in taken) and all(math.hypot(x - a, z - b) > gap for a, b in out) and trodden(x, z) < 0.05:
            out.append((x, z))
            if len(out) == count:
                break
    return out


def grove(rng):
    taken = [(x, z, 13.0 * size + 3.0) for x, z, _, size in FLETS] + [(x - 16 * size * math.sin(turn), z - 16 * size * math.cos(turn), 9.0 * size + 4.0) for x, z, turn, size in FLETS] + [(14.0, -58.0, 8.0), (6.0, -40.0, 9.0), (3.0, -50.0, 9.0), (8.0, -68.0, 9.0)]
    near, far = [], []
    for x, z in free_spots(rng, 34, (18.0, 62.0), taken, 8.0):
        ahead = z < -12.0
        size = rng.uniform(0.3, 0.56) if ahead or rng.random() < 0.3 else rng.uniform(0.6, 0.95)
        lane = np.array(LANE)
        way = (lane[1] - lane[0]) / np.linalg.norm(lane[1] - lane[0])
        open_ = abs((x - lane[0, 0]) * way[1] - (z - lane[0, 1]) * way[0]) < LANE_WIDE and z > lane[0, 1]
        at, turn = [round(x, 2), round(land_level(x, z) - 0.15, 3), round(z, 2)], round(rng.uniform(0, math.tau), 3)
        if open_:
            continue
        if math.hypot(x, z + 34.0) < 38.0:
            near.append((at, turn, size))
        else:
            far.append((at, turn, size))
    kinds = (("mallorn-grove-trunk", "mallorn"), ("mallorn-grove-crown", "mass"), ("mallorn-grove-sprays", "sprays")), (("mallorn-wood-trunk", "mallorn"), ("mallorn-wood-crown", "mass"))
    return [piece(name, at, turn, (size, size, size), wear=wear) for spots, worn in zip((near, far), kinds, strict=True) for name, wear in worn for at, turn, size in spots]


def flowers(rng):
    kinds = ("lcplants_elanor_clump", "lcplants_niphredil_clump", "lcplants_elanor_niphredil_carpet")
    out = []
    for at_x, at_z, wide, count in ((3.0, -31.0, 9.0, 16), (14.0, -47.0, 9.0, 20), (4.0, -46.0, 8.0, 14), (-13.0, -98.5, 6.0, 14), (-30.0, -52.0, 8.0, 10)):
        for _ in range(count):
            x, z = rng.gauss(at_x, wide / 2), rng.gauss(at_z, wide / 2)
            if off_the_lawn(x, z):
                continue
            out.append({"piece": rng.choice(kinds), "at": [round(x, 2), round(land_level(x, z) - 0.03, 3), round(z, 2)], "turn": round(rng.uniform(0, 6.28), 2), "size": round(rng.uniform(0.4, 0.75), 2)})
    return out


def off_the_lawn(x, z):
    here = math.hypot(x, z)
    return WALL_AT + parts.EDGE_IN - 0.5 < here < WALL_AT + parts.EDGE_OUT + 0.3 or ROAD[0] - 0.4 < here < ROAD[1] + 0.4 or trodden(x, z) > 0.3


def lawn(rng):
    held = {"grass": [], "elanor": [], "niphredil": []}
    beds = [(rng.uniform(-40, 40), rng.uniform(-62, 40), rng.uniform(3, 8), rng.choice(("elanor", "niphredil"))) for _ in range(34)] + [(4, -31, 6, "niphredil"), (9, -37, 5, "elanor"), (15, -48, 7, "elanor"), (3, -46, 6, "niphredil"), (-8, -99, 5, "elanor"), (-18, -98, 5, "niphredil")]
    for _ in range(8200):
        if rng.random() < 0.14:
            r, t = rng.uniform(91.5, 112.0), rng.uniform(math.pi - 0.75, math.pi + 0.75)
        else:
            r, t = 66.0 * rng.random() ** 0.5, rng.uniform(0, math.tau)
        x, z = r * math.sin(t), r * math.cos(t)
        if z > 5.0 and rng.random() < 0.6 or off_the_lawn(x, z):
            continue
        kind = "grass"
        for a, b, wide, flower in beds:
            if math.hypot(x - a, z - b) < wide * (0.6 + 0.5 * rng.random()):
                kind = flower
        held[kind].append((x * 20, (land_level(x, z)) * 100, z * 20, rng.uniform(0, 6283), rng.uniform(750, 1350), 0))
    return [{"file": FOLDER + "lawn-" + kind, "wear": "blades", "until": 46.0, "rows": packed(rows)} for kind, rows in held.items()]


def trodden(x, z):
    far = math.hypot(x, z)
    around = 1.0 - abs(far - 6.4 - 0.5 * math.sin(3.0 * math.atan2(x, z))) / 1.7
    walk = 9.4 + 3.2 * math.sin(z / 9.0)
    path = 1.0 - abs(x - walk) / 1.5 if -66.0 < z < -2.0 else 0.0
    return max(0.0, 0.85 * around, 0.95 * path, 0.5 - far / 14.0)


def leaves_view():
    rows, _ = parts.sprays(parts.shrunk(15.0, 0.93))
    c, s = math.cos(TREE_TURN), math.sin(TREE_TURN)
    spots = np.stack([rows[:, 0] * c + rows[:, 2] * s, rows[:, 1] - 0.1, -rows[:, 0] * s + rows[:, 2] * c], axis=1)
    best = None
    for k in range(12, UPPER_STEPS):
        turn = -math.radians(50.0) - k * parts.STEP_TURN
        eye = np.array((3.6 * math.sin(turn), HIGH + k * parts.STEP_RISE + 1.7, -3.6 * math.cos(turn)))
        away = np.linalg.norm(spots - eye, axis=1)
        near = spots[(away > 1.6) & (away < 4.2) & (spots[:, 1] > eye[1] + 0.4)]
        if len(near) and (best is None or len(near) > best[0]):
            best = (len(near), eye, near.mean(0))
    _, eye, to = best
    ground = round(100 * land_level(round((eye[0] + REACH) / SPACING) * SPACING - REACH, round((eye[2] + REACH) / SPACING) * SPACING - REACH)) / 100.0
    return ",".join("%.2f" % v for v in (eye[0], eye[2], *to, 100.0, eye[1] - 1.7 - ground))


def scene():
    rng = random.Random("caras-galadhon")
    line = river_line()
    pieces = grove(rng)
    known = flowers(rng)
    known += [{"piece": "m3_elven_table", "at": [-3.2, HIGH, -19.6], "turn": 0.5, "size": 1.0}]
    known += [{"piece": "m3_elven_chair", "at": [x, HIGH, z], "turn": turn, "size": 1.0} for x, z, turn in ((-3.9, -20.6, 0.4), (-2.4, -20.0, 0.2), (-4.0, -19.1, 3.5), (-2.5, -18.4, 3.9))]
    figures = [{"file": "creatures/meshy/Elf_Ranger_Male_Meshy", "at": [1.9, HIGH, -15.2], "turn": 2.5}, {"file": "creatures/meshy/Elf_Ranger_Male_Meshy", "at": [9.0, land_level(9.0, -20.0), -20.0], "turn": 0.8},
               {"file": "creatures/meshy/Elf_Ranger_Male_Meshy", "at": [-5.5, 7.32, -math.sqrt((WALL_AT - 0.4) ** 2 - 5.5 ** 2)], "turn": 1.2}]
    wide = round(2 * REACH / SPACING) + 1
    height, soil = [], []
    for j in range(wide):
        for i in range(wide):
            x, z = SPACING * i - REACH, SPACING * j - REACH
            height.append(round(100 * land_level(x, z)))
            soil.append(round(9 * min(1.0, trodden(x, z))))
    trees = forest(line)
    return {"origin": [0.0, 0.0], "pieces": pieces + wall(rng), "leaves": [], "houses": [], "known": known, "figures": figures, "lights": [[p[0], p[1] + HIGH - 0.7, p[2]] for p in parts.bough_points()[:2]],
            "focus": [DECK[0], HIGH, DECK[2]], "flets": flet_sets(), "water": [{"level": parts.WATER_LEVEL, "ring": [round(WALL_AT + 9.3, 2), round(WALL_AT + 13.5, 2)]}],
            "forest": {**trees, "lawn": lawn(rng), "sheet": sheet(line), "river": ribbon(line)},
            "land": {"x": [-REACH, SPACING, wide], "z": [-REACH, SPACING, wide], "height": height, "soil": soil, "road": list(ROAD)}}


def main():
    parser = argparse.ArgumentParser(description="Writes the scene of the great mallorn flet and the rampart of Caras Galadhon for tools/house_lab/ring_view.gd")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    with open(args.out, "w", encoding="utf-8") as handle:
        json.dump(scene(), handle, separators=(",", ":"))
    print(" ".join("--view=" + (view % leaves_view() if "%" in view else view) for view in VIEWS))


if __name__ == "__main__":
    main()
