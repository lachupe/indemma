from __future__ import annotations

import argparse
import json
import math
import sys
from dataclasses import replace
from pathlib import Path
from typing import NamedTuple

ROOT = Path(__file__).resolve().parents[2]
if not __package__:
    sys.path.insert(0, str(ROOT))

from bake.edges import plots
from bake.room_rules.side_records import plot_house
from bake.shared import outer_crowns
from bake.ways import way_records
from tools.house_lab import laid_town, plot_houses
from tools.house_lab import parts as P

OUT = ROOT / "data" / "house_kit" / "whole_houses.json"
SCHEMA = "whole-houses-1"
WALLS = {"board": "plank", "lap": "plank", "log": "plank", "stone": "stone", "plaster": "limewash"}
STRAW = "thatch"


class House(NamedTuple):
    room: str
    key: str
    kind: str
    state: str
    words: str


HOUSES = (
    House("113702", "mume:2782772", "farmhouse", "kept", "this small wooden farmhouse consists of but a single room"),
    House("113698", "mume:15571698", "farmhouse", "kept", "this farm house is simple in design, consisting of only one large room"),
    House("649", "mume:2961778", "farmhouse", "kept", "this is a simple farmhouse, not heavy on the decoration"),
    House("650", "mume:1100625", "shed", "kept", "just a simple shed, used for storing farming supplies"),
    House("126", "mume:12852454", "cabin", "kept", "this is a sparse but comfortably built cabin"),
    House("1390", "mm:1390", "barn", "kept", "the wood on the door leading into this stable has been chewed at"),
    House("113072", "mume:14532233", "cabin", "kept", "built from stone, the blocks have been packed tightly with some sort of mortar"),
    House("18769", "mume:9028567", "farmhouse", "kept", "entering this small dwelling"),
    House("10960", "mume:12450983", "cottage", "ramshackle", "the roof is badly damaged"),
    House("5514", "mume:4058990", "hut", "ramshackle", "you have entered a simple building, intended to house the miners"),
    House("16852", "mume:10047903", "barn", "old", "horse stables take up the greater part of this barn"),
    House("11394", "mume:3073758", "farmhouse", "kept", "the floor is made of stout boards"),
)
PEOPLE = "mannish"


class NoHouse(ValueError):
    pass


def hexed(colour: str) -> tuple[int, ...]:
    return tuple(int(colour[at:at + 2], 16) for at in (0, 2, 4))


def nearest(colour: str, options: list[str]) -> int:
    if not colour:
        return 0
    return min(range(len(options)), key=lambda at: (math.dist(hexed(P.PAINTS.get(options[at]) or "808080"), hexed(colour)), at))


def frame_of(frames: dict, room: str) -> str:
    held = [name for name, frame in frames.items() if room in frame["rooms"]]
    if len(held) != 1:
        raise NoHouse(f"{room} stands in no frame of its own: {held}")
    return held[0]


def seen_outside(house: House, frame: str) -> dict:
    home = outer_crowns.kit_plans(str(ROOT)).get(frame) or {}
    if not isinstance(home.get("look"), dict) or not home.get("door_side"):
        raise NoHouse(f"{house.room}: no planned home stands outside at {frame}")
    return {**home["look"], "door_side": home["door_side"]}


def ridge_of(outside: dict) -> int:
    along = "x" if outside["door_side"] in ("north", "south") else "z"
    across = "z" if along == "x" else "x"
    return plots.RIDGES.index(along if outside["front"] == "long" else across)


def looked(plot: plots.Plot, outside: dict) -> plots.Plot:
    table = plot_house.table()
    dress, walls = table["dresses"][plot.people], table["walls"][plot.wall]
    roofs = plots.roofs_of(plot.people, plot.kind)
    roof = next(at for at, row in enumerate(roofs) if row[0] == STRAW and row[2] == "gable")
    look = (roof, nearest(outside["paint"], walls["paints"]), nearest(outside["shutter"], dress["accents"]), plot.look[3], ridge_of(outside))
    return replace(plot, look=look)


def asked(house: House, wall: str) -> dict:
    return {"rooms": [house.room], "over_or_under": [], "kind": house.kind, "wall": wall, "state": house.state, "people": PEOPLE, "storeys": 1,
            "key": house.key, "fronts": [], "windowless": []}


def planned(frames: dict, sides: list[dict], houses: tuple[House, ...] = HOUSES) -> list[dict]:
    looks = {house.room: seen_outside(house, frame_of(frames, house.room)) for house in houses}
    own = {frame: frames[frame] for frame in sorted({frame_of(frames, house.room) for house in houses})}
    made = {row["rooms"][0]: row["design"] for row in plots.table([asked(house, WALLS[looks[house.room]["wall"]]) for house in houses], own, sides)}
    return [{"rooms": [house.room], "key": house.key, "frame": frame_of(frames, house.room), "design": looked(plots.Plot.read(made[house.room]), looks[house.room]).name,
             "words": house.words} for house in houses]


def stored() -> list[dict]:
    return json.loads(OUT.read_text(encoding="utf-8"))["houses"]


def designs() -> set[str]:
    return {row["design"] for row in stored()}


def from_bake() -> list[dict]:
    return planned(laid_town.baked("edges.json.gz")["frames"], list(way_records.read_sides(way_records.path_in(laid_town.WORLD)).values()))


def text_of(rows: list[dict]) -> str:
    return json.dumps({"schema": SCHEMA, "houses": rows}, indent=1, ensure_ascii=False) + "\n"


def main() -> None:
    ask = argparse.ArgumentParser(description="The houses of the land drawn from one plan inside too, by the look of the home that stands outside")
    ask.add_argument("--world", type=Path, default=laid_town.WORLD, help="the baked world whose rooms and doorways they are planned on")
    ask.add_argument("--check", action="store_true", help="exit 1 where the stored houses are not what this world asks for")
    given = ask.parse_args()
    laid_town.WORLD = given.world
    rows = from_bake()
    if given.check:
        if OUT.read_text(encoding="utf-8") != text_of(rows):
            sys.exit("data/house_kit/whole_houses.json is not what this world asks for: python3 -m tools.house_lab.whole_houses")
        return
    before = designs() if OUT.exists() else set()
    for row in rows:
        path = plot_houses.OUT / f"{row['design']}.json"
        if not path.exists():
            path.write_text(plot_houses.text_of(row["design"]), encoding="utf-8")
        print(row["rooms"][0], row["design"])
    OUT.write_text(text_of(rows), encoding="utf-8")
    for name in sorted(before - designs()):
        print("no longer used here:", name)


if __name__ == "__main__":
    main()
