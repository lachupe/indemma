from __future__ import annotations

import argparse
import json
import math
import random
from pathlib import Path

from tools.house_lab import block_roof

ROOT = Path(__file__).resolve().parents[2]
KIT = "house_parts/rivendell/"
GREEN = "house_parts/rivendell_green/"
LOOKS = {"A": "white_tile", "B": "weathered_shingle"}
GREAT = ("roofs", "103727")
HOME = ("homes", "97483")
GREAT_AT = (0.0, 0.0)
HOME_AT = (-27.0, 16.0)
EDGE, BAY, THICK = 8.0, 4.0, 0.6
FACING = {"north": (0.0, -1.0, 0.0), "south": (0.0, 1.0, math.pi), "west": (-1.0, 0.0, math.pi / 2), "east": (1.0, 0.0, -math.pi / 2)}
PIER_X, BACK_FACE = 7.75, 5.6
EXTENT = 80.0
VIEWS = (
    "day-high:30,26,-4,3,4,50,22,0",
    "day-eye:31,3,6,4.5,0,50,0,0",
    "night-eye:30,10,6,4,0,50,2,0,night",
)


class Scene:
    def __init__(self, rail_tone):
        self.pieces, self.trees, self.lamps = [], [], []
        self.rail_tone = rail_tone

    def put(self, name, x, z, turn=0.0, y=0.0, tone=None, folder=KIT):
        row = {"file": folder + name, "at": [round(x, 3), round(y, 3), round(z, 3)], "turn": round(turn, 4), "mid": [0.0, 0.0, 0.0], "scale": [1.0, 1.0, 1.0]}
        if tone:
            row["tone"] = tone
        self.pieces.append(row)

    def rail(self, name, x, z, turn):
        self.put(name, x, z, turn, tone=self.rail_tone)

    def green(self, name, x, z, turn, y=0.0):
        self.put(name, x, z, turn, y=y, folder=GREEN)

    def wall(self, centre, side, kinds, window="bay-window", plain="bay-plain", skip=()):
        nx, nz, turn = FACING[side]
        across = (abs(nz), abs(nx))
        for kind, along in zip(kinds, (-6.0, -2.0, 2.0, 6.0), strict=True):
            if along in skip:
                continue
            x = centre[0] + (EDGE - THICK) * nx + across[0] * along
            z = centre[1] + (EDGE - THICK) * nz + across[1] * along
            self.put(window if kind == "w" else plain, x, z, turn)

    def corner(self, centre, signs):
        for sx, sz in signs:
            self.put("corner", centre[0] + sx * 7.39 + 0.5, centre[1] + sz * 7.39 + 0.5)

    def great_house(self):
        self.wall(GREAT_AT, "north", "wpwp")
        self.wall(GREAT_AT, "south", "wpwp")
        self.wall(GREAT_AT, "west", "wpwp")
        self.corner(GREAT_AT, ((-1, -1), (-1, 1)))
        east = -math.pi / 2
        for z in (-8.0, -4.0, 0.0, 4.0, 8.0):
            self.put("pier", PIER_X, z)
        for z in (-6.0, -2.0, 2.0, 6.0):
            self.put("arch", PIER_X, z, east)
            self.put("band", PIER_X + 0.3, z, east, y=3.85)
        for z in (-7.0, -5.0, 5.0, 7.0):
            self.rail("balustrade-run", PIER_X, z, east)
        for z, kind in ((-6.0, "bay-window"), (2.0, "bay-window"), (6.0, "bay-plain")):
            self.put(kind, BACK_FACE - THICK, z, east)
        self.put("gate", BACK_FACE - THICK + 0.3, -2.0, east)
        self.green("green-hang-rail", PIER_X, -7.0, east)
        self.green("green-hang-rail", PIER_X, 5.0, east)
        self.green("green-pier-ivy", PIER_X, -4.0, east)
        self.green("green-pier-rose", PIER_X, 0.0, east)
        self.green("green-pier-ivy", PIER_X, 4.0, east)
        for z in (-4.0, 0.0, 4.0):
            self.green("green-bed", PIER_X, z, east)
        self.green("green-bed", PIER_X, 8.0, east)
        self.green("green-through-ivy", -2.0, EDGE, math.pi)
        self.green("green-wall-rose", 6.0, EDGE, math.pi)
        self.green("green-wall-ivy", -2.0, -EDGE, 0.0)
        self.green("green-through-rose", -EDGE, -2.0, math.pi / 2)
        self.green("green-box", 2.0, EDGE, math.pi)
        self.green("green-box", -6.0, EDGE, math.pi)
        for x, z in ((-6.0, 5.5), (2.0, 5.5), (-6.0, -5.5), (2.0, -5.5), (-5.5, -6.0), (-5.5, 2.0), (6.6, -6.0), (6.6, 2.0), (6.4, 6.0)):
            self.lamps.append([x, 2.1, z])
        for z in (-2.0, 2.0):
            self.lamps.append([7.0, 2.6, z])

    def home(self):
        c = HOME_AT
        for side in ("north", "south", "west"):
            self.wall(c, side, "pwpw")
        self.wall(c, "east", "pwpw", skip=(2.0,))
        nx, nz, turn = FACING["east"]
        self.put("gate", c[0] + (EDGE - THICK) + 0.3, c[1] + 2.0, turn)
        self.corner(c, ((-1, -1), (-1, 1), (1, -1), (1, 1)))
        self.green("green-through-ivy", c[0] - 2.0, c[1] + EDGE, math.pi)
        self.green("green-wall-rose", c[0] + 2.0 - 4.0, c[1] - EDGE, 0.0)
        self.green("green-wall-ivy", c[0] - EDGE, c[1] + 2.0, math.pi / 2)
        self.green("green-box", c[0] + 6.0, c[1] + EDGE, math.pi)
        self.green("green-bed", c[0] + EDGE + 0.4, c[1] - 2.0, -math.pi / 2)
        for dx, dz in ((-6.0, 5.5), (2.0, 5.5), (-6.0, -5.5), (6.4, 2.0), (-5.5, 2.0)):
            self.lamps.append([c[0] + dx, 2.1, c[1] + dz])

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
        for x in (-4.0, 4.0):
            self.lamps.append([x, 1.7, z - 0.4])

    def planting(self):
        for piece, x, z, high, turn in (
            ("trees_1119_birch", 16.0, -9.0, 11.0, 0.4), ("trees_1119_birch", 17.0, 10.0, 10.0, 2.1),
            ("trees_1119_birch", 22.0, 14.0, 9.0, 4.0), ("trees_1119_birch", 6.0, -17.0, 11.0, 1.2),
            ("trees_1119_beech", -14.0, -15.0, 13.0, 3.0), ("trees_1119_birch", -15.0, 12.0, 10.0, 5.1),
            ("trees_1119_birch", -40.0, 24.0, 10.0, 0.8), ("trees_1119_beech", -38.0, 6.0, 12.0, 2.5),
            ("trees_1119_birch", -20.0, 30.0, 9.0, 4.4), ("trees_1119_birch", 12.0, 28.0, 10.0, 1.7),
        ):
            self.trees.append({"piece": piece, "at": [x, -0.1, z], "turn": turn, "height": high})


