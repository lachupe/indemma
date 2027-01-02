import json
from itertools import pairwise
from math import cos, pi, radians, sin
from pathlib import Path

import numpy as np

from tools.house_lab import chimney_stair as stair
from tools.house_lab.havens_small import MeshBuilder, write_glb

ROOT = Path(__file__).resolve().parents[2]
SPEC = Path(__file__).with_suffix(".json")
MODEL = ROOT / "assets/house_parts/moria/chimney-upper.glb"
PIECE = "moria_chimney_upper"


def read_spec():
    return json.loads(SPEC.read_text())


def tread_heights(spec):
    heights = []
    for count, rise in spec["risers"]:
        for _ in range(count):
            heights.append((heights[-1] if heights else 0.0) + rise)
    return heights + [heights[-1]] * spec["level"]


def angles(spec, k):
    return radians(spec["start_deg"] + k * spec["turn_deg"]), radians(spec["start_deg"] + (k + 1) * spec["turn_deg"])


def core_solids(spec):
    core, solids = spec["core"], []
    for course, (bottom, top) in enumerate(pairwise(np.linspace(core["bottom"], core["top"], core["courses"] + 1))):
        out = spec["radius"]["core"] - core["recess"] * (course % 2)
        plan = [(out * cos(2 * pi * k / core["sides"]), out * sin(2 * pi * k / core["sides"])) for k in range(core["sides"])]
        solids.append(stair.slab(plan, bottom, top, stair.CORE[course % len(stair.CORE)], "core"))
    return solids


def tread_solids(spec):
    inner, half, solids = spec["radius"]["bearing"], radians(spec["turn_deg"]) / 2, []
    for k, top in enumerate(tread_heights(spec)):
        (start, end), above = angles(spec, k), 0.0
        for course, (outer, depth) in enumerate(spec["corbels"]):
            corner = outer / cos(half)
            plan = [(r * cos(a), r * sin(a)) for r, a in ((inner, start), (corner, start), (corner, end), (inner, end))]
            stone = stair.TREAD[k % len(stair.TREAD)] if course == 0 else stair.CORBEL[(k + course) % len(stair.CORBEL)]
            solids.append(stair.slab(plan, top - depth, top - above, stone, "tread" if course == 0 else "corbel"))
            above = depth
    return solids


def haunch_solids(spec):
    haunch, under, inner, solids = spec["haunches"], spec["corbels"][0][1], spec["radius"]["bearing"] + 0.1, []
    for k, top in enumerate(tread_heights(spec)):
        if k % haunch["every"] != haunch["first"]:
            continue
        angle = sum(angles(spec, k)) / 2
        side = np.array([-sin(angle), 0.0, cos(angle)]) * haunch["width"] / 2
        profile = [stair.at(r, angle, top - depth) for r, depth in
                   ((inner, under), (haunch["reach"], under), (haunch["reach"], haunch["lip"]), (inner, haunch["depth"]))]
        solids.append(stair.Solid(np.array([p - side for p in profile]), np.array([p + side for p in profile]), stair.CORBEL[0], "haunch"))
    return solids


def solids_of(spec):
    return [*core_solids(spec), *tread_solids(spec), *haunch_solids(spec)]


def middle_of(spec):
    low, high = stair.box_of(solids_of(spec))
    return np.array([(low[0] + high[0]) / 2, -spec["lift"], (low[2] + high[2]) / 2])


def build(spec):
    mesh, middle = MeshBuilder(), middle_of(spec)
    for solid in solids_of(spec):
        stair.add_solid(mesh, solid, middle)
    return mesh


def climb_points(spec):
    points = [np.array([x, 0.0, z]) for x, z in spec["approach"]]
    for k, height in enumerate(tread_heights(spec)):
        angle = sum(angles(spec, k)) / 2
        points.append(stair.at(spec["radius"]["walk"], angle, height))
    return points + [np.array([x, spec["deck"]["height"], z]) for x, z in spec["leave"]]


def framed(spec, point):
    middle = middle_of(spec)
    return [round(float(v), 3) + 0.0 for v in (middle[0] - point[0], point[1] - middle[1], middle[2] - point[2])]


def piece_record(spec):
    low, high = stair.box_of(solids_of(spec))
    width, height, depth = (round(float(v), 2) for v in high - low)
    return {"path": "res://" + MODEL.relative_to(ROOT).as_posix(), "width": width, "depth": depth, "height": height, "centre": False,
            "kit": "moria-chimney", "item": 3, "rock_grain": True,
            "what": "The stair of Durin's Chimney from the broken landing round the pillar to the great arch: angular treads on stepped corbels and "
                    "raking haunches built into a sixteen-sided collar of masonry",
            "gem": {"size": [width, depth], "floor": 0.0, "sink": 0.0, "doors": [0, 180], "solid": [],
                    "measured": "Generated in metres, the origin at the middle of its plan on the floor of the ring, one storey under the landing it starts from."}}


def climb_record(spec, foot, seat, gem):
    return {"foot": foot, "seat": seat, "gem": gem, "climb": [framed(spec, point) for point in climb_points(spec)]}


def gem_at(spec, pillar):
    middle = middle_of(spec)
    return [round(float(pillar[0] + middle[0]), 3), round(float(pillar[1] - middle[2]), 3) + 0.0]


def write_all(path=MODEL):
    return write_glb(Path(path), build(read_spec()), {"generator": "tools/house_lab/chimney_upper.py", "part": Path(path).stem})


if __name__ == "__main__":
    print(write_all())
