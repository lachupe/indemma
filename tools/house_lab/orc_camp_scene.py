from __future__ import annotations

import json
import math
import os
import random

PART = "house_parts/orc_camp/"
STEP = 1.0
WEST, EAST_END, NORTH, SOUTH = -100.0, 100.0, -80.0, 70.0
TOWER_AT = (-47.45, 0.0, -2.0)
PILLAR_X, PILLAR_Z = 3.3, 0.4
TRAIL_HALF = 3.4
ROOM = {"id": "mume:15320792", "region": "mirkwood", "palette": "7a8270", "saturation": 0.15}
ALIVE = (("m1121_mirkwood_oak", 1.3), ("m1121_mirkwood_oak", 1.3), ("m1121_mirkwood_oak", 1.3), ("trees_1119_ancient_giant", 1.3), ("trees_1119_broad_oak", 1.0))
DEAD = (("m1121_dead_tall", 1.15), ("m1121_dead_tall", 1.15), ("m1121_dead_leaning", 0.8), ("m1121_dead_snag", 0.45))
DEAD_SHARE = 0.15
EDGE = (("m1121_thicket_dense", 1.4, 2.2), ("m1121_thicket_open", 1.6, 2.4), ("m1121_barrier_undergrowth", 2.2, 3.4), ("lcplants_bramble_mound_b", 1.0, 1.7), ("lcplants_bramble_mound_c", 0.8, 1.3), ("m1121_barrier_bramble", 1.2, 1.9), ("rustic_thorn_bush_dry", 0.9, 1.7), ("m1121_bracken", 0.7, 1.1))
STRIP = (("m1121_stump_cut", 0.4, 0.75), ("m1121_stump_splintered", 0.7, 1.4), ("single_stump_timeworn", 0.5, 0.9), ("made_roots_tangled", 0.4, 0.8), ("m1121_log_fallen", 0.4, 0.6), ("lcplants_bramble_mound_c", 0.4, 0.7), ("rustic_thorn_bush_dry", 0.5, 1.0), ("rustic_thorn_bush_dry", 0.5, 1.0))
SIGHTS = (((0.0, 24.0), (0.0, 0.0)), ((14.0, 15.5), (5.7, 3.2)), ((-59.0, 13.0), (-47.5, -2.0)), ((-20.0, 11.0), (-20.0, 3.0)))


def piece(name, x, z, mirror=False, turn=0.0, scale=1.0):
    row = {"file": PART + name, "at": [x, 0.0, z], "turn": turn, "mid": [0.0, 0.0, 0.0], "scale": [scale, scale, scale]}
    if mirror:
        row["mirror"] = True
    return row


def pieces():
    rows = [piece("gate-frame", 0.0, 0.0), piece("gate-leaf", 2.2, 0.0), piece("gate-leaf", -2.2, 0.0, True)]
    rows += [piece("gate-pillar", PILLAR_X, PILLAR_Z), piece("gate-pillar", -PILLAR_X, PILLAR_Z, True)]
    rows.append(piece("skull-pole", 5.7, 3.2, turn=0.35))
    for k, centre in enumerate((-40.0, -32.0, -24.0, -16.0, -8.0, 8.0, 16.0, 24.0)):
        name = "palisade-patched" if centre == -16.0 else "palisade-walk-" + "ab"[k % 2]
        rows.append(piece(name, centre, 0.0, mirror=bool(k // 2 % 2)))
    rows += [piece("palisade-run-" + "ab"[k % 2], 32.0 + 8.0 * k, 0.0) for k in range(2)]
    rows += [piece("palisade-run-" + "ab"[k % 2], -51.6, -5.2 - 8.0 * k, turn=-math.pi / 2) for k in range(5)]
    rows += [piece(name, TOWER_AT[0], TOWER_AT[2]) for name in ("tower-legs", "tower-cab", "tower-roof")]
    return rows


def cleared(x, z):
    south = 8.6 + 1.3 * math.sin(x / 5.3) + 0.8 * math.sin(x / 2.1 + 1.0)
    if x < -36.0:
        south += min(3.5, (-36.0 - x) * 0.6)
    west = -62.0 + 1.4 * math.sin(z / 4.7)
    return min(south - z, x - west, 52.0 - x, z + 44.0)


def lift(x, z):
    fall = 0.0 if z < 0 else -min(z, 12.0) * 6.0
    ditch = -30.0 * math.exp(-((z - 5.0) / 2.2) ** 2) if abs(x) > 4.5 else 0.0
    rough = 7.0 * math.sin(x * 0.9 + z * 0.4) * math.sin(z * 0.8 - x * 0.3) if abs(x) > 4.0 and abs(z) > 2.0 else 0.0
    return fall + ditch + rough


def near_sight(x, z, room):
    for (ax, az), (bx, bz) in SIGHTS:
        dx, dz = bx - ax, bz - az
        t = max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)))
        if math.hypot(x - ax - dx * t, z - az - dz * t) < room:
            return True
    return False


def grown(kind, x, z, height, rng, sink=0.04):
    return {"kind": kind, "at": [round(x, 3), round(lift(x, z) / 100.0 - sink, 3), round(z, 3)], "turn": round(rng.uniform(0, math.tau), 3), "height": round(height, 3)}


