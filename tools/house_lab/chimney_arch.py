import json
from itertools import pairwise
from math import ceil, cos, hypot, pi, radians, sin
from pathlib import Path

import numpy as np

from tools.house_lab import chimney_stair as stair
from tools.house_lab import chimney_upper as upper
from tools.house_lab.havens_small import MeshBuilder, write_glb

ROOT = Path(__file__).resolve().parents[2]
SPEC = Path(__file__).with_suffix(".json")
MODEL = ROOT / "assets/house_parts/moria/chimney-arch.glb"
PIECE = "moria_chimney_arch"
PAVING = ("777269", "6f6b63", "7d786e", "736e66")
BED = ("625f58", "5c5953")
PARAPET = ("6b675f", "726d65")
TOUCH = 1e-9


def read_spec():
    return json.loads(SPEC.read_text())


def ray(angle, chain, closed):
    way = np.array([cos(angle), sin(angle)])
    ends = [*chain, chain[0]] if closed else chain
    best = None
    for a, b in pairwise(np.array(ends, float)):
        side = b - a
        cross = way[0] * side[1] - way[1] * side[0]
        if abs(cross) < TOUCH:
            continue
        reach = (a[0] * side[1] - a[1] * side[0]) / cross
        share = (a[0] * way[1] - a[1] * way[0]) / cross
        if reach > 0 and -1e-7 <= share <= 1 + 1e-7:
            best = reach if best is None else min(best, reach)
    return best


def well_chain(spec, more=0.0):
    well = spec["well"]
    turn = radians(well["end_deg"] - well["start_deg"]) / well["chords"]
    reach = (well["clear"] + more) / cos(turn / 2)
    return [(reach * cos(radians(well["start_deg"]) + k * turn), reach * sin(radians(well["start_deg"]) + k * turn)) for k in range(well["chords"] + 1)]


def bearing(x, z):
    return float(np.arctan2(z, x) % (2 * pi))


def cuts(spec):
    fixed = [bearing(x, z) for x, z in (*spec["fork"], *well_chain(spec))]
    fixed = sorted({round(a, 9) for a in fixed})
    out = []
    for a, b in pairwise([*fixed, fixed[0] + 2 * pi]):
        if b - a < 1e-6:
            continue
        parts = max(1, ceil((b - a) / radians(14.0)))
        out += [a + (b - a) * k / parts for k in range(parts)]
    return [*out, out[0] + 2 * pi]


def in_well(spec, angle):
    return radians(spec["well"]["start_deg"]) < angle % (2 * pi) < radians(spec["well"]["end_deg"])


def point(reach, angle):
    return reach * cos(angle), reach * sin(angle)


def shrunk(plan, gap):
    points = np.array(plan, float)
    middle = points.mean(axis=0)
    away = points - middle
    return middle + away * (1 - gap * 1.5 / np.hypot(away[:, 0], away[:, 1]))[:, None]


def fork_solids(spec):
    road, rim, solids = spec["road"], spec["rim"], []
    top, low = road["top"], road["top"] - road["bed"]
    for n, (a, b) in enumerate(pairwise(cuts(spec))):
        well = in_well(spec, (a + b) / 2)
        outer = [ray(t, spec["fork"], True) for t in (a, b)]
        inner = [ray(t, well_chain(spec), False) for t in (a + 1e-9, b - 1e-9)] if well else [spec["pier"]["into"]] * 2
        plan = [point(inner[0], a), point(outer[0], a), point(outer[1], b), point(inner[1], b)]
        solids.append(stair.slab(plan, low, top - road["paving"] + 0.01, BED[n % 2], "bed"))
        shares = ((0.0, 0.36, 0.7, 1.0), (0.0, 0.28, 0.6, 1.0))[n % 2] if not well else ((0.0, 0.55, 1.0), (0.0, 0.42, 1.0))[n % 2]
        for k, (s, t) in enumerate(pairwise(shares)):
            r = [[inner[i] + (outer[i] - inner[i]) * share for i in (0, 1)] for share in (s, t)]
            stone = [point(r[0][0], a), point(r[1][0], a), point(r[1][1], b), point(r[0][1], b)]
            solids.append(stair.slab(shrunk(stone, road["joint"]), top - road["paving"], top, PAVING[(2 * n + k) % 4], "paving"))
        under = [max(rim["from"], r + 0.05) if well else rim["from"] for r in inner]
        if min(outer[i] - rim["inset"] - under[i] for i in (0, 1)) > 0.3:
            plan = [point(under[0], a), point(outer[0] - rim["inset"], a), point(outer[1] - rim["inset"], b), point(under[1], b)]
            solids.append(stair.slab(plan, top - rim["depth"], low + 0.01, stair.CORBEL[n % 2], "rim"))
    return solids


