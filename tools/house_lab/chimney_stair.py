import json
from dataclasses import dataclass
from itertools import pairwise
from math import cos, pi, radians, sin
from pathlib import Path

import numpy as np

from tools.house_lab.havens_small import MeshBuilder, srgb_hex, write_glb

ROOT = Path(__file__).resolve().parents[2]
SPEC = Path(__file__).with_suffix(".json")
MODEL = ROOT / "assets/house_parts/moria/chimney-stair.glb"
PIECE = "moria_chimney_stair"
CORE = ("6f6c66", "67645f", "75716a")
TREAD = ("8b877d", "837f76", "918c81")
CORBEL = ("726e67", "6a6760")
GRID = 0.8
INTO_FIRST = 0.25
SOLID_CORNERS = (15, 30, 45, 60, 75)


@dataclass
class Solid:
    low: np.ndarray
    high: np.ndarray
    colour: str
    part: str


def read_spec():
    return json.loads(SPEC.read_text())


def at(radius, angle, height):
    return np.array([radius * cos(angle), height, radius * sin(angle)])


def slab(plan, bottom, top, colour, part):
    return Solid(np.array([[x, bottom, z] for x, z in plan]), np.array([[x, top, z] for x, z in plan]), colour, part)


def turn_of(spec):
    return pi / len(spec["treads"])


def core_solids(spec):
    core, radius = spec["core"], spec["radius"]["core"]
    levels = np.linspace(core["bottom"], core["top"], core["courses"] + 1)
    solids = []
    for course, (bottom, top) in enumerate(pairwise(levels)):
        out = radius - core["recess"] * (course % 2)
        plan = [(out * cos(2 * pi * k / core["sides"]), out * sin(2 * pi * k / core["sides"])) for k in range(core["sides"])]
        solids.append(slab(plan, bottom, top, CORE[course % len(CORE)], "core"))
    return solids


def tread_solids(spec):
    inner, turn, solids = spec["radius"]["bearing"], turn_of(spec), []
    for k, top in enumerate(spec["treads"]):
        start, end, above = k * turn, (k + 1) * turn, 0.0
        for course, (outer, depth) in enumerate(spec["corbels"]):
            corner = outer / cos(turn / 2)
            plan = [(r * cos(a), r * sin(a)) for r, a in ((inner, start), (corner, start), (corner, end), (inner, end))]
            stone = TREAD[k % len(TREAD)] if course == 0 else CORBEL[(k + course) % len(CORBEL)]
            solids.append(slab(plan, top - depth, top - above, stone, "tread" if course == 0 else "corbel"))
            above = depth
    return solids


def haunch_solids(spec):
    haunch, turn, solids = spec["haunches"], turn_of(spec), []
    under = spec["corbels"][0][1]
    inner = spec["radius"]["bearing"] + 0.1
    for k in haunch["treads"]:
        angle, top = (k + 0.5) * turn, spec["treads"][k]
        side = np.array([-sin(angle), 0.0, cos(angle)]) * haunch["width"] / 2
        profile = [at(r, angle, top - depth) for r, depth in
                   ((inner, under), (haunch["reach"], under), (haunch["reach"], haunch["lip"]), (inner, haunch["depth"]))]
        solids.append(Solid(np.array([p - side for p in profile]), np.array([p + side for p in profile]), CORBEL[0], "haunch"))
    return solids


def landing_solids(spec):
    landing, above, solids = spec["landing"], 0.0, []
    for course, (end, depth, half) in enumerate(landing["courses"]):
        plan = [(-end, -half), (-spec["radius"]["bearing"], -half), (-spec["radius"]["bearing"], half), (-end, half)]
        stone = TREAD[0] if course == 0 else CORBEL[course % len(CORBEL)]
        solids.append(slab(plan, landing["height"] - depth, landing["height"] - above, stone, "landing" if course == 0 else "corbel"))
        above = depth
    return solids


def solids_of(spec):
    return [*core_solids(spec), *tread_solids(spec), *haunch_solids(spec), *landing_solids(spec)]


def box_of(solids):
    points = np.concatenate([np.concatenate((each.low, each.high)) for each in solids])
    return points.min(axis=0), points.max(axis=0)


def middle_of(spec):
    low, high = box_of(solids_of(spec))
    return np.array([(low[0] + high[0]) / 2, 0.0, (low[2] + high[2]) / 2])


