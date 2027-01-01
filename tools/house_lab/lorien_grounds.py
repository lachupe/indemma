"""The hill steps, garden paths, bonfire pavement and weapon racks of Caras Galadhon, in the scanned materials of its house kit."""
from __future__ import annotations

import argparse
import math
from itertools import pairwise
from pathlib import Path

import numpy as np

from tools.house_lab.lorien_parts import SLATE, Fine, pale, silver
from tools.house_lab.lorien_rooms import bend
from tools.house_lab.ring_parts import BASE, OUTER, TURNED, glb

FOLDER = Path(__file__).resolve().parents[2] / "assets" / "house_parts" / "lorien_rooms"
STONE, WOOD = "lorien_stone", "lorien_flet"
UP = np.array((0.0, 1.0, 0.0))
CELL, KERB_WIDE, KERB_HIGH, KERB_STEP = 0.3, 0.09, 0.075, 0.26
GRAVEL, TRODDEN = (0.80, 0.73, 0.60), (0.60, 0.50, 0.37)
PAVED, SOOT = 3.25, (0.2, 0.19, 0.18)
REACH = 7.45
RISE, RUN, TREAD_HALF, CURB_HALF, CURB_OVER = 0.0875, 0.5, 1.2, 0.1, 0.045
FLIGHTS = {"hill-steps": 4, "hill-stair": 8}


def course(made, half, top, thick, back, front, cuts):
    """A course of dressed blocks across the steps, its joints at `cuts`, the edges rounded by wear."""
    for a, b in pairwise([-half, *cuts, half]):
        start, end = ((x, top - thick / 2, (back + front) / 2) for x in (a + 0.004, b - 0.004))
        made.beam(start, end, (0.0, 0.0, 1.0), UP, (front - back) / 2, thick / 2, pale(made.rng, 0.95, 0.035), BASE, made.rng.uniform(0, 9), 3, 0.016, 0.004)


def hill_flight(name):
    """Worn marble steps let into a slope: the foot's front edge at the origin, each tread level with the ground at its back, a curb stone at either end."""
    made = Fine(name)
    rng = made.rng
    for k in range(FLIGHTS[name]):
        top, front = RISE * (k + 1), -RUN * k
        cuts = [(shift + rng.uniform(-0.12, 0.12)) * TREAD_HALF for shift in ((-0.38, 0.36) if k % 2 else (0.06,))]
        course(made, TREAD_HALF, top, 0.05, front - RUN - 0.03, front, cuts)
        course(made, TREAD_HALF - 0.01, top - 0.045, RISE - 0.045, front - RUN, front - 0.025, [-cut for cut in cuts])
        for side in (-1.0, 1.0):
            x = side * (TREAD_HALF + CURB_HALF + rng.uniform(0.0, 0.02))
            middle = top + CURB_OVER - (RISE + CURB_OVER) / 2
            made.beam((x, middle, front - RUN + 0.006), (x, middle, front - 0.006), (1.0, 0.0, 0.0), UP, CURB_HALF, (RISE + CURB_OVER) / 2, pale(rng, 0.9, 0.04), BASE, rng.uniform(0, 9), 2, 0.022, 0.004)
    return made


class Paths:
    def __init__(self, lines):
        self.lines = [(self.finer(np.array(line, float)), wide / 2) for line, wide in lines]

    @staticmethod
    def finer(line):
        spots = [line[0]]
        for a, b in pairwise(line):
            count = max(1, math.ceil(float(np.linalg.norm(b - a)) / 0.1))
            spots += [a + (b - a) * (i + 1) / count for i in range(count)]
        return np.array(spots)

    def off(self, x, z, but=-1):
        """How far a spot lies outside every path but one; negative on a path."""
        return min(float(np.hypot(line[:, 0] - x, line[:, 1] - z).min()) - half for k, (line, half) in enumerate(self.lines) if k != but)


