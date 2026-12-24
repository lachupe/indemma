from __future__ import annotations

import argparse
import math
import os
import random
from itertools import pairwise

import numpy as np

from tools.house_lab import ring_parts
from tools.house_lab.ring_parts import BASE, Part, flank, front, unit

FINISH = "city_masonry"
JOINT, EDGE = 0.006, 0.022
MORTAR = (0.42, 0.405, 0.375)
LOW_HIGH, LOW_BODY, LOW_COPING = 1.2, 0.5, 0.6
LOW_ROWS = ((0.0, 0.42), (0.42, 0.74), (0.74, 1.05))

WALL_LONG, WALL_HIGH, WALL_HALF, WALK = 4.0, 6.0, 0.7, 5.315
PLINTH, BAND = 0.95, 5.0
WALL_ROWS = (0.75, 0.7, 0.65, 0.7, 0.6, 0.65)
MERLONS, MERLON = (-1.0, 1.0), 1.16
FACE_FOOT, FACE_TOP, FACE_DEEP, FACE_BACK = -0.35, 4.1, 1.6, 0.06
FACE_ROWS = (0.75, 0.7, 0.65, 0.65, 0.6)


def tone_of(rng, light=0.84, spread=0.075):
    tone, warm = light + rng.uniform(-spread, spread), rng.uniform(-0.012, 0.02)
    return tone * (1 + warm), tone, tone * (1 - warm * 1.4)


def dressed(made, box, put, tone, seed, proud, opened=(False, False), edge=EDGE, soil=0.0):
    """One flat stone over (u0, v0, u1, v1), its worn edge falling back into the joint. An `opened` end is the cut through a stone that the next length goes on with: no edge there."""
    u0, v0, u1, v1 = box
    rng = made.rng
    left, right = opened
    u0, u1, v0, v1 = u0 + (0.0 if left else JOINT), u1 - (0.0 if right else JOINT), v0 + JOINT, v1 - JOINT
    wear = [edge * (1.0 if left or right else rng.uniform(0.8, 1.3)) for _ in range(4)]
    normal = unit(np.array(put(0, 0, 1.0), float) - np.array(put(0, 0, 0.0), float))
    ways = ((-1, -1), (1, -1), (1, 1), (-1, 1))
    outline = ((u0, v0), (u1, v0), (u1, v1), (u0, v1))
    low, high = [], []
    for (u, v), (a, b), worn in zip(outline, ways, wear, strict=True):
        free = 0.0 if (left if a < 0 else right) else 1.0
        side = unit(np.array(put(u + a * free, v + b, 0.0), float) - np.array(put(u, v, 0.0), float))
        low.append(made.vertex(put(u, v, 0.0), side * 0.8 + normal * 0.6, [c * 0.66 for c in tone], BASE, seed, soil + 0.12))
        high.append(made.vertex(put(u - a * worn * free, v - b * worn, proud), side * 0.07 + normal, tone, BASE, seed, soil))
    for i in range(4):
        k = (i + 1) % 4
        made.faces += [(low[i], low[k], high[k]), (low[i], high[k], high[i])]
    made.faces += [(high[0], high[1], high[2]), (high[0], high[2], high[3])]


def cuts_of(rng, low, high, wide, course, loose=0.16):
    count = max(1, round((high - low) / wide))
    step = (high - low) / count
    cuts = [low, *(low + step * (i + 0.5) for i in range(count)), high] if course % 2 else [low + step * i for i in range(count + 1)]
    return [c if i in (0, len(cuts) - 1) else c + rng.uniform(-loose, loose) * step for i, c in enumerate(cuts)]


def coursed(made, low, high, rows, put, wide, proud, runs_on=True):
    """Courses of flat stones over a face. Where it `runs_on`, every other course ends in half a stone, which has the same face and tone at every joint of the wall."""
    for i, (v0, v1) in enumerate(rows):
        cuts = cuts_of(made.rng, low, high, wide, i)
        for k, (a, b) in enumerate(pairwise(cuts)):
            opened = (runs_on and i % 2 == 1 and k == 0, runs_on and i % 2 == 1 and k == len(cuts) - 2)
            shared = any(opened)
            lot = random.Random("city-joint-%d" % i) if shared else made.rng
            dressed(made, (a, v0, b, v1), put, tone_of(lot), lot.uniform(0.0, 8.0), proud if shared else proud - lot.uniform(0.0, 0.3) * proud, opened)