def add_solid(mesh, solid, middle):
    low, high = solid.low - middle, solid.high - middle
    centre = np.concatenate((low, high)).mean(axis=0)
    count = len(low)
    faces = [list(low), list(high)]
    faces += [[low[k], low[(k + 1) % count], high[(k + 1) % count], high[k]] for k in range(count)]
    for face in faces:
        outward = np.cross(face[1] - face[0], face[2] - face[0])
        ordered = face if outward @ (np.mean(face, axis=0) - centre) > 0 else face[::-1]
        mesh.add_fan(ordered, srgb_hex(solid.colour))


def build(spec):
    mesh, middle = MeshBuilder(), middle_of(spec)
    for solid in solids_of(spec):
        add_solid(mesh, solid, middle)
    return mesh


def walked_height(spec, x, z):
    landing = spec["landing"]
    if -landing["end"] <= x <= -spec["radius"]["core"] and abs(z) <= landing["half_width"]:
        return landing["height"]
    step = int(np.arctan2(z, x) / turn_of(spec))
    return spec["treads"][min(max(step, 0), len(spec["treads"]) - 1)]


def climb_points(spec):
    turn, radius = turn_of(spec), spec["radius"]["walk"]
    steps = [INTO_FIRST, *(k + 0.5 for k in range(1, len(spec["treads"])))]
    plan = [(radius * cos(step * turn), radius * sin(step * turn)) for step in steps]
    plan.append((-radius - 1.5, 0.0))
    return [np.array([x, walked_height(spec, x, z), z]) for x, z in plan]


def framed(spec, point):
    middle = middle_of(spec)
    return [round(float(v), 3) + 0.0 for v in (middle[0] - point[0], point[1], middle[2] - point[2])]


def solid_boxes(spec):
    core, high = spec["radius"]["core"], box_of(solids_of(spec))[1]
    made = [(-core * cos(radians(a)), -core * sin(radians(a)), core * cos(radians(a)), core * sin(radians(a))) for a in SOLID_CORNERS]
    return [*made, (-spec["radius"]["outer"], spec["landing"]["half_width"], high[0], high[2])]


def pillar_record(spec):
    core = spec["core"]
    middle = framed(spec, np.zeros(3))
    return {"at": [middle[0], middle[2]], "radius": spec["radius"]["core"], "sides": core["sides"], "recess": core["recess"], "foot": core["bottom"],
            "top": core["top"], "course": round((core["top"] - core["bottom"]) / core["courses"], 6), "colours": list(CORE)}


def piece_record(spec):
    low, high = box_of(solids_of(spec))
    solid = [framed(spec, np.array([x1, 0.0, z1]))[::2] + framed(spec, np.array([x0, 0.0, z0]))[::2]
             for x0, z0, x1, z1 in solid_boxes(spec)]
    width, height, depth = (round(float(v), 2) for v in high - low)
    return {"path": "res://" + MODEL.relative_to(ROOT).as_posix(), "width": width, "depth": depth, "height": height, "centre": False,
            "kit": "moria-chimney", "item": 1, "rock_grain": True,
            "what": "The surviving half turn of the stair round the pillar of Durin's Chimney: angular treads on stepped corbels and raking "
                    "haunches built into a sixteen-sided core, and the broken landing at its head",
            "gem": {"size": [width, depth], "floor": 0.0, "sink": 0.0, "doors": [0, 180], "solid": solid, "pillar": pillar_record(spec),
                    "measured": "Generated in metres, the origin at the middle of its plan on the floor at the stair's foot. Doors 0 and 180, east and west: the "
                                "floor round the other side of the pillar passes it."}}


def top_record(spec, foot, gem):
    landing = spec["landing"]
    half = landing["half_width"]
    columns = round((landing["end"] - 6.0) / GRID)
    corner = framed(spec, np.array([-landing["end"] + columns * GRID, 0.0, half]))
    stand = framed(spec, np.array([-landing["stand"], 0.0, 0.0]))
    return {"foot": foot, "gem": gem, "corner": [corner[0], corner[2]], "step": GRID, "stand": [stand[0], stand[2]],
            "heights": [[landing["height"]] * (columns + 1) for _ in range(round(2 * half / GRID) + 1)],
            "climb": [framed(spec, point) for point in climb_points(spec)]}


def gem_at(spec, pillar):
    middle = middle_of(spec)
    return [round(float(pillar[0] + middle[0]), 3), round(float(pillar[1] - middle[2]), 3)]


def write_all(path=MODEL):
    return write_glb(Path(path), build(read_spec()), {"generator": "tools/house_lab/chimney_stair.py", "part": Path(path).stem})


if __name__ == "__main__":
    print(write_all())
