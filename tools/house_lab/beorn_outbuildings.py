from __future__ import annotations

import json
import sys
from dataclasses import dataclass
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from bake.edges.plots import NARROW_PAINTED_DOOR, painted_wall
from bake.edges.plots_beside import open_walls
from bake.shared.grid import CELL_UNITS as CELL
from tools.house_lab import beorn_hall as hall
from tools.house_lab import shut_door

PATH = ROOT / "data/house_kit/beorn_crowns.json"
DOOR_WIDTH, DOOR_HEIGHT = 2.95, 3.5
WALL_PROUD = 0.46
THICK = 0.60
STEP = 0.52
ROOF_OVER = 0.80


@dataclass(frozen=True)
class House:
    name: str
    room: str
    key: str
    width: float
    depth: float
    wall_top: float
    door_side: str
    covered: bool
    neighbour: str
    roof: str


HOUSES = (
    House("stable", "9702", "mume:10257530", 12.5, 5.0, 4.15, "east", False, "mume:6460537", "home_thatch"),
    House("granary", "9704", "mume:11188952", 5.0, 5.0, 5.2, "west", True, "mume:2004822", "shingle"),
)
SIDES = {"east": (1, True), "west": (-1, True), "south": (1, False), "north": (-1, False)}


def spot(house: House, side: str, along: float, y: float, proud: float = WALL_PROUD) -> tuple[float, float, float]:
    sign, along_z = SIDES[side]
    fixed = sign * ((house.width if along_z else house.depth) / 2 + proud)
    return (fixed, y, along) if along_z else (along, y, fixed)


def wall(house: House, side: str, opening: bool, door_width: float = DOOR_WIDTH, door_height: float = DOOR_HEIGHT) -> tuple[list[dict], dict]:
    _, along_z = SIDES[side]
    half = (house.depth if along_z else house.width) / 2
    rows = hall.Rows(f"beorn-{house.name}-{side}")
    yaw = 90.0 if along_z else 0.0
    jamb = door_width / 2 + THICK / 2
    courses = round(house.wall_top / STEP)
    for i in range(courses):
        y = (i + 0.5) * house.wall_top / courses
        top = y + THICK / 2
        low = y - THICK / 2
        end = half + (0.50 if (i % 2 == 0) == along_z else 0.16)
        spans = [(-end, end)]
        if opening and low < door_height:
            spans = [(-end, -jamb), (jamb, end)]
        for start, finish in spans:
            for k, (a, b) in enumerate(hall.cut(rows.rng, start, finish)):
                rows.log(f"{side}/course/{i}/{start}/{k}", spot(house, side, (a+b)/2, y), b-a, yaw, THICK)
        if opening and low < door_height < top:
            rows.add(f"{side}/head/{i}", "door_head", "box", spot(house, side, 0.0, (top+door_height)/2),
                     (2*jamb, top-door_height, THICK), yaw, "plank", hall.DARK_LOG)
    if opening:
        for sign in (-1, 1):
            rows.log(f"{side}/jamb/{sign}", spot(house, side, sign*jamb, door_height/2), door_height, yaw, THICK, roll=90.0)
        rows.add(f"{side}/lintel", "door_head", "box", spot(house, side, 0.0, door_height+0.12),
                 (2*jamb, 0.24, THICK), yaw, "plank", hall.DARK_LOG)
    face = spot(house, side, 0.0, 0.0, 0.0)
    return rows.rows, {"way": [face[0], face[2], door_width, door_height] if opening else [], "out": WALL_PROUD}