def rising(low, heights):
    rows = []
    for tall in heights:
        rows.append((low, low + tall))
        low += tall
    return rows


def backing(made, low, high, bottom, top, put):
    made.quad([put(low, bottom, 0.0), put(high, bottom, 0.0), put(high, top, 0.0), put(low, top, 0.0)], MORTAR, BASE, 0.0, soil=0.15)


def extruded(made, low, high, outline, tone, seed, soil=0.0):
    """A length of moulded stone from x `low` to `high`: `outline` [(y, z)] goes round it with the stone on its left as the +x end shows it."""
    ring = [np.array(p, float) for p in outline]
    for a, b in pairwise([*ring, ring[0]]):
        out = np.array((0.0, a[1] - b[1], b[0] - a[0]))
        made.turned([made.vertex(p, out, tone, BASE, seed, soil) for p in ((low, *a), (high, *a), (high, *b), (low, *b))], out)
    for x, way in ((low, -1.0), (high, 1.0)):
        made.turned([made.vertex((x, *p), (way, 0.0, 0.0), [c * 0.8 for c in tone], BASE, seed, soil) for p in ring], np.array((way, 0.0, 0.0)))


def damp_foot(reach, top, wet=0.7, base=0.1):
    return lambda p: max(base, wet * math.exp(-max(p[1], 0.0) / reach), 0.42 * math.exp(-abs(top - p[1]) / 0.25))


def low_wall(name, long):
    made, half, proud = Part(name), long / 2, 0.028
    made.dirt = damp_foot(0.28, LOW_ROWS[-1][1])
    made.hold = (half, LOW_COPING / 2)
    core, top = LOW_BODY / 2 - proud, LOW_ROWS[-1][1]
    for way in (1, -1):
        put = front(core, way)
        backing(made, -half, half, 0.0, top, put)
        coursed(made, -half, half, LOW_ROWS, put, 1.0, proud)
        end = flank(half, way)
        for i, (v0, v1) in enumerate(LOW_ROWS):
            lot = random.Random("city-joint-%d" % i)
            made.quad([end(-core, v0, 0.0), end(core, v0, 0.0), end(core, v1, 0.0), end(-core, v1, 0.0)], tone_of(lot), BASE, 1.0)
    count = max(1, round(long / 1.0))
    joints = [-half + long * i / count for i in range(count + 1)]
    joints = [x if i in (0, count) else x + made.rng.uniform(-0.09, 0.09) for i, x in enumerate(joints)]
    over, worn = LOW_COPING / 2, 0.014
    side = [(top, over - worn), (top + worn, over), (LOW_HIGH - 0.05, over), (LOW_HIGH - 0.036, over - worn), (LOW_HIGH, 0.15)]
    for i, (a, b) in enumerate(pairwise(joints)):
        a, b = a + (JOINT if i else 0.0), b - (JOINT if i < count - 1 else 0.0)
        extruded(made, a, b, [*side, *((y, -z) for y, z in reversed(side))], tone_of(made.rng, 0.9, 0.05), made.rng.uniform(0.0, 8.0))
    return made


def joints_along(made, half, count, loose=0.12):
    spots = [-half + 2 * half * i / count for i in range(count + 1)]
    return [x if i in (0, count) else x + made.rng.uniform(-loose, loose) for i, x in enumerate(spots)]


def moulded(made, half, count, outline, light=0.9):
    """A row of dressed lengths of one section, with a joint at each end of the wall's own length."""
    joints = joints_along(made, half, count)
    for i, (a, b) in enumerate(pairwise(joints)):
        extruded(made, a + (JOINT if i else 0.0), b - (JOINT if i < count - 1 else 0.0), outline, tone_of(made.rng, light, 0.045), made.rng.uniform(0.0, 8.0))


def closed_ends(made, half, near, far, low, high):
    for way in (1, -1):
        end = flank(half, way)
        spots = sorted((-near * way, -far * way))
        made.quad([end(spots[0], low, 0.0), end(spots[1], low, 0.0), end(spots[1], high, 0.0), end(spots[0], high, 0.0)], MORTAR, BASE, 0.0)