def west_solids(spec):
    road, west, solids = spec["road"], spec["west"], []
    top, half = road["top"], west["half"]
    for n, (a, b) in enumerate(pairwise(np.linspace(west["from"], west["to"], west["courses"] + 1))):
        solids.append(stair.slab([(a, -half), (b, -half), (b, half), (a, half)], top - road["bed"], top - road["paving"] + 0.01, BED[n % 2], "bed"))
        rows = ((-1.0, -0.4, 0.3, 1.0), (-1.0, -0.2, 0.5, 1.0))[n % 2]
        for k, (s, t) in enumerate(pairwise(rows)):
            plan = shrunk([(a, s * half), (b, s * half), (b, t * half), (a, t * half)], road["joint"])
            solids.append(stair.slab(plan, top - road["paving"], top, PAVING[(2 * n + k) % 4], "paving"))
        solids.append(stair.slab([(a, -half + 0.35), (b, -half + 0.35), (b, half - 0.35), (a, half - 0.35)], top - 0.6, top - road["bed"] + 0.01, stair.CORBEL[n % 2], "rim"))
    return solids


def pier_solids(spec):
    pier, solids = spec["pier"], []
    for k in range(pier["courses"]):
        out = pier["radius"] - pier["recess"] * (k % 2)
        plan = [point(out, 2 * pi * n / pier["sides"]) for n in range(pier["sides"])]
        bottom = pier["bottom"] + k * pier["course"]
        solids.append(stair.slab(plan, bottom, bottom + pier["course"], stair.CORE[k % len(stair.CORE)], "pier"))
    return solids


def block(plan, bottom, top, chamfer, colour, part):
    points = np.array(plan, float)
    middle = points.mean(axis=0)
    away = points - middle
    upper_plan = middle + away * (1 - chamfer / np.hypot(away[:, 0], away[:, 1]))[:, None]
    return stair.Solid(np.array([[x, bottom, z] for x, z in points]), np.array([[x, top, z] for x, z in upper_plan]), colour, part)


def wall(spec, a, b, side):
    parapet, road = spec["parapet"], spec["road"]["top"]
    a, b = np.array(a, float), np.array(b, float)
    along = (b - a) / np.linalg.norm(b - a)
    across = np.array([-along[1], along[0]]) * parapet["thick"] * side
    count = max(1, round(float(np.linalg.norm(b - a)) / parapet["length"]))
    joints = [a + (b - a) * k / count for k in range(count + 1)]
    slope = across * parapet["chamfer"] / parapet["thick"]
    return [stair.Solid(np.array([[x, road - 0.05, z] for x, z in (p, q, q + across, p + across)]),
                        np.array([[x, road + parapet["height"], z] for x, z in (p + slope, q + slope, q + across - slope, p + across - slope)]), PARAPET[k % 2], "parapet")
            for k, (p, q) in enumerate(pairwise(joints))]


def post(spec, x, z):
    parapet, road = spec["parapet"], spec["road"]["top"]
    plan = [(x + parapet["post"] * cos(pi / 8 + k * pi / 4), z + parapet["post"] * sin(pi / 8 + k * pi / 4)) for k in range(8)]
    return block(plan, road - 0.07, road + parapet["post_height"], parapet["chamfer"], PARAPET[0], "parapet")


def walls(spec):
    fork, west = spec["fork"], spec["west"]
    half, thick = west["half"], spec["parapet"]["thick"]
    south = [(west["from"], half), (west["to"], half), *[p for p in reversed(fork[:4])][1:]]
    north = [(x, -z) for x, z in south]
    chain, centre = well_chain(spec), well_chain(spec, thick / 2)
    solids = []
    for line, side in ((south, -1), (north, 1)):
        for a, b in pairwise(line):
            solids += wall(spec, a, b, side)
        for a, b, c in zip(line[:-2], line[1:-1], line[2:], strict=True):
            u, v = (np.subtract(b, a) / np.linalg.norm(np.subtract(b, a)), np.subtract(c, b) / np.linalg.norm(np.subtract(c, b)))
            inward = np.array([-u[1] - v[1], u[0] + v[0]]) * side
            solids.append(post(spec, *(np.array(b) + inward / np.linalg.norm(inward) * thick / 2)))
    for a, b in pairwise(chain):
        solids += wall(spec, a, b, -1)
    for x, z in centre:
        solids.append(post(spec, x, z))
    start = radians(spec["well"]["start_deg"])
    solids += wall(spec, point(5.2, start), point(spec["well"]["clear"] + thick / 2, start), -1)
    return solids


