from __future__ import annotations

import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.shared import surface_rank
from bake.shared.grid import CELL_UNITS, LEVEL_HEIGHT
from tools.house_lab.gate_tower import Tower, box_of
from tools.house_lab.rough import mixed
from tools.house_lab.shut_door import rows as shut_door

SHELL_PATH = ROOT / "data" / "house_kit" / "shells" / "tharbad-ruined-tower.json"
WALKS_PATH = ROOT / "data" / "house_kit" / "roof_walks.json"
ROOF_KEY = "mume:4275766"
ROOF_STOREY = 3
SIDES = 64
LIFT = surface_rank.offset("cover")
HALF = CELL_UNITS / 2
TOWER_HALF = HALF - 1.0
CAP_RADIUS = 2.4
DEEP = -1.2
BATTER = 0.21
DRUM_LEAN = 0.09
DRUM_ROWS = 8
CORBEL = 0.5
CORBEL_OUT = 0.16
STONE_ROWS = 4
STONE = "stone"
BRICK = "red_brick"
CURB_ROUND = 24
CURB_IN, CURB_OUT, CURB_HIGH, CURB_SUNK = 2.6, 2.9, 0.1, 0.04
LEAF_AT = 7.38
PORCH_WIDE, PORCH_TALL, PORCH_FROM, PORCH_TO = 4.0, 4.0, 6.5, HALF - 0.05
DOORWAY = (2.3, 3.1)


def roof_rise() -> float:
    with open(WALKS_PATH, encoding="utf-8") as handle:
        return float(json.load(handle)["rooms"][ROOF_KEY]["rise"])


def band(tower: Tower, part: str, rings: list[tuple[float, float]], material: str, closed: bool = False) -> None:
    count = len(rings)
    points = [tower.at(360.0 * i / SIDES, out, y) for out, y in rings for i in range(SIDES)]
    faces = [[ring * SIDES + i, (ring + 1) * SIDES + i, (ring + 1) * SIDES + (i + 1) % SIDES, ring * SIDES + (i + 1) % SIDES] for ring in range(count - 1) for i in range(SIDES)]
    if closed:
        faces.append(list(reversed(range((count - 1) * SIDES, count * SIDES))))
    tower.site.hull(f"old_tower/{part}", part, points, faces, material)


def courses(tower: Tower, part: str, low: float, high: float, near: float, far: float, rows: int, material: str) -> None:
    for row in range(rows):
        a, b = row / rows, (row + 1) / rows
        band(tower, part, [(mixed(near, far, a), mixed(low, high, a)), (mixed(near, far, b), mixed(low, high, b))], material)


def porch(tower: Tower) -> None:
    jamb = (PORCH_WIDE - DOORWAY[0]) / 2
    depth = PORCH_TO - PORCH_FROM
    middle = (PORCH_TO + PORCH_FROM) / 2
    for side in (-1.0, 1.0):
        tower.site.rows.append(box_row("tower_stone", (side * (DOORWAY[0] + jamb) / 2, DOORWAY[1] / 2, middle), (jamb, DOORWAY[1], depth), STONE))
    tower.site.rows.append(box_row("tower_stone", (0.0, (DOORWAY[1] + PORCH_TALL) / 2, middle), (PORCH_WIDE, PORCH_TALL - DOORWAY[1], depth), STONE))
    lintel = {"size": [DOORWAY[0], 0.9, depth], "origin": [0.0, DOORWAY[1] + 0.45, LEAF_AT], "yaw": 0.0}
    tower.site.rows.extend(shut_door(lintel))


def curb(tower: Tower) -> None:
    rise = roof_rise()
    floor = ROOF_STOREY * LEVEL_HEIGHT + LIFT

    def lid(out: float) -> float:
        return floor + rise * (TOWER_HALF - out) / (TOWER_HALF - CAP_RADIUS)

    for i in range(CURB_ROUND):
        points = []
        for angle in (360.0 * i / CURB_ROUND, 360.0 * (i + 1) / CURB_ROUND):
            for out in (CURB_IN, CURB_OUT):
                points += [tower.at(angle, out, lid(out) - CURB_SUNK), tower.at(angle, out, lid(out) + CURB_HIGH)]
        faces = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]
        tower.site.hull("old_tower/tower_curb", "tower_curb", points, faces, STONE)


def box_row(part: str, origin: tuple[float, float, float], size: tuple[float, float, float], material: str) -> dict:
    return {"key": f"old_tower/{part}/{origin[0]:.2f}/{origin[1]:.2f}", "part": part, "shape": "box", "role": "exterior", "layer": "wall",
            "origin": [round(v, 3) for v in origin], "size": [round(v, 3) for v in size], "yaw": 0.0, "pitch": 0.0, "material": material}


def build() -> list[dict]:
    tower = Tower("tharbad-ruined-tower", (0.0, 0.0))
    floor = ROOF_STOREY * LEVEL_HEIGHT + LIFT
    drum_foot = floor - LEVEL_HEIGHT
    foot = TOWER_HALF + BATTER
    neck = TOWER_HALF - DRUM_LEAN
    under = floor - CORBEL
    band(tower, "tower_stone", [(foot, DEEP), (foot, 0.0)], STONE)
    courses(tower, "tower_stone", 0.0, drum_foot, foot, TOWER_HALF + DRUM_LEAN, STONE_ROWS, STONE)
    courses(tower, "tower_brick", drum_foot, under, TOWER_HALF + DRUM_LEAN, neck, DRUM_ROWS, BRICK)
    band(tower, "tower_corbel", [(neck, under), (TOWER_HALF + CORBEL_OUT, under), (TOWER_HALF + CORBEL_OUT, floor), (TOWER_HALF, floor)], STONE)
    band(tower, "tower_roof", [(TOWER_HALF, floor), (CAP_RADIUS, floor + roof_rise())], BRICK, closed=True)
    curb(tower)
    porch(tower)
    return tower.site.rows


def shell(rows: list[dict]) -> dict:
    low, high = box_of(rows)
    return {"schema": "house-shell-1", "key": "tharbad-ruined-tower", "family": "timber_house", "old": False, "rooms": ["11491", "11492", "116238"], "low": low,
            "size": [round(b - a, 3) for a, b in zip(low, high, strict=True)], "faces": {}, "doorways": ["front"],
            "door_foot": [0.0, 0.0, round(PORCH_TO, 3)], "placements": rows}


def main() -> None:
    SHELL_PATH.parent.mkdir(parents=True, exist_ok=True)
    SHELL_PATH.write_text(json.dumps(shell(build()), separators=(",", ":")) + "\n", encoding="utf-8")
    print(f"wrote {SHELL_PATH}: {len(build())} pieces, {math.tau * TOWER_HALF:.1f} m round")


if __name__ == "__main__":
    main()
