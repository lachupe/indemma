from __future__ import annotations

import argparse
import json
import math
import re
from pathlib import Path

from tools.house_lab import block_roof

ROOT = Path(__file__).resolve().parents[2]
KIT = "house_parts/rivendell/"
GREEN = "house_parts/rivendell_green/"
ORGANIC = "house_parts/rivendell_organic/"
ROOFS = Path(__file__).with_name("rivendell_palette_roofs.json")
LOOKS = {"A": "white_tile", "B": "weathered_shingle"}
GREAT_AT = (0.0, 0.0)
HOME_AT = (-27.0, 16.0)
EDGE, BAY, THICK = 8.0, 4.0, 0.6
FACING = {"north": (0.0, -1.0, 0.0), "south": (0.0, 1.0, math.pi), "west": (-1.0, 0.0, math.pi / 2), "east": (1.0, 0.0, -math.pi / 2)}
PIER_X, BACK_FACE, COLUMN_X = 7.75, 5.6, 7.95
GABLE_FOOT = 8.9
WOOD_TONE = [0.85, 0.7, 0.5]
EXTENT, SPACING = 160.0, 2.0
VIEWS = (
    "day-high:30,26,0,2,6,50,22,0",
    "day-eye:31,3,6,4.5,0,50,0,0",
    "day-close:19,6,8,5.5,0,50,0,0",
    "night-eye:30,10,6,4,0,50,2,0,night",
)
TREES = (
    ("trees_1119_birch", 16.0, -9.0, 11.0, 0.4, None), ("trees_1119_birch", 17.0, 10.0, 10.0, 2.1, "gold"),
    ("trees_1119_birch", 22.0, 14.0, 9.0, 4.0, None), ("trees_1119_birch", 6.0, -17.0, 11.0, 1.2, None),
    ("trees_1119_beech", -14.0, -15.0, 13.0, 3.0, None), ("trees_1119_birch", -15.0, 12.0, 10.0, 5.1, None),
    ("trees_1119_birch", -40.0, 24.0, 10.0, 0.8, "gold"), ("trees_1119_beech", -38.0, 6.0, 12.0, 2.5, None),
    ("trees_1119_birch", -20.0, 30.0, 9.0, 4.4, None), ("trees_1119_birch", 12.0, 28.0, 10.0, 1.7, None),
)
GREEN_TINT, GOLD_TINT = [0.95, 1.1, 0.8], [1.9, 1.1, 0.4]


