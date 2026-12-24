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


def forest():
    rng = random.Random(753)
    rows = []
    x = WEST + 2.0
    while x < EAST_END:
        z = 7.0
        while z < SOUTH:
            at_x, at_z = x + rng.uniform(-2.5, 2.5), z + rng.uniform(-2.5, 2.5)
            if abs(at_x) > 5.5 and not near_sight(at_x, at_z):
                rows.append(piece("scene-trunk-" + "ab"[rng.randrange(2)], at_x, at_z, turn=rng.uniform(0, 6.28), scale=rng.uniform(0.85, 1.3)))
            z += rng.uniform(6.0, 9.0)
        x += rng.uniform(5.0, 8.0)
    x = WEST + 2.0
    while x < EAST_END:
        z = NORTH
        while z < -50.0:
            rows.append(piece("scene-trunk-" + "ab"[rng.randrange(2)], x + rng.uniform(-2.5, 2.5), z + rng.uniform(-2, 2), turn=rng.uniform(0, 6.28), scale=rng.uniform(0.85, 1.3)))
            z += rng.uniform(7.0, 10.0)
        x += rng.uniform(6.0, 9.0)
    for _ in range(14):
        rows.append(piece("scene-trunk-" + "ab"[rng.randrange(2)], rng.uniform(45.0, 98.0), rng.uniform(-48.0, -6.0), turn=rng.uniform(0, 6.28), scale=rng.uniform(0.85, 1.3)))
    for _ in range(34):
        at_x, at_z = rng.uniform(-62.0, 42.0), rng.uniform(-46.0, -6.0)
        if abs(at_x + 47.45) < 7.0 and abs(at_z + 2.0) < 8.0:
            continue
        rows.append(piece("scene-stump-" + "ab"[rng.randrange(2)], at_x, at_z, turn=rng.uniform(0, 6.28), scale=rng.uniform(0.8, 1.5)))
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
            soil.append(9 if trail or mired else 8 if inside else 7)
    return {"x": [WEST, STEP, wide], "z": [NORTH, STEP, long], "height": height, "soil": soil}


def main():
    scene = {"origin": [0.0, 0.0], "pieces": pieces(), "leaves": [], "houses": [], "lights": lights(), "land": land()}
    path = os.path.join(os.path.dirname(os.path.abspath(__file__)), "orc_camp_view.json")
    with open(path, "w", encoding="utf-8") as handle:
        json.dump(scene, handle, separators=(",", ":"))


if __name__ == "__main__":
    main()