def merlon(made, x, near, far):
    half, shoulder, tone, seed = MERLON / 2, WALL_HIGH - 0.17, tone_of(made.rng), made.rng.uniform(0.0, 8.0)
    a, b = x - half, x + half
    made.hexa([(a, WALK - 0.02, far), (b, WALK - 0.02, far), (b, WALK - 0.02, near), (a, WALK - 0.02, near), (a, shoulder + 0.02, far), (b, shoulder + 0.02, far), (b, shoulder + 0.02, near), (a, shoulder + 0.02, near)],
              tone, BASE, seed, 0.024, skip=("under", "top"))
    over, ridge = 0.04, (near + far) / 2
    extruded(made, a - over, b + over, [(shoulder, near - over), (shoulder, far + over), (shoulder + 0.07, far + over), (WALL_HIGH, ridge + 0.09), (WALL_HIGH, ridge - 0.09), (shoulder + 0.07, near - over)], tone_of(made.rng, 0.92, 0.04), seed)


def city_wall(name):
    made, half, proud = Part(name), WALL_LONG / 2, 0.03
    made.dirt = damp_foot(0.7, BAND, 0.75, 0.12)
    made.hold = (half, WALL_HALF)
    outer, inner = WALL_HALF - 0.06, WALL_HALF - 0.04
    face, back = front(outer - proud, 1), front(inner - proud, -1)
    backing(made, -half, half, PLINTH, BAND, face)
    coursed(made, -half, half, rising(PLINTH, WALL_ROWS), face, 1.33, proud)
    foot = front(WALL_HALF - proud, 1)
    backing(made, -half, half, 0.0, PLINTH - 0.06, foot)
    coursed(made, -half, half, [(0.0, PLINTH - 0.06)], foot, 2.0, proud)
    moulded(made, half, 2, [(PLINTH - 0.06, outer - proud - 0.02), (PLINTH - 0.06, WALL_HALF), (PLINTH, WALL_HALF), (PLINTH + 0.07, outer - proud - 0.02)])
    backing(made, -half, half, 0.0, BAND, back)
    coursed(made, -half, half, rising(0.0, (PLINTH, *WALL_ROWS)), back, 1.33, proud)
    moulded(made, half, 3, [(BAND, -WALL_HALF + 0.05), (BAND, WALL_HALF - 0.045), (BAND + 0.06, WALL_HALF), (WALK, WALL_HALF), (WALK, -WALL_HALF), (BAND + 0.05, -WALL_HALF)])
    for x in MERLONS:
        merlon(made, x, 0.2, WALL_HALF - 0.05)
    closed_ends(made, half, proud - inner, outer - proud, 0.0, BAND)
    return made


def inner_face(name):
    """The side of the wall that stands to the street: its front on z 0, the walk behind the battlement on top."""
    made, half, proud = Part(name), WALL_LONG / 2, 0.03
    made.dirt = damp_foot(0.6, FACE_TOP - 0.2, 0.75, 0.12)
    made.hold = (half, FACE_DEEP)
    step, shoulder = 0.55, FACE_TOP - 0.2
    face, foot = front(-FACE_BACK - proud, 1), front(-proud, 1)
    backing(made, -half, half, step, shoulder, face)
    coursed(made, -half, half, rising(step, FACE_ROWS), face, 1.33, proud)
    backing(made, -half, half, FACE_FOOT, step - 0.05, foot)
    coursed(made, -half, half, [(FACE_FOOT, step - 0.05)], foot, 2.0, proud)
    moulded(made, half, 2, [(step - 0.05, -FACE_BACK - proud - 0.02), (step - 0.05, 0.0), (step, 0.0), (step + 0.06, -FACE_BACK - proud - 0.02)])
    moulded(made, half, 3, [(shoulder, -FACE_DEEP), (shoulder, -0.03), (shoulder + 0.03, 0.0), (FACE_TOP - 0.015, 0.0), (FACE_TOP, -0.015), (FACE_TOP, -FACE_DEEP)])
    closed_ends(made, half, -FACE_DEEP, -FACE_BACK - proud, FACE_FOOT, shoulder)
    return made


PARTS = {"city-wall-a": city_wall, "city-wall-b": city_wall, "inner-face-a": inner_face, "inner-face-b": inner_face,
         "low-wall": lambda name: low_wall(name, 4.0), "low-wall-short": lambda name: low_wall(name, 1.5)}


def main(parts=None):
    parser = argparse.ArgumentParser(description="Models the cut stone of Tharbad's walls (docs/current/house-parts.md)")
    parser.add_argument("--out", required=True)
    args = parser.parse_args()
    os.makedirs(args.out, exist_ok=True)
    for name, make in (parts or PARTS).items():
        rows, order = make(name).arrays()
        with open(os.path.join(args.out, name + ".glb"), "wb") as handle:
            handle.write(ring_parts.glb(name, FINISH, rows, order))
        print("city_stone: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