def profile(angle, width, corners, part):
    side = np.array([-sin(angle), 0.0, cos(angle)]) * width / 2
    points = [stair.at(r, angle, y) for r, y in corners]
    return stair.Solid(np.array([p - side for p in points]), np.array([p + side for p in points]), stair.CORBEL[0], part)


def stair_height(angle):
    spec = upper.read_spec()
    heights = upper.tread_heights(spec)
    step = (np.degrees(angle) - spec["start_deg"]) % 360.0 / spec["turn_deg"]
    return heights[min(int(step), len(heights) - 1)]


def strut_solids(spec):
    struts, low, solids = spec["struts"], spec["road"]["top"] - spec["road"]["bed"], []
    under = spec["road"]["top"] - spec["rim"]["depth"]
    for degrees in struts["south_deg"]:
        angle = radians(degrees)
        h = stair_height(angle) - 0.35
        reach = min(struts["reach"], ray(angle, spec["fork"], True) - 0.5)
        solids.append(profile(angle, struts["width"], [(4.9, h - 3.0), (4.9, h - 0.5), (8.9, h - 0.5), (8.9, h - 1.3)], "strut"))
        solids.append(profile(angle, struts["width"], [(8.0, h - 1.1), (8.0, low + 0.05), (8.9, low + 0.05), (8.9, h - 1.2)], "strut"))
        if h - 0.6 < under - 0.2:
            solids.append(profile(angle, struts["width"], [(8.3, max(h - 0.9, under - 1.4)), (8.3, under + 0.05), (reach, under + 0.05), (reach, under - 0.3)], "strut"))
        else:
            solids.append(profile(angle, struts["width"], [(8.3, h - 1.15), (8.3, under + 0.05), (reach, under + 0.05), (reach, under - 0.3)], "strut"))
    for degrees, bottom in zip(struts["north_deg"], struts["north_low"], strict=True):
        angle = radians(degrees)
        reach = min(struts["reach"], ray(angle, spec["fork"], True) - 0.5)
        solids.append(profile(angle, struts["width"], [(4.9, bottom), (4.9, low + 0.05), (reach, low + 0.05), (reach, under - 0.15)], "strut"))
    return solids


def rib_solids(spec):
    ribs, solids = spec["ribs"], []
    for z in ribs["at"]:
        for n, ((a, p), (b, q)) in enumerate(pairwise(ribs["low"])):
            top = ribs["under_stair"] if a >= -8.3 else ribs["top"]
            corners = [(a, p), (b, q), (b, top), (a, top)]
            solids.append(stair.Solid(np.array([[x, y, z - ribs["half"]] for x, y in corners]), np.array([[x, y, z + ribs["half"]] for x, y in corners]),
                                      stair.CORBEL[n % 2], "rib"))
    for x0, x1, z0, z1, bottom in spec["roots"]:
        solids.append(stair.slab([(x0 - 0.3, z0), (x1, z0), (x1, z1), (x0 - 0.3, z1)] if x0 > 0 else [(x0, z0), (x1 + 0.3, z0), (x1 + 0.3, z1), (x0, z1)],
                                 bottom, spec["road"]["top"] - spec["road"]["bed"] - 0.02, stair.CORBEL[1], "root"))
    return solids


def solids_of(spec):
    return [*pier_solids(spec), *fork_solids(spec), *west_solids(spec), *walls(spec), *strut_solids(spec), *rib_solids(spec)]


def middle_of(spec):
    low, high = stair.box_of(solids_of(spec))
    return np.array([(low[0] + high[0]) / 2, spec["road"]["top"], (low[2] + high[2]) / 2])


def build(spec):
    mesh, middle = MeshBuilder(), middle_of(spec)
    for solid in solids_of(spec):
        stair.add_solid(mesh, solid, middle)
    return mesh


def gem_at(spec, pillar):
    middle = middle_of(spec)
    return [round(float(pillar[0] + middle[0]), 3) + 0.0, round(float(pillar[1] - middle[2]), 3) + 0.0]


def piece_record(spec):
    low, high = stair.box_of(solids_of(spec))
    middle = middle_of(spec)
    width, height, depth = (round(float(v), 2) for v in high - low)
    boxes = [[-4.95, -2.0, 4.95, 2.0], [-3.75, -3.75, 3.75, 3.75], [-2.0, -4.95, 2.0, 4.95]]
    solid = [[round(float(v), 3) for v in (middle[0] - b[2], middle[2] - b[3], middle[0] - b[0], middle[2] - b[1])] for b in boxes]
    return {"path": "res://" + MODEL.relative_to(ROOT).as_posix(), "width": width, "depth": depth, "height": height, "centre": False,
            "kit": "moria-chimney", "item": 4, "rock_grain": True, "stand_in": "deck",
            "what": "The great arch over Durin's Chimney: a wide paved road on ribs that splits round the central pillar, with the well of the surviving "
                    "stair in its southern arm",
            "gem": {"size": [width, depth], "floor": 0.0, "sink": 0.0, "doors": [0, 180], "solid": solid,
                    "measured": "Generated in metres, the origin at the middle of its plan on the road."}}


