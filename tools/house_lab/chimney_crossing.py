import json
from itertools import pairwise
from math import cos, pi, sin, tan
from pathlib import Path

import numpy as np

from tools.house_lab.chimney_stair import CORBEL, TREAD, Solid, add_solid, box_of, slab
from tools.house_lab.havens_small import MeshBuilder, anchor_val, write_glb

ROOT = Path(__file__).resolve().parents[2]
SPEC = Path(__file__).with_suffix(".json")
MODEL = ROOT / "assets/house_parts/moria/chimney-crossing.glb"
PIECE = "moria_chimney_crossing"
WOOD = ("6f5a42", "675440", "5f4d3a", "7a664c", "594a3b")
FRAME = ("54432f", "4d3e2e")
IRON = ("3d4442", "46504a")
LINE = "55524c"
SIXTEENTH = pi / 8
GROOVE = 0.007
ARRIS = 0.008
ARRIS_DEEP = 0.01


def read_spec():
    return json.loads(SPEC.read_text())


def pick(colours, *key):
    return colours[int(anchor_val("crossing/" + "/".join(str(k) for k in key)) * 0.999999 * len(colours))]


def vary(most, *key):
    return most * anchor_val("crossing-size/" + "/".join(str(k) for k in key))


def cut(plan, normal, most):
    kept = []
    for a, b in zip(plan, plan[1:] + plan[:1], strict=True):
        over_a, over_b = (p[0] * normal[0] + p[1] * normal[1] - most for p in (a, b))
        if over_a <= 0:
            kept.append(a)
        if over_a * over_b < 0:
            share = over_a / (over_a - over_b)
            kept.append((a[0] + (b[0] - a[0]) * share, a[1] + (b[1] - a[1]) * share))
    return kept


def shrink(plan, by):
    middle, made = np.mean(plan, axis=0), list(plan)
    for a, b in zip(plan, plan[1:] + plan[:1], strict=True):
        normal = np.array([b[1] - a[1], a[0] - b[0]]) / np.hypot(b[0] - a[0], b[1] - a[1])
        if normal @ (middle - a) > 0:
            normal = -normal
        made = cut(made, normal, float(normal @ np.array(a)) - by)
    return made


def box(x0, x1, y0, y1, z0, z1, colour, part):
    left, right, near, far = min(x0, x1), max(x0, x1), min(z0, z1), max(z0, z1)
    return slab([(left, near), (right, near), (right, far), (left, far)], y0, y1, colour, part)


def across(profile, z0, z1, colour, part):
    return Solid(np.array([[x, y, z0] for x, y in profile]), np.array([[x, y, z1] for x, y in profile]), colour, part)


def spoke(angle, profile, half, colour, part):
    out, side = np.array([cos(angle), 0.0, sin(angle)]), np.array([-sin(angle), 0.0, cos(angle)]) * half
    points = np.array([out * r + np.array([0.0, y, 0.0]) for r, y in profile])
    return Solid(points - side, points + side, colour, part)