def gravel(made, paths, tone, high):
    rng = made.rng
    count = math.ceil(REACH / CELL) + 1
    grid = {(i, k): (i * CELL, k * CELL) for i in range(-count, count + 1) for k in range(-count, count + 1)}
    off = {key: paths.off(*spot) for key, spot in grid.items()}
    light = {key: rng.uniform(0.9, 1.08) for key in grid}
    held = {}

    def corner(key):
        if key not in held:
            first, second = key
            a, b = np.array(grid[first]), np.array(grid[second])
            t = 0.0 if first == second else off[first] / (off[first] - off[second])
            x, z = a + (b - a) * t
            lit = light[first] + (light[second] - light[first]) * t
            held[key] = made.vertex((x, high, z), UP, [c * lit for c in tone], BASE, 1.0)
        return held[key]

    for i, k in grid:
        cell = [(i, k), (i, k + 1), (i + 1, k + 1), (i + 1, k)]
        if any(key not in grid for key in cell):
            continue
        ring = []
        for a, b in pairwise([*cell, cell[0]]):
            if off[a] < 0.0:
                ring.append((a, a))
            if (off[a] < 0.0) != (off[b] < 0.0):
                ring.append((min(a, b), max(a, b)))
        if len(ring) > 2:
            made.turned([corner(key) for key in ring], UP)


def kerbs(made, paths, wide, high, tone_of):
    """Edging stones along both sides of every path, left out where another path crosses; each run of stones is closed at its ends."""
    for k, (line, half) in enumerate(paths.lines):
        step = max(1, round(KERB_STEP / 0.1))
        line = np.vstack([line[::step], line[-1:]]) if len(line) % step != 1 else line[::step]
        joined = bool(np.allclose(line[0], line[-1]))
        along = np.gradient(line, axis=0)
        if joined:
            along[0] = along[-1] = line[1] - line[-2]
        across = np.stack([-along[:, 1], along[:, 0]], axis=1) / np.maximum(np.linalg.norm(along, axis=1), 1e-9)[:, None]
        for side in (-1.0, 1.0):
            inner, outer = line + across * side * (half - 0.01), line + across * side * (half + wide)
            clear = [paths.off(*p, but=k) > wide * 0.4 for p in (inner + outer) / 2]
            laid = [clear[i] and clear[i + 1] for i in range(len(line) - 1)]
            for i in range(len(laid)):
                if not laid[i]:
                    continue
                tone = tone_of(made.rng)
                tops = [((1 - s) * inner[j] + s * outer[j], j) for j, s in ((i, 0.18), (i + 1, 0.18), (i + 1, 0.82), (i, 0.82))]
                made.turned([made.vertex((p[0], high, p[1]), UP, tone, BASE, 2.0) for p, _ in tops], UP)
                for ends, (s, t) in ((inner, (0.18, -1.0)), (outer, (0.82, 1.0))):
                    out = np.array((across[i][0] * side * t, 0.8, across[i][1] * side * t))
                    ridge = [(1 - s) * inner[j] + s * outer[j] for j in (i, i + 1)]
                    spots = [(ends[i], -0.02), (ends[i + 1], -0.02), (ridge[1], high), (ridge[0], high)]
                    made.turned([made.vertex((p[0], y, p[1]), out, [c * (0.8 if y < 0 else 1.0) for c in tone], BASE, 2.0) for p, y in spots], out)
                for j, way in ((i, -1), (i + 1, 1)):
                    near = (i + way) % len(laid) if joined else i + way
                    if 0 <= near < len(laid) and laid[near]:
                        continue
                    out = np.array((along[j][0] * way, 0.0, along[j][1] * way)) / np.linalg.norm(along[j])
                    spots = [(inner[j], -0.02), (outer[j], -0.02), ((1 - 0.82) * inner[j] + 0.82 * outer[j], high), ((1 - 0.18) * inner[j] + 0.18 * outer[j], high)]
                    made.turned([made.vertex((p[0], y, p[1]), out, [c * (0.8 if y < 0 else 1.0) for c in tone], BASE, 2.0) for p, y in spots], out)


def knot_paths():
    rings = [(bend(r, r, 0.0, math.tau, 48), wide) for r, wide in ((6.3, 0.62), (2.6, 0.55))]
    bows = [(bend(2.6, 6.3, math.tau * k / 6 + math.pi / 12, side * math.tau / 12, 16), 0.5) for k in range(6) for side in (-1.0, 1.0)]
    ways = [(bend(6.6, 7.4, turn, 0.0, 3), 1.0) for turn in (0.0, -math.pi / 2)]
    return Paths(rings + bows + ways)


