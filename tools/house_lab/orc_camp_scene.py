from __future__ import annotations

import json
import math
import os
import random

PART = "house_parts/orc_camp/"
STEP = 2.0
WEST, EAST_END, NORTH, SOUTH = -100.0, 100.0, -70.0, 70.0
TOWER_AT = (-47.45, 0.0, -2.0)


def piece(name, x, z, mirror=False, turn=0.0, scale=1.0):
    row = {"file": PART + name, "at": [x, 0.0, z], "turn": turn, "mid": [0.0, 0.0, 0.0], "scale": [scale, scale, scale]}
    if mirror:
        row["mirror"] = True
    return row


def pieces():
    rows = [piece("gate-frame", 0.0, 0.0), piece("gate-leaf", 2.2, 0.0), piece("gate-leaf", -2.2, 0.0, True)]
    for x in (-3.95, 3.95):
        rows.append(piece("gate-pillar", x, 1.75))
    rows.append(piece("skull-pole", 5.6, 3.2))
    for k, centre in enumerate((-40.0, -32.0, -24.0, -16.0, -8.0, 8.0, 16.0)):
        name = "palisade-patched" if centre == -40.0 else "palisade-walk-" + "ab"[k % 2]
        rows.append(piece(name, centre, 0.0, mirror=bool(k // 2 % 2)))
    rows.append(piece("palisade-run-b", 24.0, 0.0))
    rows += [piece("tower-legs", TOWER_AT[0], TOWER_AT[2]), piece("tower-cab", TOWER_AT[0], TOWER_AT[2])]
    return rows + forest()


SIGHTS = (((0.0, 11.0), (0.0, 0.0)), ((7.0, 17.0), (0.0, 0.0)), ((11.0, 27.0), (0.0, 0.0)), ((14.0, 15.5), (5.6, 3.2)), ((-59.0, 13.0), (-47.5, -2.0)), ((-31.0, 22.0), (-44.0, 0.0)), ((-20.0, 10.0), (-20.0, 3.0)))


def near_sight(x, z):
    for (ax, az), (bx, bz) in SIGHTS:
        dx, dz = bx - ax, bz - az
        t = max(0.0, min(1.0, ((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz)))
        if math.hypot(x - ax - dx * t, z - az - dz * t) < 3.2:
            return True
    return False


KIT = "nature/naturekit/"
TREES = (("tree_pineTallB", 1.93), ("tree_pineTallC", 1.67), ("tree_simple_dark", 1.52), ("tree_thin_dark", 1.49), ("tree_default_dark", 1.71), ("tree_oak_dark", 1.23))
UNDERGROWTH = (("grass_large", 0.25, 2.5, 4.0), ("grass_leafsLarge", 0.14, 3.0, 5.0), ("plant_flatTall", 0.28, 2.5, 4.5), ("rock_smallA", 0.19, 3.0, 6.0), ("log", 0.17, 3.0, 5.0), ("mushroom_tanGroup", 0.25, 1.5, 2.5))
CLEARED = 12.0


def wild(name, x, z, rng, height):
    row = piece(name, x, z, turn=rng.uniform(0, 6.28))
    row["file"] = KIT + name
    row["scale"] = [height, height, height]
    return row


def in_camp(x, z):
    return -64.0 < x < 42.0 and -64.0 < z < CLEARED


def forest():
    rng = random.Random(753)
    rows = []
    x = WEST + 2.0
    while x < EAST_END:
        z = CLEARED + 2.0
        while z < SOUTH:
            at_x, at_z = x + rng.uniform(-2.5, 2.5), z + rng.uniform(-2.5, 2.5)
            if abs(at_x) > 6.5 and not near_sight(at_x, at_z):
                name, tall = TREES[rng.randrange(len(TREES))]
                rows.append(wild(name, at_x, at_z, rng, rng.uniform(9.5, 14.0) / tall))
            z += rng.uniform(5.5, 8.5)
        x += rng.uniform(4.5, 7.5)
    x = WEST + 2.0
    while x < EAST_END:
        z = NORTH
        while z < -52.0:
            name, tall = TREES[rng.randrange(len(TREES))]
            rows.append(wild(name, x + rng.uniform(-2.5, 2.5), z + rng.uniform(-2, 2), rng, rng.uniform(9.5, 14.0) / tall))
            z += rng.uniform(6.0, 9.0)
        x += rng.uniform(5.0, 8.0)
    for _ in range(16):
        name, tall = TREES[rng.randrange(len(TREES))]
        rows.append(wild(name, rng.uniform(46.0, 98.0), rng.uniform(-50.0, 4.0), rng, rng.uniform(9.5, 14.0) / tall))
    for _ in range(260):
        at_x, at_z = rng.uniform(WEST, EAST_END), rng.uniform(CLEARED - 4.0, SOUTH)
        if abs(at_x) < 5.0 or near_sight(at_x, at_z) and at_z > 30.0:
            continue
        name, size, least, most = UNDERGROWTH[rng.randrange(len(UNDERGROWTH))]
        rows.append(wild(name, at_x, at_z, rng, rng.uniform(least, most)))
    for _ in range(45):
        at_x, at_z = rng.uniform(-70.0, 46.0), rng.uniform(-48.0, 10.0)
        if abs(at_x + 47.45) < 7.0 and abs(at_z + 2.0) < 8.0 or -3.5 < at_z < 3.0 or abs(at_x) < 5.0:
            continue
        if rng.random() < 0.5:
            rows.append(piece("scene-stump-" + "ab"[rng.randrange(2)], at_x, at_z, turn=rng.uniform(0, 6.28), scale=rng.uniform(0.9, 1.6)))
        else:
            rows.append(wild("stump_old", at_x, at_z, rng, rng.uniform(2.5, 4.5)))
    for _ in range(10):
        at_x, at_z = rng.uniform(-60.0, 40.0), rng.uniform(-44.0, -8.0)
        if abs(at_x + 47.45) < 7.0 and abs(at_z + 2.0) < 8.0:
            continue
        rows.append(wild("log_large", at_x, at_z, rng, rng.uniform(3.0, 4.5)))
    return rows


def lights():
    return [
        {"at": [2.9, 3.8, 1.2], "range": 16.0, "energy": 6.0},
        {"at": [-2.9, 3.8, 1.2], "range": 16.0, "energy": 6.0},
        {"at": [0.0, 3.6, -1.4], "range": 14.0, "energy": 4.0},
        {"at": [TOWER_AT[0] + 0.5, 6.6, TOWER_AT[2]], "range": 12.0, "energy": 4.0},
        {"at": [-26.0, 6.0, -1.6], "range": 12.0, "energy": 3.0},
    ]


def land():
    wide = int((EAST_END - WEST) / STEP) + 1
    long = int((SOUTH - NORTH) / STEP) + 1
    height, soil = [], []
    for j in range(long):
        z = NORTH + STEP * j
        for i in range(wide):
            x = WEST + STEP * i
            lift = 0.0 if z < 0 else -min(z, 12.0) * 6.0
            ditch = -30.0 * math.exp(-((z - 6.0) / 3.0) ** 2) if abs(x) > 4.5 else 0.0
            height.append(int(round(lift + ditch)))
            trail = abs(x) < 3.6 and z > -34
            inside = z < -0.5 and z > -60
            mired = -14 < z < 1.5 and abs(x) < 58
            soil.append(9 if trail or mired or -2.0 < z < CLEARED else 8 if inside else 7)
    return {"x": [WEST, STEP, wide], "z": [NORTH, STEP, long], "height": height, "soil": soil}


def main():
    scene = {"origin": [0.0, 0.0], "pieces": pieces(), "leaves": [], "houses": [], "lights": lights(), "land": land()}
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "orc_camp_view.json")
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(scene, handle, separators=(",", ":"))


if __name__ == "__main__":
    main()