def beam(a, b, width, height, colour, part):
    a, b = np.array(a, float), np.array(b, float)
    run = (b - a) / np.linalg.norm(b - a)
    side = np.cross(run, (0.0, 1.0, 0.0))
    side /= np.linalg.norm(side)
    up = np.cross(side, run)
    ring = [side * s * width / 2 + up * u * height / 2 for s, u in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    return Solid(np.array([a + p for p in ring]), np.array([b + p for p in ring]), colour, part)


def clipped(root, far, low, high, clip):
    return [(root, low), (far - clip, low), (far, low + clip), (far, high), (root, high)]


def stepped(top, steps, root, clip):
    made = []
    for far, half, deep in steps:
        made.append((clipped(root, far, top - deep, top + (0.02 if made else 0.0), clip), half))
        top -= deep
    return made


def outline(apothem, angle):
    near = round(angle / (pi / 4)) * pi / 4
    reach = apothem / cos(angle - near)
    return reach * cos(angle), reach * sin(angle)


def flag(plan, name):
    return slab(shrink(plan, GROOVE), -0.06, -vary(0.006, name), pick(TREAD, name), "flag")


def stub_solids(spec, side):
    stub, wall, inner = spec["stubs"][side], spec["wall"], spec["parapet_inner"]
    sign, name, solids = (-1 if side == "west" else 1), side, []
    length = stub["length"]

    def x(out):
        return sign * (wall - out)

    def profile(points):
        return [(x(out), y) for out, y in points]

    solids.append(box(x(0), x(length), -0.4, -0.03, -4.0, 4.0, CORBEL[0], "stub"))
    for row in range(5):
        z0, z1 = -4.0 + 1.6 * row, -2.4 + 1.6 * row
        stops = [0.0, *([length * 0.3, length * 0.68] if row % 2 else [length * 0.47]), length]
        for k, (a, b) in enumerate(pairwise(stops)):
            left, right = sorted((x(a), x(b)))
            solids.append(flag([(left, z0), (right, z0), (right, z1), (left, z1)], f"{name}-{row}-{k}"))
        far = stub["courses"][row]
        solids.append(across(profile(clipped(-stub["root"], far, -1.2, -0.38, 0.3)), z0 + 0.02, z1 - 0.02, pick(CORBEL, name, row), "stub"))
    for far, half, low, high in stub["plinths"]:
        solids.append(across(profile(clipped(-stub["root"], far, low, high + 0.02, 0.35)), -half, half, pick(CORBEL, name, far), "stub"))
    for way in (-1, 1):
        for shape, half in stepped(-1.18, stub["ribs"], -stub["root"], 0.34):
            solids.append(across(profile(shape), way * 3.1 - half, way * 3.1 + half, pick(CORBEL, name, way, shape[2][0]), "stub"))
        z0, z1 = sorted((way * inner, way * (inner + 0.6)))
        for shape, inset, colour in (
                ([(0, -0.9), (length + 0.06, -0.9), (length + 0.06, 0.12), (length - 0.19, 0.3), (0, 0.3)], 0.0, TREAD[1]),
                ([(0.03, 0.28), (length * 0.62, 0.28), (length * 0.6, 0.37), (0.03, 0.37)], 0.03, LINE),
                ([(0, 0.35), (length * 0.62, 0.35), (length * 0.5, 0.7), (0, 0.7)], 0.0, TREAD[0])):
            solids.append(across(profile(shape), z0 + inset, z1 - inset, colour, "parapet"))
    solids.append(across(profile(clipped(-stub["root"], 0.35, -4.6, -3.6, 0.25)), -4.6, 4.6, CORBEL[1], "stub"))
    return solids


def sectors(spec):
    ring, made = spec["ring"], []
    for k in range(8):
        a, b = -pi + k * SIXTEENTH, -pi + (k + 1) * SIXTEENTH
        inner = [(ring["bearing"] * cos(t), ring["bearing"] * sin(t)) for t in (a, b)]
        made.append([outline(ring["floor"], a), outline(ring["floor"], b), inner[1], inner[0]])
    made[0] = [(-ring["floor"], ring["seat"]), made[0][1], made[0][2], (-4.6, ring["seat"])]
    made[-1] = [made[-1][0], (ring["floor"], ring["lap"]), (ring["bearing"], ring["lap"]), made[-1][3]]
    return made


def band(inner, outer, a, b):
    return [outline(inner, a), outline(outer, a), outline(outer, b), outline(inner, b)]


def courses(plan_of, levels, name, part):
    made = []
    for k, (low, high, sunk) in enumerate(levels):
        made.append(slab(plan_of(sunk), low, high, LINE if sunk else pick(TREAD if part == "kerb" else CORBEL, name, k), part))
    return made


def ring_solids(spec):
    ring, solids = spec["ring"], []
    floor, face, gate = ring["floor"], ring["face"], ring["gate"]
    edge_levels = ((-0.34, -0.05, 0.0), (-0.42, -0.33, 0.05), (-0.85, -0.41, 0.0))
    kerb_levels = ((-0.05, 0.1, 0.0), (0.09, 0.16, 0.02), (0.15, ring["kerb"], 0.0))
    for k, plan in enumerate(sectors(spec)):
        solids.append(slab(plan, -0.4, -0.03, CORBEL[0], "ring"))
        angle = -pi + (k + 0.5) * SIXTEENTH
        normal = (cos(angle), sin(angle))
        if k == 0:
            pieces = [cut(plan, (0, 1), -gate), cut(plan, (0, -1), gate)]
        elif k % 2:
            pieces = [cut(plan, normal, 6.5), cut(plan, (-normal[0], -normal[1]), -6.5)]
        else:
            pieces = [plan]
        solids += [flag(piece, f"ring-{k}-{n}") for n, piece in enumerate(pieces)]
    for n in (-3, -2, -1):
        a, b = n * pi / 4 - SIXTEENTH, n * pi / 4 + SIXTEENTH
        solids += courses(lambda sunk, a=a, b=b: band(7.2 + sunk, face - sunk, a, b), edge_levels, f"edge{n}", "ring")
        solids.append(slab(band(7.0, ring["bed"], a, b), -1.15, -0.84, CORBEL[1], "ring"))
        solids += courses(lambda sunk, a=a, b=b: band(floor + sunk, face - sunk, a, b), kerb_levels, f"kerb{n}", "kerb")
        solids += [spoke(n * pi / 4, shape, half, pick(CORBEL, n, half), "ring") for shape, half in stepped(-1.13, ring["face_steps"], ring["root"], 0.26)]
    for sign, south in ((-1, ring["seat"] + 0.26), (1, gate + 0.4)):
        def side(inner, outer, end, sign=sign):
            return lambda sunk: [(sign * (inner + sunk), end - sunk), (sign * (inner + sunk), -(inner + sunk) * tan(SIXTEENTH)),
                                 (sign * (outer - sunk), -(outer - sunk) * tan(SIXTEENTH)), (sign * (outer - sunk), end - sunk)]

        solids += courses(side(7.2, face, south), edge_levels, f"edge{sign}", "ring")
        solids += courses(side(floor, face, -gate - 0.2), kerb_levels, f"kerb{sign}", "kerb")
        solids.append(box(sign * (floor - 0.02), sign * (face + 0.1), -0.8, 0.42, -gate - 0.46, -gate, TREAD[1], "kerb"))
        half = ring["shoulder_half"][0 if sign < 0 else 1]
        steps = [(far, half * share, deep) for far, share, deep in ring["shoulder_steps"]]
        solids += [spoke(0.0 if sign > 0 else pi, shape, wide, pick(CORBEL, sign, wide), "ring") for shape, wide in stepped(-0.72, steps, ring["root"], 0.35)]
    solids.append(box(floor, face + 0.1, -0.8, 0.42, gate, gate + 0.46, TREAD[2], "kerb"))
    seat = ring["seat"]
    solids.append(box(-7.3, -4.6, -0.86, -0.06, seat - 0.2, seat + 0.23, CORBEL[0], "ring"))
    solids += courses(lambda sunk: [(-face, seat + sunk), (-4.6, seat + sunk), (-4.6, seat + 0.26 - sunk), (-face, seat + 0.26 - sunk)], kerb_levels, "seat", "kerb")
    solids.append(box(-face - 0.1, -floor + 0.14, -0.8, 0.42, seat, seat + 0.5, TREAD[2], "kerb"))
    for n in range(4):
        angle = -pi + SIXTEENTH * (2 * n + 1)
        solids += [spoke(angle, shape, half, pick(CORBEL, "corner", n, half), "ring") for shape, half in stepped(-1.12, ring["corner_steps"], ring["root"], 0.3)]
        out, away = np.array([cos(angle), sin(angle)]), np.array([-sin(angle), cos(angle)])
        plan = [tuple(out * r + away * t) for r, t in ((7.95, -0.5), (8.4, -0.5), (8.6, -0.3), (8.6, 0.3), (8.4, 0.5), (7.95, 0.5))]
        solids.append(slab(cut(plan, (0, -1), ring["north"]), -0.86, 0.42, TREAD[n % 3], "kerb"))
    return solids


def plank(name, x0, x1, z0, z1):
    heights = [-vary(0.01, name, end) for end in (0, 1)]
    ends = [np.array([[x, y, z] for z, y in ((z0, -0.125), (z1, -0.125), (z1, top - ARRIS_DEEP), (z1 - ARRIS, top), (z0 + ARRIS, top), (z0, top - ARRIS_DEEP))])
            for x, top in ((x0, heights[0]), (x1, heights[1]))]
    solids = [Solid(ends[0], ends[1], pick(WOOD, name), "plank")]
    for end, x in enumerate((x0 + 0.07, x1 - 0.07)):
        for z in (z0 + 0.08, z1 - 0.08):
            solids.append(box(x - 0.013, x + 0.013, -0.03, heights[end] + 0.003, z - 0.013, z + 0.013, IRON[0], "nail"))
    return solids


def deck_solids(spec, side):
    deck, solids = spec["decks"][side], []
    half, bay = spec["deck_half"], deck.get("bay")
    wide = 2 * half / 5
    for lane in range(5):
        z0, z1 = -half + lane * wide, -half + (lane + 1) * wide
        stops = list(deck["joints"][lane % 2])
        if side == "east" and lane > 2:
            stops[0] = deck["under_stair"]
        z0, z1 = z0 - (vary(0.02, side, "south") if lane == 0 and not bay else 0), z1 + (vary(0.02, side, "north") if lane == 4 and not bay else 0)
        for k, (a, b) in enumerate(pairwise(stops)):
            solids += plank(f"{side}-{lane}-{k}", a, b, z0, z1)
    if bay:
        for way, stops in zip((-1, 1), bay["joints"], strict=True):
            for k, (a, b) in enumerate(pairwise(stops)):
                z0, z1 = sorted((way * half, way * (bay["half"] + vary(0.03, side, way, k))))
                solids += plank(f"{side}-bay{way}-{k}", a, b, z0, z1)
        for x in (bay["x"][0] + 0.08, bay["x"][1] - 0.08):
            solids.append(box(x - 0.05, x + 0.05, -0.03, 0.004, -bay["half"], bay["half"], IRON[0], "iron"))
    a, b = deck["strap"]
    solids.append(box(a, b, -0.03, 0.006, -half - 0.03, half + 0.03, IRON[0], "iron"))
    for k, x in enumerate(deck["bearers"]):
        reach = bay["bearer"] if bay and bay["x"][0] - 0.1 <= x <= bay["x"][1] + 0.1 else deck["bearer"]
        reach += vary(0.06, side, "bearer", k)
        solids.append(box(x - 0.15, x + 0.15, -0.35, -0.115, -reach, reach, pick(FRAME, side, k), "bearer"))
        solids += [box(x - 0.17, x + 0.17, -0.37, -0.13, way * (reach - 0.04), way * (reach + 0.02), pick(IRON, side, k, way), "iron") for way in (-1, 1)]
    for way, line, top, a, b, posts in deck["rails"]:
        solids += [box(x - 0.06, x + 0.06, -0.33, top - 0.02, way * line - 0.06, way * line + 0.06, FRAME[0], "rail") for x in posts]
        solids.append(box(a, b, top - 0.08, top, way * line - 0.05, way * line + 0.05, pick(WOOD, side, way, a), "rail"))
    return solids


def truss_solids(spec, side):
    truss, solids = spec["decks"][side]["truss"], []
    posts, line = truss["posts"], spec["beam_line"]
    for way in (-1, 1):
        z = way * line
        for k, (a, b) in enumerate(pairwise((truss["beam"][0], *posts, truss["beam"][1]))):
            solids.append(box(a, b, -0.72, -0.34, z - 0.14, z + 0.14, pick(FRAME, side, way, k), "beam"))
        for x in posts:
            solids.append(box(x - 0.17, x + 0.17, -0.735, -0.325, z - 0.155, z + 0.155, IRON[1], "iron"))
            solids.append(box(x - 0.12, x + 0.12, -2.14, -0.7, z - 0.12, z + 0.12, FRAME[0], "post"))
            solids.append(box(x - 0.17, x + 0.17, -2.28, -2.12, way * (line - 0.17), way * (line + 0.28), IRON[0], "iron"))
        foot, head = truss["strut"]
        solids.append(beam((*foot, z), (*head, z), 0.24, 0.24, FRAME[1], "strut"))
        points = [truss["anchors"][0], *((x, -2.2) for x in posts), truss["anchors"][1]]
        solids += [beam((*a, way * (line + 0.22)), (*b, way * (line + 0.22)), 0.07, 0.07, IRON[1], "rod") for a, b in pairwise(points)]
    for x in posts:
        solids += [beam((x, -2.0, -way * line), (x, -0.85, way * line), 0.12, 0.12, FRAME[0], "brace") for way in (-1, 1)]
    return solids


def solids_of(spec):
    return [*stub_solids(spec, "west"), *stub_solids(spec, "east"), *ring_solids(spec), *deck_solids(spec, "west"), *deck_solids(spec, "east"),
            *truss_solids(spec, "west"), *truss_solids(spec, "east")]


def middle_of(spec):
    low, high = box_of(solids_of(spec))
    return np.array([(low[0] + high[0]) / 2, 0.0, (low[2] + high[2]) / 2])


def build(spec):
    mesh, middle = MeshBuilder(), middle_of(spec)
    for solid in solids_of(spec):
        add_solid(mesh, solid, middle)
    return mesh


def kept_clear(spec):
    made = []
    for side, sign in (("west", -1), ("east", 1)):
        end = spec["wall"] - spec["stubs"][side]["length"]
        for way in (-1, 1):
            made.append((sign * spec["wall"], way * spec["parapet_inner"], sign * end, way * (spec["parapet_inner"] + 0.6)))
        made += [(a, way * (line - 0.06), b, way * (line + 0.06)) for way, line, _top, a, b, _posts in spec["decks"][side]["rails"]]
    ring = spec["ring"]
    made.append((-3.2, -ring["face"], 3.2, -ring["floor"]))
    return [(min(a, c), min(b, d), max(a, c), max(b, d)) for a, b, c, d in made]


def piece_record(spec):
    low, high = box_of(solids_of(spec))
    middle = middle_of(spec)
    solid = [[round(float(v), 3) + 0.0 for v in (middle[0] - x1, middle[2] - z1, middle[0] - x0, middle[2] - z0)] for x0, z0, x1, z1 in kept_clear(spec)]
    width, height, depth = (round(float(v), 2) for v in high - low)
    return {"path": "res://" + MODEL.relative_to(ROOT).as_posix(), "width": width, "depth": depth, "height": height, "centre": False,
            "kit": "moria-chimney", "item": 2, "stand_in": "deck",
            "what": "The crossing of Durin's Chimney: broken stone stubs on clipped corbels, weathered planks on trussed timbers with tarnished iron, and the "
                    "angular half ring of stone round the pillar that joins them to the stair's foot",
            "gem": {"size": [width, depth], "floor": 0.0, "sink": 0.0, "doors": [0, 180], "solid": solid,
                    "measured": "Generated in metres, the origin at the middle of its plan at the height of the walked floor. Doors 0 and 180, west and east: the "
                                "two roads walk onto it. The pillar and the stair are moria_chimney_stair's."}}


def gem_at(spec, pillar):
    middle = middle_of(spec)
    return [round(float(pillar[0] + middle[0]), 3), round(float(pillar[1] - middle[2]), 3)]


def write_all(path=MODEL):
    return write_glb(Path(path), build(read_spec()), {"generator": "tools/house_lab/chimney_crossing.py", "part": Path(path).stem})


if __name__ == "__main__":
    print(write_all())