def trees(rng):
    rows, held = [], []
    for spacing, low, high in ((3.6, 0.0, 26.0), (6.5, 26.0, 60.0)):
        for _ in range(9000):
            x, z = rng.uniform(WEST + 2, EAST_END - 2), rng.uniform(NORTH + 2, SOUTH - 2)
            deep = -cleared(x, z)
            if not low + 0.6 < deep <= high or (abs(x) < TRAIL_HALF + 2.6 and z > 0) or near_sight(x, z, 4.6):
                continue
            if any(math.hypot(x - a, z - b) < spacing for a, b in held):
                continue
            held.append((x, z))
            dead = rng.random() < DEAD_SHARE + (0.15 if deep < 3.0 else 0.0)
            kind, tall = (DEAD if dead else ALIVE)[rng.randrange(4 if dead else 5)]
            rows.append(grown(kind, x, z, rng.uniform(9.5, 14.0) * tall * (rng.uniform(0.6, 0.85) if dead else 1.0), rng, 0.12))
    return rows


def low_growth(rng):
    rows = []
    for _ in range(1700):
        x, z = rng.uniform(-88.0, 74.0), rng.uniform(-70.0, 44.0)
        deep = -cleared(x, z)
        if not -1.2 < deep < 13.0 or rng.random() > 1.15 - deep / 14.0 or (abs(x) < TRAIL_HALF + 0.8 and z > 0) or near_sight(x, z, 1.7):
            continue
        kind, small, big = EDGE[rng.randrange(len(EDGE))]
        rows.append(grown(kind, x, z, rng.uniform(small, big), rng))
    for _ in range(190):
        x, z = rng.uniform(-60.0, 50.0), rng.uniform(2.9, 12.0)
        if cleared(x, z) < 0.8 or abs(x) < TRAIL_HALF + 1.0 or near_sight(x, z, 1.3):
            continue
        kind, small, big = STRIP[rng.randrange(len(STRIP))]
        rows.append(grown(kind, x, z, rng.uniform(small, big), rng, 0.08))
    for x, z in ((-13.5, 7.4), (21.0, 7.9), (-34.0, 8.0)):
        rows.append(grown("lcplants_fallen_trunk_a", x, z, 1.7, rng, 0.15))
    return rows


def stumps(rng):
    rows = []
    for _ in range(150):
        x, z = rng.uniform(-60.0, 50.0), rng.uniform(-48.0, 11.0)
        if cleared(x, z) < 1.0 or -5.0 < z < 3.0 or abs(x) < TRAIL_HALF + 0.8 or math.hypot(x - TOWER_AT[0], z - TOWER_AT[2]) < 7.5 or near_sight(x, z, 1.2) or -55.0 < x < -47.0 or (z < 0 and rng.random() < 0.6):
            continue
        row = piece("scene-stump-" + "ab"[rng.randrange(2)], round(x, 2), round(z, 2), turn=round(rng.uniform(0, math.tau), 3), scale=round(rng.uniform(0.7, 1.15), 2))
        row["at"][1] = round(lift(x, z) / 100.0, 3)
        rows.append(row)
    return rows


def lights():
    return [
        {"at": [2.0, 3.9, 1.7], "range": 16.0, "energy": 6.0},
        {"at": [-2.0, 3.9, 1.7], "range": 16.0, "energy": 6.0},
        {"at": [0.0, 3.6, -1.6], "range": 14.0, "energy": 4.0},
        {"at": [TOWER_AT[0] + 0.5, 6.6, TOWER_AT[2]], "range": 12.0, "energy": 4.0},
        {"at": [-26.0, 6.0, -1.6], "range": 12.0, "energy": 3.0},
    ]


def smooth(value):
    value = min(1.0, max(0.0, value))
    return value * value * (3.0 - 2.0 * value)


def land():
    wide, long = int((EAST_END - WEST) / STEP) + 1, int((SOUTH - NORTH) / STEP) + 1
    height, soil, litter, mud, ash = [], [], [], [], []
    for j in range(long):
        z = NORTH + STEP * j
        for i in range(wide):
            x = WEST + STEP * i
            deep = -cleared(x, z)
            trail = smooth((TRAIL_HALF + 1.2 - abs(x)) / 1.8) if z > -34.0 else 0.0
            wall = smooth(1.0 - (abs(z - 0.5) - 1.5) / 2.5) if x > -46.0 else 0.0
            tower = smooth(1.0 - (math.hypot(x - TOWER_AT[0], z - TOWER_AT[2]) - 4.5) / 3.0)
            height.append(int(round(lift(x, z))))
            soil.append(9)
            litter.append(int(round(9 * smooth((deep + 4.5) / 5.0) * (1.0 - trail))))
            mud.append(int(round(9 * max(0.9 * trail, wall, tower, 0.45 if z < -1.0 and deep < 0.0 else 0.3))))
            burnt = 0.62 if z > 0.0 else 0.45
            ash.append(int(round(9 * max(burnt * trail, 0.42 if deep < 0.0 else 0.3, 0.5 * tower))))
    return {"x": [WEST, STEP, wide], "z": [NORTH, STEP, long], "height": height, "soil": soil, "litter": litter, "mud": mud, "ash": ash}


def main():
    rng = random.Random(753)
    growth = trees(rng) + low_growth(rng)
    scene = {"origin": [0.0, 0.0], "pieces": pieces() + stumps(rng), "growth": growth, "tone": ROOM, "leaves": [], "houses": [], "lights": lights(), "land": land()}
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "orc_camp_view.json")
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(scene, handle, separators=(",", ":"))
    counts = {}
    for row in growth:
        counts[row["kind"]] = counts.get(row["kind"], 0) + 1
    print("orc_camp_scene: %d pieces, growth %s" % (len(scene["pieces"]), counts))


if __name__ == "__main__":
    main()
