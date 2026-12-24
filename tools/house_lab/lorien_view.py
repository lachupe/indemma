from __future__ import annotations

import argparse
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
TREES = ((-21.0, -44.0, 0.56, 0.7), (-41.0, -30.0, 0.6, 2.6), (-7.0, -61.0, 0.46, 5.3), (50.0, -14.0, 0.6, 1.4), (-52.0, 2.0, 0.9, 3.1), (-30.0, 36.0, 1.05, 0.2),
         (24.0, 45.0, 0.62, 1.0), (47.0, 26.0, 0.58, 2.2), (-3.0, 58.0, 0.6, 5.0))
NEIGHBOUR_AT, NEIGHBOUR_TURN, NEIGHBOUR_SIZE = (33.0, -47.0), 2.3, 0.8
ROAD = (92.6, 96.4)
SLOPE_FROM, SLOPE_TO, FOREST_FLOOR = 97.0, 172.0, -30.0
FOREST_FROM, FOREST_TO, FOREST_GAP = 124.0, 292.0, 15.5
REACH, SPACING = 170.0, 1.7
VIEWS = (
    "deck:5.8,-22.6,-0.6,19.6,-6.5,110,18.0",
    "deck-out:0.6,-22.2,11,8.5,-90,110,18.0",
    "deck-river:6.9,-12.5,42,11,240,60,18.0",
    "stair:9.6,-3.2,0.4,17.0,-3.4,120,18.0",
    "ground-far:14,-58,-1,17,-8,150,0",
    "wall-outside:-13,-103,3,2.6,-74,110,0",
    "wall-out:0,-73.6,-38,1.5,-190,110,1.2",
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


def hang_points(count):
    rows, _ = parts.bole("mallorn-bole").arrays()
    c, s = math.cos(TREE_TURN), math.sin(TREE_TURN)
    x, y, z = rows[:, 0], rows[:, 1], rows[:, 2]
    laid = np.stack([x * c + z * s, y, -x * s + z * c], axis=1)
    over = laid[(np.abs(laid[:, 0]) < 7.0) & (laid[:, 2] < -7.0) & (laid[:, 2] > -23.0) & (laid[:, 1] < 30.0)]
    chosen = []
    for p in sorted(over.tolist(), key=lambda q: q[1]):
        if all(math.hypot(p[0] - q[0], p[2] - q[2]) > 1.5 for q in chosen):
            chosen.append(p)
        if len(chosen) == count:
            break
    return chosen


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
    away = min(1.0, max(0.0, far - 9.0) / 8.0) * min(1.0, max(0.0, min(abs(here - first), abs(here - last)) - 1.0) / 6.0)
    share = min(1.0, max(0.0, (far - SLOPE_FROM) / (SLOPE_TO - SLOPE_FROM)))
    return swell * away * (1.0 + 2.0 * share) - 0.02 + FOREST_FLOOR * share * share * (3.0 - 2.0 * share)


def great_tree():
    pieces = [piece("mallorn-bole", (0, -0.1, 0), TREE_TURN), piece("mallorn-crown", (0, -0.1, 0), TREE_TURN, wear="leaves"), piece("flet-limbs", (0, HIGH, 0)),
              piece("flet-deck", DECK), piece("flet-gallery", (0, HIGH, 0))]
    return pieces + stairs() + rails()


def moved(rows, at, turn, size):
    out = []
    for row in rows:
        x, y, z = (size * v for v in row["at"])
        c, s = math.cos(turn), math.sin(turn)
        out.append({**row, "at": [round(at[0] + x * c + z * s, 4), round(at[1] + y, 4), round(at[2] - x * s + z * c, 4)], "turn": round(row["turn"] + turn, 5), "scale": [round(size * v, 4) for v in row["scale"]]})
    return out


def wall():
    out = []
    for i in range(STRETCHES):
        turn = math.pi + math.tau * i / STRETCHES
        kind = "ab"[i % 2]
        more = {"bend": round(WALL_AT, 5)}
        out.append(piece("rampart-" + kind, (0, 0, 0), turn, wear="turf", **more))
        if min(i, STRETCHES - i) <= 2:
            out.append(piece("rampart-blades-" + kind, (0, 0, 0), turn, wear="blades", **more))
    return out


def forest(rng):
    out = []
    steps = math.ceil(FOREST_TO / FOREST_GAP / 0.866)
    for j in range(-steps, steps + 1):
        for i in range(-steps, steps + 1):
            x = (i + 0.5 * (j % 2)) * FOREST_GAP + rng.uniform(-4.5, 4.5)
            z = j * FOREST_GAP * 0.866 + rng.uniform(-4.0, 4.0)
            far = math.hypot(x, z)
            if not FOREST_FROM + 16.0 * rng.random() < far < FOREST_TO:
                continue
            size = rng.uniform(0.62, 0.95) if far > 165.0 else rng.uniform(0.42, 0.62)
            level = land_level(x, z) - 0.2
            out.append({"file": "props/meshy-trees-1119/Tree_Mallorn_LOD%d" % (1 if far < 190.0 else 2), "at": [round(x, 2), round(level, 2), round(z, 2)], "turn": round(rng.uniform(0, math.tau), 2),
                        "mid": [0.0, 0.0, 0.0], "scale": [round(size * rng.uniform(1.0, 1.2), 3), round(size, 3), round(size * rng.uniform(1.0, 1.2), 3)], "wear": "leaves"})
    return out


def flowers(rng):
    kinds = ("lcplants_elanor_clump", "lcplants_niphredil_clump", "lcplants_elanor_niphredil_carpet")
    out = []
    for at_x, at_z, wide, count in ((3.0, -31.0, 9.0, 26), (14.0, -47.0, 9.0, 34), (4.0, -46.0, 8.0, 24), (-13.0, -96.5, 7.0, 26), (6.0, -98.0, 7.0, 16), (-30.0, -52.0, 8.0, 20)):
        for _ in range(count):
            x, z = rng.gauss(at_x, wide / 2), rng.gauss(at_z, wide / 2)
            here = math.hypot(x, z)
            if WALL_AT + parts.EDGE_IN - 0.5 < here < WALL_AT + parts.EDGE_OUT + 0.3 or ROAD[0] - 0.4 < here < ROAD[1] + 0.4:
                continue
            out.append({"piece": rng.choice(kinds), "at": [round(x, 2), round(land_level(x, z) - 0.03, 3), round(z, 2)], "turn": round(rng.uniform(0, 6.28), 2), "size": round(rng.uniform(0.8, 1.25), 2)})
    return out


def trodden(x, z):
    far = math.hypot(x, z)
    around = 1.0 - abs(far - 6.4 - 0.5 * math.sin(3.0 * math.atan2(x, z))) / 1.7
    walk = 9.4 + 3.2 * math.sin(z / 9.0)
    path = 1.0 - abs(x - walk) / 1.5 if -66.0 < z < -2.0 else 0.0
    return max(0.0, 0.85 * around, 0.95 * path, 0.5 - far / 14.0)


def scene():
    rng = random.Random("caras-galadhon")
    great = great_tree()
    x, z = NEIGHBOUR_AT
    pieces = great + moved(great, (x, land_level(x, z), z), NEIGHBOUR_TURN, NEIGHBOUR_SIZE)
    lights = []
    for i, p in enumerate(hang_points(4)):
        if i < 2:
            pieces += [piece("flet-lamp", p), piece("flet-crystal", p, wear="crystal")]
            lights.append([p[0], p[1] - 0.65, p[2]])
        else:
            pieces.append(piece("flet-chime", p))
    pieces += wall() + forest(rng)
    known = [{"piece": "trees_1119_mallorn", "at": [x, land_level(x, z) - 0.15, z], "turn": turn, "size": size} for x, z, size, turn in TREES] + flowers(rng)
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
    return {"origin": [0.0, 0.0], "pieces": pieces, "leaves": [], "houses": [], "known": known, "figures": figures, "lights": lights, "focus": [DECK[0], HIGH, DECK[2]],
            "water": [{"level": parts.WATER_LEVEL, "ring": [round(WALL_AT + 9.3, 2), round(WALL_AT + 13.5, 2)]}],
            "forest": {"inner": FOREST_TO - 10.0, "outer": 3000.0, "floor": FOREST_FLOOR, "top": FOREST_FLOOR + 23.0, "gap": FOREST_GAP, "river": 900.0},
            "land": {"x": [-REACH, SPACING, wide], "z": [-REACH, SPACING, wide], "height": height, "soil": soil, "road": list(ROAD)}}


def main():
    parser = argparse.ArgumentParser(description="Writes the scene of the great mallorn flet and the rampart of Caras Galadhon for tools/house_lab/ring_view.gd")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    with open(args.out, "w", encoding="utf-8") as handle:
        json.dump(scene(), handle, separators=(",", ":"))
    print(" ".join("--view=" + view for view in VIEWS))


if __name__ == "__main__":
    main()