def roof(house: House) -> list[dict]:
    rows = hall.Rows(f"beorn-{house.name}-roof")
    reach = house.depth / 2 + WALL_PROUD
    extension = ROOF_OVER if house.roof == "home_thatch" else 0.60
    half = house.width / 2 + extension
    eave = house.wall_top - (extension - WALL_PROUD) * hall.TAN
    ridge = house.wall_top + reach * hall.TAN
    over = house.depth / 2 + extension
    thickness = 0.34 if house.roof == "home_thatch" else 0.16
    for end in (-1, 1):
        hall.gable_logs(rows, f"gable/{end}", "z", end * (house.width / 2 + WALL_PROUD), 0.0,
                        reach, house.wall_top, house.wall_top + STEP / 2)
    for sign in (-1, 1):
        base = (sign * over, eave)
        head = (0.0, ridge)
        section = [base, head, (sign * thickness * hall.SIN, ridge + thickness * hall.COS),
                   (base[0] + sign * thickness * hall.SIN, eave + thickness * hall.COS)]
        colour = "b7a16e" if house.roof == "home_thatch" else hall.BOARD
        rows.prism(f"roof/{sign}", "roof_plane", section, "x", -half, half, house.roof, colour)
        if house.roof == "shingle":
            hall.boards(rows, f"roof/{sign}/board", sign, 0.0, sign * over, eave, "x", -half, half)
        else:
            for k in range(round(half*2/1.1)):
                step = half*2 / round(half*2/1.1)
                x = -half + step * (k + 0.5)
                rows.add(f"roof/{sign}/straw/{k}", "thatch_eave", "box", (x, eave + 0.12, sign*(over+0.06)),
                         (step*0.99, 0.28, 0.23), material="home_thatch", colour=rows.rng.choice(("b6a170", "ad9867", "bea776")),
                         layer="roof", role="cutaway", detail=hall.MIDDLE)
    return rows.rows


def painted_side(house: House) -> str:
    layout = json.loads((ROOT / "data/overlays/layout_hand.json").read_text(encoding="utf-8"))
    built = {one.key for one in HOUSES}
    rows = {}
    for key in layout["spaces"]["space:beorns-farmstead"]["rooms"]:
        room = layout["rooms"][key]
        x, y, level = room["local"]["at"]
        wide, deep = room.get("size", {}).get("cells", [1.0, 1.0])
        rows[key] = [x-wide/2, y-deep/2, wide, deep, level, 0, 0, 0, "roofed" if key in built else "open", "INDOORS" if key in built else "FIELD"]
    _key, side = painted_wall(house.key, open_walls(rows, [house.key]))
    return side


def crown(house: House) -> dict:
    ground, sides = [], {}
    for side in SIDES:
        rows, frame = wall(house, side, side == house.door_side and not house.covered)
        frame["rows"] = list(range(len(ground), len(ground)+len(rows)))
        ground.extend(rows)
        sides[side] = frame
    result = {"key": f"beorn-{house.name}", "family": "timber_house", "old": False, "rooms": [house.room],
              "size": [house.width/CELL, house.depth/CELL], "offsets": [[0, 0]], "wall_top": house.wall_top,
              "finish": {"lining": "plank", "material": "plank", "colour": "44372a", "framing": []},
              "placements": roof(house), "miniature_ground": ground, "frames": {house.room: sides}}
    if house.covered:
        rows, frame = wall(house, house.door_side, True)
        frame["rows"] = list(range(len(rows)))
        result["doors"] = [{"side": house.door_side, "ways": [house.room], "ground": rows,
                            "frames": {house.room: {house.door_side: frame}}, "hung": []}]
        painted = NARROW_PAINTED_DOOR
        side = painted_side(house)
        rows, frame = wall(house, side, True, painted.width, painted.height)
        frame["rows"] = list(range(len(rows)))
        frame["way"] = []
        yaw = {"north": 180.0, "south": 0.0, "west": 270.0, "east": 90.0}[side]
        lintel = {"origin": spot(house, side, 0.0, painted.height + 0.12, WALL_PROUD + 0.12),
                  "size": [painted.width, 0.24, THICK], "yaw": yaw}
        hung = shut_door.rows(lintel)
        result["painted"] = {"side": side, "ways": [], "front": house.room, "out": WALL_PROUD,
                             "ground": rows, "frames": {house.room: {side: frame}}, "hung": hung}
    return result


def preview_plan(house: House) -> dict:
    plan = crown(house)
    if house.covered:
        painted = plan["painted"]
        replaced = set(plan["frames"][house.room][painted["side"]]["rows"])
        plan["miniature_ground"] = [row for at, row in enumerate(plan["miniature_ground"]) if at not in replaced] + painted["ground"] + painted["hung"]
    return plan


def table() -> dict:
    return {"schema": "room-crowns-1", "crowns": {house.room: crown(house) for house in HOUSES}}


if __name__ == "__main__":
    PATH.write_text(json.dumps(table(), separators=(",", ":")), encoding="utf-8")