def field_paths():
    arms = [(bend(1.5, 7.4, math.tau * k / 8 - 1.15, 1.15, 22), 0.8 if k % 2 == 0 else 0.55) for k in range(8)]
    return Paths([*arms, (bend(4.4, 4.4, 0.0, math.tau, 40), 0.55), (bend(1.0, 1.0, 0.0, math.tau, 24), 1.1)])


def mirror_paths():
    return Paths([([(-7.8, 0.0), (-1.7, 0.0)], 1.2), (bend(1.7, 1.7, 0.0, math.tau, 40), 1.0)])


def mirror_walk(name):
    """A pale gravel walk edged in white marble, from the bridge at the west to a ring around the basin of the Mirror."""
    made, paths = Fine(name), mirror_paths()
    gravel(made, paths, GRAVEL, 0.022)
    kerbs(made, paths, KERB_WIDE, KERB_HIGH, lambda rng: pale(rng, 0.96, 0.03))
    return made


def garden_knot(name):
    """Pale gravel walks edged in white marble: a six-leaved knot between two rings, open to the north and east."""
    made, paths = Fine(name), knot_paths()
    gravel(made, paths, GRAVEL, 0.022)
    kerbs(made, paths, KERB_WIDE, KERB_HIGH, lambda rng: pale(rng, 0.96, 0.03))
    for y, r in ((0.05, 0.62), (0.05, 0.3)):
        made.round([((0.0, y + lift, 0.0), r + d, [1.0] * 28) for lift, d in ((0.0, 0.022), (0.005, 0.0), (0.0, -0.022))], silver(made.rng), OUTER, 0.4, 28)
    made.round([((0.0, y, 0.0), r, [1.0] * 28) for y, r in ((-0.05, 0.95), (0.02, 0.95), (0.045, 0.92), (0.05, 0.86), (0.05, 0.0))], pale(made.rng, 0.98, 0.01), BASE, 1.0, 28)
    return made


def garden_fields(name):
    """Narrow trodden walks that wind out from the middle and part the flowers into fields, low field stones along them."""
    made, paths = Fine(name), field_paths()
    gravel(made, paths, TRODDEN, 0.018)
    kerbs(made, paths, 0.07, 0.045, lambda rng: tuple(c * rng.uniform(0.72, 0.95) for c in (1.0, 0.98, 0.92)))
    return made


def flower_spots(paths, folds, near, far, clear, apart):
    """Spots for the flowers in the beds between the paths, the same in each of the `folds` parts of the round, from the widest place of the beds down."""
    turns = [math.tau * k / folds for k in range(folds)]
    around = lambda x, z: [(x * math.cos(t) - z * math.sin(t), x * math.sin(t) + z * math.cos(t)) for t in turns]
    free = []
    for x in np.arange(-far, far, 0.1):
        for z in np.arange(-far, far, 0.1):
            if near < math.hypot(x, z) < far and 0.0 <= math.atan2(z, x) % math.tau < math.tau / folds:
                room = paths.off(x, z)
                if room > clear:
                    free.append((float(x), float(z), room))
    spots = []
    while free:
        gaps = [min((math.dist((x, z), spot) for spot in spots), default=9.0) for x, z, _ in free]
        best = max(range(len(free)), key=lambda k: min(gaps[k], apart * 1.6) + 0.3 * free[k][2])
        x, z, _ = free.pop(best)
        group = around(x, z)
        if gaps[best] < apart:
            break
        if min((math.dist(group[0], other) for other in group[1:]), default=9.0) >= apart:
            spots += [(round(a, 2), round(b, 2)) for a, b in group]
    return spots


