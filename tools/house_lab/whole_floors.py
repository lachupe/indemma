from __future__ import annotations

import json
import os
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))

from bake.rooms import room_floors  # noqa: E402
from bake.shared import paths as store_paths  # noqa: E402
from bake.shared.mapxml import read_map  # noqa: E402
from bake.shared.paths import map_path as default_map_path  # noqa: E402

ROOT = store_paths.ROOT
WHOLE_HOUSES = os.path.join(ROOT, "data", "house_kit", "whole_houses.json")
WHOLE_DIR = os.path.join(ROOT, "data", "house_kit", "whole")
OUT = os.path.join(ROOT, "data", "house_kit", "whole_floors.json")
WHOLE_LISTS = ("houses", "under")
EARTH_NAME = re.compile(r"\b(?:huts?|barns?|sheds?)\b", re.IGNORECASE)
STONE_WALLS = ("stone", "rubble")
TIMBER_WALLS = ("plank", "plaster", "white_plaster", "carved_wood")


def whole_house_finishes(path: str = WHOLE_HOUSES, designs_dir: str = WHOLE_DIR) -> dict:
    with open(path, encoding="utf-8") as handle:
        doc = json.load(handle)
    out = {}
    for group in WHOLE_LISTS:
        for row in doc.get(group, ()) or ():
            design_path = os.path.join(designs_dir, "%s.json" % row["design"])
            with open(design_path, encoding="utf-8") as dhandle:
                finish = json.load(dhandle).get("finish") or {}
            for rid in row.get("rooms", ()) or ():
                out[str(rid)] = finish
    return out


def whole_house_floor(finish: dict | None, name: str, terrain: str) -> str:
    if not finish or terrain == "CITY":
        return ""
    material = str(finish.get("material") or "")
    lining = str(finish.get("lining") or "")
    if material in STONE_WALLS or lining in STONE_WALLS:
        return room_floors.PAVING
    if EARTH_NAME.search(name or ""):
        return "earth"
    if material in TIMBER_WALLS or lining in TIMBER_WALLS:
        return "planks"
    return ""


def compute(map_path: str | None = None, houses_path: str = WHOLE_HOUSES, designs_dir: str = WHOLE_DIR) -> dict:
    mp = map_path or default_map_path()
    names = read_map(mp)
    said, _key_of = room_floors.readings_materials(mp)
    finishes = whole_house_finishes(houses_path, designs_dir)
    decided = {}
    for rid, finish in finishes.items():
        room = names.get(rid)
        if not room:
            continue
        terrain = room.get("terrain", "")
        if room_floors.stated_floor(said.get(rid), terrain, True):
            continue
        floor = whole_house_floor(finish, room.get("name", ""), terrain)
        if floor:
            decided[rid] = floor
    return dict(sorted(decided.items(), key=lambda kv: int(kv[0]) if kv[0].isdigit() else 0))


def write(out_path: str = OUT, map_path: str | None = None) -> dict:
    decided = compute(map_path)
    with open(out_path, "w", encoding="utf-8") as handle:
        json.dump(decided, handle, indent=2)
        handle.write("\n")
    return decided


if __name__ == "__main__":
    written = write()
    print("%d whole-house floors written to %s" % (len(written), os.path.relpath(OUT, ROOT)))