def roof_plan(rows, section, key, look):
    plan = json.loads(json.dumps(rows[section][key]))
    for row in plan["placements"]:
        finish = block_roof.finish_of_part(look, row["part"])
        row["material"] = finish["material"]
        if finish.get("colour"):
            row["colour"] = block_roof.colour_of(finish, row["key"], row["part"])
    plan["old"] = "crest" in look
    return plan


def soil_at(x, z):
    along = max(0.0, abs(z) - 2.5)
    path = 1.0 - max(0.0, math.hypot(max(0.0, 8.0 - x), along) - 0.5) / 1.5 if x > 8.0 else 0.0
    return round(9 * min(1.0, max(0.0, path)))


def scene(name):
    looks = json.loads((ROOT / "data/house_kit/elven_looks.json").read_text(encoding="utf-8"))["looks"]
    rows = json.loads((ROOT / "data/house_kit/elven_roofs.json").read_text(encoding="utf-8"))
    look = looks[LOOKS[name]]
    built = Scene(look.get("rail", {}).get("tone"))
    built.great_house()
    built.home()
    built.garden()
    built.planting()
    wide = 2 * int(EXTENT) + 1
    axis = [-EXTENT, 1.0, wide]
    soil = [soil_at(-EXTENT + i, -EXTENT + j) for j in range(wide) for i in range(wide)]
    houses = [{"name": "great" + name, "inline": roof_plan(rows, *GREAT, look), "at": [GREAT_AT[0], 0.0, GREAT_AT[1]]},
              {"name": "home" + name, "inline": roof_plan(rows, *HOME, look), "at": [HOME_AT[0], 0.0, HOME_AT[1]]}]
    return {"origin": [0.0, 0.0], "pieces": built.pieces, "trees": built.trees, "leaves": [], "houses": houses, "lamps": built.lamps,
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