def write_all(path=MODEL):
    return write_glb(Path(path), build(read_spec()), {"generator": "tools/house_lab/chimney_arch.py", "part": Path(path).stem})


def offset_line(a, b, by):
    along = np.subtract(b, a) / np.linalg.norm(np.subtract(b, a))
    return np.array([-along[1], along[0]]), float(np.dot(np.array([-along[1], along[0]]), a)) + by


def zones(spec, body):
    parapet, west = spec["parapet"], spec["west"]
    proud = parapet["post"] - parapet["thick"] / 2 + 0.01
    off = parapet["thick"] + body + proud
    fork = [np.array(p) for p in spec["fork"]]
    lines = []
    for a, b in zip(fork, [*fork[1:], fork[0]], strict=True):
        by = 0.0 if abs(a[0] - b[0]) < TOUCH else off
        lines.append(offset_line(a, b, by))
    corners = [np.linalg.solve(np.array([p[0], q[0]]), np.array([p[1], q[1]])) for p, q in zip([lines[-1], *lines[:-1]], lines, strict=True)]
    south_east, south_a, south_b, west_s, west_n, north_b, north_a, north_east = corners
    pier = (spec["pier"]["radius"] + body) / cos(radians(5.0))
    start, end = radians(spec["well"]["start_deg"]), radians(spec["well"]["end_deg"])
    centre, clear = well_chain(spec, parapet["thick"] / 2), parapet["thick"] + body + 0.01
    ring = well_chain(spec, parapet["thick"] + body + proud)
    seam = -4.0
    around = []
    for k in range(0, 9):
        t = start - pi / 2 + (pi / 2) * k / 8
        around.append(np.array(centre[0]) + clear / cos(pi / 32) * np.array([cos(t), sin(t)]))
    outside = np.array([sin(start), -cos(start)]) * (parapet["thick"] + body)
    reach = np.array([cos(start), sin(start)])
    along = np.linspace(0, 12, 2401)
    close = next(s for s in along if hypot(*(outside + reach * s)) >= pier)
    mouth = outside + reach * close
    first = bearing(*mouth) if mouth[1] >= 0 else bearing(*mouth) - 2 * pi
    north_seam = -pi + np.arccos(4.0 / pier)
    inner = [pier * np.array([cos(t), sin(t)]) for t in np.linspace(north_seam, first, 24)]
    beyond = [p for p in ring[1:] if p[0] > seam]
    crossing = next((p, q) for p, q in pairwise(ring) if p[0] > seam >= q[0])
    share = (crossing[0][0] - seam) / (crossing[0][0] - crossing[1][0])
    south_in = np.array([seam, crossing[0][1] + (crossing[1][1] - crossing[0][1]) * share])
    east = [np.array([8.0, south_east[1]]), south_a, np.array([seam, south_a[1]]), south_in, *reversed(beyond), *reversed(around), *reversed(inner),
            np.array([seam, north_a[1]]), north_a, np.array([8.0, north_east[1]])]
    tail = []
    for k in range(0, 13):
        t = end - 0.25 + (pi * 0.95) * k / 12
        tail.append(np.array(centre[-1]) + clear / cos(pi / 24) * np.array([cos(t), sin(t)]))
    stop = [p for p in ring if p[0] <= seam and np.linalg.norm(np.array(p) - centre[-1]) > clear + 0.02]
    half = west["half"] - off
    turn = pi - np.arccos(4.0 / pier)
    face = [pier * np.array([cos(t), sin(t)]) for t in np.linspace(radians(spec["well"]["end_deg"] + 2.0), 2 * pi - turn, 10)]
    bend_s = np.linalg.solve(np.array([lines[2][0], [0.0, 1.0]]), np.array([lines[2][1], half]))
    west_room = [np.array([-24.0, half]), np.array([-24.0, -half]), np.array([bend_s[0], -half]), north_b, np.array([seam, north_b[1]]), *reversed(face),
                 *reversed(tail), *reversed(stop), south_in, np.array([seam, south_b[1]]), south_b, bend_s]
    return {"37771": [[float(x), float(z)] for x, z in west_room], "37770": [[float(x), float(z)] for x, z in east]}


if __name__ == "__main__":
    print(write_all())
