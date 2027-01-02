from __future__ import annotations

import json
import math
from itertools import pairwise
from pathlib import Path

from tools.house_lab import block_roof, door_iron, elven_dress
from tools.house_lab.beorn_hall import Rows

SPACE = "space:house-12344"
ROOMS = ["12344", "12345"]
WAY = "12343:north|12344:south"
LOOKS = Path(__file__).resolve().parents[2] / "data/house_kit/elven_looks.json"
OPENING = {"width": 2.8, "height": 3.6, "shape": "square", "depth": 0.4}
HALF, BACK, PORCH, TOP = 4.0, -9.5, 1.52, 5.6
IVORY, SHADE, VEIN, ICE = "f2efe6", "c7cdd0", "7c8991", "f9f8f2"
MARBLE = "white_stone"
PULL = (1.17, -0.36)


def fracture(rows: Rows, name: str, bends: list[tuple[float, float]], out: float, side: int = 0) -> None:
    for i, ((x, y), (a, b)) in enumerate(pairwise(bends)):
        at = (x + a) / 2
        origin = (out, (y + b) / 2, -at) if side else (at, (y + b) / 2, out)
        roll = math.degrees(math.atan2(b - y, a - x))
        rows.add(f"vein/{name}/{i}", "fissure", "box", origin, (math.hypot(b - y, a - x) + 0.012, 0.026, 0.014),
                 90 if side else 0, "cut_stone", VEIN, roll=roll, detail=1)


def porch(rows: Rows) -> None:
    spots = [-3.88, -2.86, -1.84, 1.84, 2.86, 3.88]
    rows.box("porch/base", "plinth", (-4.47, -5.6, -0.02), (4.47, 0.0, 2.26), "stone")
    for hand in (-1, 1):
        rows.add(f"porch/{hand}/terrace", "socle", "box", (hand * 2.99, 0.05, 1.27), (3.1, 0.1, 2.52), material="pale_ashlar")
        rows.add(f"porch/{hand}/step", "socle", "box", (hand * 2.99, 0.14, 1.16), (3, 0.08, 2.28), material=MARBLE, colour=IVORY)
    for i, x in enumerate(spots):
        key = f"porch/{i}"
        rows.add(key + "/shoe", "socle", "box", (x, 0.13, PORCH), (0.86, 0.26, 0.9), material="pale_ashlar")
        rows.add(key + "/column", "leaf_column", "profile", (x, 2.77, PORCH), (0.64, 5.06, 0.64),
                 material=MARBLE, colour=ICE, **elven_dress.seen((0.4, 5.06, 0.4)))
        rows.add(key + "/abacus", "abacus", "box", (x, 5.37, PORCH), (0.76, 0.18, 0.76), material=MARBLE, colour=IVORY)
    rows.box("porch/beam", "architrave", (-4.4, 5.45, -0.08), (4.4, TOP, 1.98), MARBLE, SHADE)
    rows.box("porch/cornice", "cornice", (-4.48, TOP, 1.05), (4.48, TOP + 0.18, 2.1), MARBLE, ICE)
    rows.add("porch/arch", "front_arch", "profile", (0.0, 4.47, PORCH), (3.68, 2.08, 0.25), material=MARBLE,
             colour=IVORY, **elven_dress.seen((3.68, 0.16, 0.2), (0.0, 0.96, 0.0)))


def walls(rows: Rows) -> None:
    half, high = OPENING["width"] / 2, OPENING["height"]
    rows.box("hall/base", "plinth", (-4.21, -5.6, BACK - 0.18), (4.21, 0, -0.02), "stone")
    rows.box("hall/back", "wall", (-HALF, 0.0, BACK), (HALF, TOP, BACK + 0.4), MARBLE, IVORY)
    rows.box("hall/lintel", "wall", (-half, high, -0.4), (half, TOP, 0), MARBLE, IVORY)
    rows.add("door/marble", "door_leaf", "box", (0, high / 2, -0.10), (half * 2, high, 0.2),
             material=MARBLE, colour=IVORY, pivot=[-half, 0.0, -0.1], axis=1.0, role="leaf")
    rows.rows[-1] = door_iron.rosettes(rows.rows[-1], *PULL)
    for hand, name in ((-1, "west"), (1, "east")):
        x = hand * HALF
        rows.add(name + "/side", "wall", "box", (x - hand * 0.2, TOP / 2, BACK / 2), (0.4, TOP, -BACK - 0.8), material=MARBLE, colour=IVORY)
        rows.add(name + "/front", "wall", "box", (hand * (HALF + half) / 2, TOP / 2, -0.2), (HALF - half, TOP, 0.4), material=MARBLE, colour=IVORY)
        rows.add(name + "/jamb", "jamb", "box", (hand * (half + 0.12), high / 2, 0), (0.24, high, 0.54), material=MARBLE, colour=SHADE)
        rows.add(name + "/course", "socle", "box", (x, 0.28, BACK / 2), (0.32, 0.56, -BACK + 0.1), material="pale_ashlar")
        rows.add(name + "/eave", "cornice", "box", (x, TOP - 0.12, BACK / 2), (0.42, 0.24, -BACK + 0.16), material=MARBLE, colour=ICE)
        for i, z in enumerate((-1.6, -4.7, -7.8)):
            if name == "west" and i == 1:
                continue
            rows.add(f"{name}/light/{i}", "look_window", "profile", (x + hand * 0.13, 3.38, z), (1.56, 2.74, 0.35),
                     hand * 90, MARBLE, ICE, **elven_dress.seen((1.1, 2.5, 0.1)))
    rows.box("hall/door-head", "architrave", (-1.75, high, -0.34), (1.75, high + 0.22, 0.24), MARBLE, ICE)
    fracture(rows, "entry", [(2.25, 5.46), (2.43, 4.7), (2.39, 4.39), (2.97, 3.55), (2.87, 2.85), (3.08, 2.63)], 0.003)
    fracture(rows, "entry-spur", [(2.97, 3.55), (3.24, 3.43), (3.55, 3.08)], 0.003)
    fracture(rows, "east", [(5.9, 5.4), (6.2, 4.6), (6.12, 4.4), (6.35, 3.21), (6.22, 2.24), (6.77, 1.45), (6.74, 0.4)], HALF + 0.003, 1)