class Scene:
    def __init__(self, look):
        self.look = look
        self.organic = look.get("form") == "organic"
        self.wall = look.get("wall", {}).get("tone")
        self.rail_tone = look.get("rail", {}).get("tone")
        self.pieces, self.trees, self.lights, self.props = [], [], [], []

    def put(self, name, x, z, turn=0.0, y=0.0, tone=None, folder=KIT):
        row = {"file": folder + name, "at": [round(x, 3), round(y, 3), round(z, 3)], "turn": round(turn, 4), "mid": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}
        if tone:
            row["tone"] = tone
        self.pieces.append(row)

    def stone(self, name, x, z, turn=0.0, y=0.0, folder=KIT):
        self.put(name, x, z, turn, y, self.wall, folder)

    def rail(self, name, x, z, turn, y=0.0):
        self.put(name, x, z, turn, y, self.rail_tone)

    def green(self, name, x, z, turn, y=0.0):
        self.put(name, x, z, turn, y, folder=GREEN)

    def lamp(self, x, y, z):
        self.lights.append([x, y, z])

    def post(self, x, z):
        self.props.append({"piece": "rustic_lamp_post", "at": [x, 0.0, z], "height": 2.8, "turn": 0.0})
        self.lights.append([x, 2.3, z])

    def wall_run(self, centre, side, kinds, skip=()):
        nx, nz, turn = FACING[side]
        for kind, along in zip(kinds, (-6.0, -2.0, 2.0, 6.0), strict=True):
            if along in skip:
                continue
            x = centre[0] + (EDGE - THICK) * nx + abs(nz) * along
            z = centre[1] + (EDGE - THICK) * nz + abs(nx) * along
            self.stone("bay-window" if kind == "w" else "bay-plain", x, z, turn)

    def corner(self, centre, signs):
        for sx, sz in signs:
            self.stone("corner", centre[0] + sx * 7.39 + 0.5, centre[1] + sz * 7.39 + 0.5)

    def great_house(self):
        for side in ("north", "south", "west"):
            self.wall_run(GREAT_AT, side, "wpwp")
        self.corner(GREAT_AT, ((-1, -1), (-1, 1)))
        east = -math.pi / 2
        if self.organic:
            for z in (-8.0, -4.0, 0.0, 4.0, 8.0):
                self.stone("column", COLUMN_X, z, folder=ORGANIC)
            for z in (-6.0, -2.0, 2.0, 6.0):
                self.stone("arch-slim", COLUMN_X, z, east, folder=ORGANIC)
            rail_x = COLUMN_X
        else:
            for z in (-8.0, -4.0, 0.0, 4.0, 8.0):
                self.put("pier", PIER_X, z)
            for z in (-6.0, -2.0, 2.0, 6.0):
                self.put("arch", PIER_X, z, east)
                self.put("band", PIER_X + 0.3, z, east, y=3.85)
            rail_x = PIER_X
        for z in (-7.0, -5.0, 5.0, 7.0):
            self.rail("balustrade-run", rail_x, z, east)
        for z, kind in ((-6.0, "bay-window"), (2.0, "bay-window"), (6.0, "bay-plain")):
            self.stone(kind, BACK_FACE - THICK, z, east)
        self.stone("gate", BACK_FACE - THICK + 0.3, -2.0, east)
        self.green("green-hang-rail", rail_x, -7.0, east)
        self.green("green-hang-rail", rail_x, 5.0, east)
        self.green("green-pier-ivy", rail_x, -4.0, east)
        self.green("green-pier-rose", rail_x, 0.0, east)
        self.green("green-pier-ivy", rail_x, 4.0, east)
        for z in (-4.0, 0.0, 4.0, 8.0):
            self.green("green-bed", rail_x, z, east)
        self.green("green-through-ivy", -2.0, EDGE, math.pi)
        self.green("green-wall-rose", 6.0, EDGE, math.pi)
        self.green("green-wall-ivy", -2.0, -EDGE, 0.0)
        self.green("green-through-rose", -EDGE, -2.0, math.pi / 2)
        self.green("green-box", 2.0, EDGE, math.pi)
        self.green("green-box", -6.0, EDGE, math.pi)
        if self.organic:
            self.organic_roof_parts()
        for x, z in ((-6.0, 5.5), (2.0, 5.5), (-6.0, -5.5), (2.0, -5.5), (-5.5, -6.0), (-5.5, 2.0), (6.6, -6.0), (6.6, 2.0), (6.4, 6.0)):
            self.lamp(x, 2.1, z)
        for z in (-2.0, 2.0):
            self.lamp(7.0, 2.6, z)
        if self.organic:
            self.lamp(6.4, 6.4, 0.0)
            self.lamp(5.4, 6.8, 0.0)

    def organic_roof_parts(self):
        east, west = -math.pi / 2, math.pi / 2
        for x, turn in ((8.0, east), (-8.0, west)):
            self.stone("gable-plate", x, 0.0, turn, folder=ORGANIC)
            self.put("gable-tracery", x, 0.0, turn, tone=WOOD_TONE, folder=ORGANIC)
        for z in (-0.9, 0.9):
            self.rail("balustrade-run", 6.3, z, east, y=5.2)
        for x in (-6.0, -2.0, 2.0, 6.0):
            self.put("strut", x, -EDGE, 0.0, y=4.15, folder=ORGANIC)
            self.put("strut", x, EDGE, math.pi, y=4.15, folder=ORGANIC)
        for k in range(5):
            for sign in (-1, 1):
                self.put("crest", sign * (0.95 + 1.9 * k), 0.0, 0.0, y=12.33, folder=ORGANIC)
        for sign in (-1, 1):
            self.put("finial", sign * 9.3, 0.0, 0.0, y=12.2, folder=ORGANIC)

    def home(self):
        c = HOME_AT
        for side in ("north", "south", "west"):
            self.wall_run(c, side, "pwpw")
        self.wall_run(c, "east", "pwpw", skip=(2.0,))
        self.stone("gate", c[0] + (EDGE - THICK) + 0.3, c[1] + 2.0, FACING["east"][2])
        self.corner(c, ((-1, -1), (-1, 1), (1, -1), (1, 1)))
        self.green("green-through-ivy", c[0] - 2.0, c[1] + EDGE, math.pi)
        self.green("green-wall-rose", c[0] - 2.0, c[1] - EDGE, 0.0)
        self.green("green-wall-ivy", c[0] - EDGE, c[1] + 2.0, math.pi / 2)
        self.green("green-box", c[0] + 6.0, c[1] + EDGE, math.pi)
        self.green("green-bed", c[0] + EDGE + 0.4, c[1] - 2.0, -math.pi / 2)
        for dx, dz in ((-6.0, 5.5), (2.0, 5.5), (-6.0, -5.5), (6.4, 2.0), (-5.5, 2.0)):
            self.lamp(c[0] + dx, 2.1, c[1] + dz)

    def garden(self):
        z = 20.0
        for x in range(-13, 14, 2):
            if 1 <= x <= 3:
                continue
            self.rail("balustrade-run", float(x), z, 0.0)
        for x in range(-12, 13, 4):
            self.rail("balustrade-post", float(x), z, 0.0)
        for x in (-9.0, -5.0, 7.0, 11.0):
            self.green("green-hang-rail", x, z, 0.0)
        self.green("green-post-a", -4.0, z, 0.0)
        self.green("green-post-b", 4.0, z, 0.0)
        self.green("green-post-a", 12.0, z, 0.0)
        for x in (-11.0, -3.0, 9.0):
            self.green("green-box", x, z - 0.15, 0.0)
        for x, pz in ((0.2, z - 0.8), (3.8, z - 0.8), (12.0, 3.4), (12.0, -3.4), (21.0, 3.4), (21.0, -3.4)):
            self.post(x, pz)

    def planting(self):
        for piece, x, z, high, turn, accent in TREES:
            self.trees.append({"piece": piece, "at": [x, -0.1, z], "turn": turn, "height": high, "saturation": 1.0, "tint": GOLD_TINT if accent else GREEN_TINT})