def bonfire_stones(name):
    """A round pavement of close-fitted worn flags, sooted in the middle where the feast fires burn."""
    made = Fine(name)
    rng = made.rng
    made.round([((0.0, y, 0.0), r, [1.0] * 48) for y, r in ((0.0, PAVED), (0.018, PAVED - 0.02), (0.02, PAVED - 0.05), (0.02, 0.0))], (0.36, 0.35, 0.33), BASE, 1.0, 48)
    rings = ((0.0, 0.5, 1), (0.5, 1.05, 8), (1.05, 1.65, 13), (1.65, 2.2, 18), (2.2, 2.75, 22), (2.75, PAVED, 26))
    for near, far, count in rings:
        first = rng.uniform(0.0, math.tau)
        for k in range(count):
            a, b = first + math.tau * k / count, first + math.tau * (k + 1) / count
            cut = 4 if count > 1 else 20
            arc = lambda r, lo, hi, cut=cut: [(r * math.cos(lo + (hi - lo) * i / cut), r * math.sin(lo + (hi - lo) * i / cut)) for i in range(cut + 1)]
            smoke = max(0.0, 1.0 - near / 1.8)
            tone = np.array(SLATE if rng.random() < 0.28 else pale(rng, 0.86, 0.07)) * (1.0 - smoke) + np.array(SOOT) * smoke
            top = 0.06 - rng.uniform(0.0, 0.012)
            gap, slope = 0.012, 0.03
            shapes = []
            for inset in (gap, gap + slope):
                turn_in, turn_out = (inset / max(near, 0.3), inset / far) if count > 1 else (0.0, 0.0)
                inner = arc(near + inset, a + turn_in, b - turn_in)[::-1] if near else []
                shapes.append(arc(far - inset, a + turn_out, b - turn_out)[: None if count > 1 else -1] + inner)
            low, high = shapes
            face = [made.vertex((x, top, z), UP, tone, BASE, k + near) for x, z in high]
            if count > 1:
                for i in range(cut):
                    made.turned([face[i], face[i + 1], face[-2 - i], face[-1 - i]], UP)
            else:
                made.turned(face, UP)
            heart = np.mean(high, axis=0)
            for i in range(len(low)):
                j = (i + 1) % len(low)
                way = (np.array(low[i]) + np.array(low[j])) / 2 - heart
                out = np.array((way[0], 0.8 * np.linalg.norm(way), way[1]))
                made.turned([made.vertex(p, out, tone * lit, BASE, k + near) for p, lit in (((low[i][0], 0.02, low[i][1]), 0.7), ((low[j][0], 0.02, low[j][1]), 0.7), ((high[j][0], top, high[j][1]), 1.0), ((high[i][0], top, high[i][1]), 1.0))], out)
    return made


def leaf_blade(made, foot, tip, wide, thick, tone):
    """A pointed blade from `foot` to `tip`, broad in its lower third, with a rib down both faces."""
    foot, tip = np.asarray(foot, float), np.asarray(tip, float)
    spots = [(foot + (tip - foot) * t, wide * w) for t, w in ((0.0, 0.3), (0.12, 0.75), (0.32, 1.0), (0.6, 0.72), (0.85, 0.34), (1.0, 0.0))]
    for face in (-1.0, 1.0):
        for side in (-1.0, 1.0):
            out = np.array((side * 0.45, 0.0, face))
            for (a, wa), (b, wb) in pairwise(spots):
                ring = [a + (0.0, 0.0, face * thick), a + (side * wa, 0.0, 0.0), b + (side * wb, 0.0, 0.0), b + (0.0, 0.0, face * thick * (0.2 if wb == 0.0 else 1.0))]
                made.turned([made.vertex(p, out, tone, OUTER, 0.4) for p in ring], out)