def sanctuary(rows: Rows) -> None:
    rows.box("cell/base", "plinth", (-5.47, -5.6, -6.49), (-4.21, 0, -2.91), "stone")
    rows.box("cell/wall", "wall", (-5.36, 0, -6.4), (-3.95, 4.23, -3.0), MARBLE, IVORY)
    rows.add("cell/window", "look_window", "profile", (-5.49, 2.35, -4.7), (1.56, 2.5, 0.35), -90, MARBLE, ICE,
             **elven_dress.seen((1.1, 2.2, 0.1)))
    rows.prism("cell/gable", "gable", [(-5.36, 4.18), (-5.36, 4.27), (-3.95, 5.04), (-3.95, 4.18)], "z", -6.4, -3.0, MARBLE, IVORY)
    rows.prism("cell/cap", "roof_plane", [(-5.59, 4.10), (-5.59, 4.32), (-3.93, 5.23), (-3.93, 5.01)], "z", -6.64, -2.76, "white_tile")


def roof(rows: Rows) -> None:
    looks = json.loads(LOOKS.read_text(encoding="utf-8"))
    profile = block_roof.Profile(**{**looks["shapes"]["gentle"]["profile"], "wall_top": TOP, "eave": 1.0, "thick": 0.2})
    reach = HALF + profile.eave
    front, back = 2.28, BACK - 0.68
    ridge = profile.height(0.0, HALF)
    for hand in (-1, 1):
        for i, (start, end) in enumerate(pairwise(block_roof.STEPS)):
            x, a = hand * reach * start, hand * reach * end
            y, b = profile.height(abs(x), HALF), profile.height(abs(a), HALF)
            key = f"slope/{hand}/{i}"
            section = [(x, y), (a, b), (a, b - profile.thick), (x, y - profile.thick)]
            rows.prism(key, "roof_plane", section, "z", back, front, "white_tile", "d3d9db")
            if start < HALF / reach:
                gable = [(x, y - 0.16), (a, b - 0.16), (a, TOP - 0.03), (x, TOP - 0.03)]
                rows.prism(key + "/vault", "gable", gable, "z", BACK, 1.32, "pale_ashlar", SHADE)
            for name, low in (("face", front - 0.12), ("rear", back - 0.06)):
                lip = [(x, y + 0.025), (a, b + 0.025), (a, b - 0.29), (x, y - 0.29)]
                rows.prism(key + "/" + name, "verge", lip, "z", low, low + 0.18, MARBLE, ICE)
    rows.add("gable/tree", "gable_tracery_tree", "profile", (0, TOP + 1.74, 1.73), (7.4, 3.32, 0.12),
             material=MARBLE, colour=ICE, **elven_dress.seen((0.12, 3.32, 0.1)))
    rows.add("gable/star", "gable_tracery_star", "profile", (0, TOP + 1.56, BACK - 0.005), (7.3, 3.2, 0.12),
             180, MARBLE, ICE, **elven_dress.seen((0.12, 3.2, 0.1)))
    for i in range(4):
        span = (front - back) / 4
        rows.add(f"ridge/{i}", "crest_bud", "profile", (0, ridge + 0.34, back + (i + 0.5) * span), (span, 0.9, 0.34),
                 90, MARBLE, SHADE, **elven_dress.seen((span, 0.22, 0.28), (0, -0.29, 0)))
    rows.add("ridge/finial", "finial_bud", "profile", (0, ridge + 1.25, front - 0.21), (0.7, 2.8, 0.7),
             material=MARBLE, colour=ICE, **elven_dress.seen((0.18, 2.5, 0.18)))


def plan() -> dict:
    rows = Rows(SPACE)
    walls(rows)
    porch(rows)
    sanctuary(rows)
    roof(rows)
    return {"key": "alkarambar", "family": "elven", "old": False, "rooms": ROOMS, "way": WAY, "opening": OPENING,
            "door_foot": [0.0, 0.0, 0.0], "door_side": "south", "leaf_kind": "plank", "placements": rows.rows}