def open_gable(plan):
    for row in plan["placements"]:
        if row["part"] == "gable" and re.fullmatch(r"gable/(east|west)-(north|south)-[01]", row["key"]):
            base = row["origin"][1]
            top = min(point[1] for point in row["points"] if point[1] > 0) + base
            if top < GABLE_FOOT + 0.2:
                raise ValueError("%s is too low for the open gable" % row["key"])
            for point in row["points"]:
                if point[1] < 0:
                    point[1] = round(GABLE_FOOT - base, 4)


def roof_plan(row, look):
    plan = json.loads(json.dumps(row))
    organic = look.get("form") == "organic"
    keep = []
    for part in plan["placements"]:
        if organic and (part["part"] in ("gable_light", "spire") or (part["part"] == "hip_run" and part["key"].startswith("ridge/") and plan["block"] == "103727")):
            continue
        finish = block_roof.finish_of_part(look, part["part"])
        part["material"] = finish["material"]
        if finish.get("colour"):
            part["colour"] = block_roof.colour_of(finish, part["key"], part["part"])
        keep.append(part)
    plan["placements"] = keep
    if organic and plan["block"] == "103727":
        open_gable(plan)
    plan["old"] = organic
    return plan


def soil_at(x, z):
    along = max(0.0, abs(z) - 2.5)
    path = 1.0 - max(0.0, math.hypot(max(0.0, 8.0 - x), along) - 0.5) / 1.5 if x > 8.0 else 0.0
    return round(9 * min(1.0, max(0.0, path)))


def scene(name):
    looks = json.loads((ROOT / "data/house_kit/elven_looks.json").read_text(encoding="utf-8"))["looks"]
    look = looks[LOOKS[name]]
    if look.get("form") == "organic":
        roofs = json.loads(ROOFS.read_text(encoding="utf-8"))
        great, home = roofs["great"], roofs["home"]
    else:
        shipped = json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text(encoding="utf-8"))
        great, home = shipped["roofs"]["103727"], shipped["homes"]["97483"]
    built = Scene(look)
    built.great_house()
    built.home()
    built.garden()
    built.planting()
    wide = 2 * int(EXTENT / SPACING) + 1
    axis = [-EXTENT, SPACING, wide]
    soil = [soil_at(-EXTENT + i * SPACING, -EXTENT + j * SPACING) for j in range(wide) for i in range(wide)]
    houses = [{"name": "great" + name, "inline": roof_plan(great, look), "at": [GREAT_AT[0], 0.0, GREAT_AT[1]]},
              {"name": "home" + name, "inline": roof_plan(home, look), "at": [HOME_AT[0], 0.0, HOME_AT[1]]}]
    return {"origin": [0.0, 0.0], "pieces": built.pieces, "trees": built.trees, "props": built.props, "leaves": [], "houses": houses, "lights": built.lights,
            "land": {"x": axis, "z": axis, "height": [0] * wide ** 2, "soil": soil}}


def main() -> None:
    parser = argparse.ArgumentParser(description="Writes the scenes of Rivendell's colour sample for tools/house_lab/ring_view.gd")
    parser.add_argument("--out", required=True)
    parser.add_argument("--look", action="append", default=[])
    args = parser.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    for name in args.look or LOOKS:
        (out / f"scene-{name}.json").write_text(json.dumps(scene(name), separators=(",", ":")), encoding="utf-8")
    print(" ".join("--view=" + view for view in VIEWS))


if __name__ == "__main__":
    main()