def weapon_rack(name):
    """A rack of the Galadhrim: two carved mallorn posts that end in leaves, two rails, long spears and slim swords."""
    made = Fine(name)
    rng = made.rng
    wood = lambda light=0.86: pale(rng, light, 0.03)
    steel = (0.86, 0.9, 0.94)
    half = 0.95
    for side in (-1.0, 1.0):
        x = side * half
        made.curve([(x, 0.0, 0.0), (x, 0.5, 0.0), (x, 1.0, 0.0), (x + side * 0.03, 1.35, 0.0), (x + side * 0.12, 1.58, 0.0), (x + side * 0.1, 1.72, 0.0), (x + side * 0.02, 1.74, 0.0)], [0.06, 0.045, 0.045, 0.04, 0.032, 0.022, 0.008], wood(), TURNED, 2.0, 10)
        for way in (-1.0, 1.0):
            made.curve([(x, 0.34, 0.0), (x, 0.16, way * 0.13), (x, 0.03, way * 0.3), (x, 0.012, way * 0.38)], [0.03, 0.034, 0.03, 0.012], wood(), TURNED, 2.0, 8)
        for y in (0.42, 1.22):
            made.round([((x, y + d, 0.0), r, [1.0] * 10) for d, r in ((-0.03, 0.05), (-0.015, 0.056), (0.015, 0.056), (0.03, 0.05))], silver(rng), OUTER, 0.4, 10)
    for y, deep in ((0.2, 0.09), (1.12, 0.065)):
        made.beam((-half, y, 0.0), (half, y, 0.0), (0.0, 0.0, 1.0), UP, deep, 0.032, wood(0.9), TURNED, rng.uniform(0, 9), 4, 0.012, 0.002)
        for z in (-1.0, 1.0):
            made.stick((-half + 0.06, y, z * (deep + 0.002)), (half - 0.06, y, z * (deep + 0.002)), 0.004, 0.007, silver(rng), OUTER, 0.4)
    for k, x in enumerate((-0.74, -0.5, -0.26, 0.74)):
        top, lean = 2.02 + (0.05, -0.03, 0.02, 0.0)[k], (0.01, -0.012, 0.008, -0.01)[k]
        made.curve([(x, 0.22, 0.075), (x + lean, 1.12, 0.085), (x + lean * 2, top, 0.09)], [0.016, 0.017, 0.013], wood(0.8), TURNED, 3.0, 7)
        made.round([((x + lean * 2, y, 0.09), r, [1.0] * 8) for y, r in ((top - 0.09, 0.018), (top - 0.08, 0.023), (top, 0.02), (top + 0.05, 0.012))], silver(rng), OUTER, 0.4, 8)
        leaf_blade(made, (x + lean * 2, top + 0.03, 0.09), (x + lean * 2, top + 0.34, 0.09), 0.04, 0.009, steel)
    for x in (0.02, 0.26, 0.5):
        high = 1.34 + rng.uniform(-0.02, 0.02)
        leaf_blade(made, (x, high, 0.09), (x, 0.24, 0.09), 0.034, 0.008, steel)
        made.curve([(x - 0.11, high + 0.05, 0.09), (x - 0.05, high + 0.012, 0.09), (x, high, 0.09), (x + 0.05, high + 0.012, 0.09), (x + 0.11, high + 0.05, 0.09)], [0.006, 0.011, 0.015, 0.011, 0.006], silver(rng), OUTER, 0.4, 7)
        made.curve([(x, high, 0.09), (x, high + 0.1, 0.09), (x, high + 0.2, 0.09)], [0.012, 0.016, 0.012], (0.34, 0.27, 0.2), TURNED, 4.0, 8)
        made.round([((x, high + y, 0.09), r, [1.0] * 8) for y, r in ((0.195, 0.008), (0.21, 0.022), (0.235, 0.022), (0.255, 0.0))], silver(rng), OUTER, 0.4, 8)
    return made


PARTS = {**{name: (hill_flight, STONE) for name in FLIGHTS}, "garden-knot": (garden_knot, STONE), "garden-fields": (garden_fields, STONE), "mirror-walk": (mirror_walk, STONE), "bonfire-stones": (bonfire_stones, STONE), "weapon-rack": (weapon_rack, WOOD)}


def made_part(name):
    make, finish = PARTS[name]
    rows, order = make(name).arrays()
    return glb(name, finish, rows, order), rows, order


def main():
    parser = argparse.ArgumentParser(description="Models the hill steps, garden paths and pavement of Caras Galadhon (docs/current/house-parts.md)")
    parser.add_argument("--out", default=str(FOLDER))
    out = Path(parser.parse_args().out)
    out.mkdir(parents=True, exist_ok=True)
    for name in PARTS:
        data, rows, order = made_part(name)
        (out / f"{name}.glb").write_bytes(data)
        print("lorien_grounds: %s %d triangles %s %s" % (name, len(order), np.round(rows[:, :3].min(0), 3).tolist(), np.round(rows[:, :3].max(0), 3).tolist()))


if __name__ == "__main__":
    main()
