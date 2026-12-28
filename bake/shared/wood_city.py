"""A city that stands in a wood: its rooms on the ground are lawn, not streets."""
from __future__ import annotations

import re

from bake.shared import code_ran, vocab

GROUND = "FIELD"
CITY, WOOD = "CITY", "FOREST"
CITY_LEAST = 3
BUILT = "place_floor.WOOD_CITY_BUILT"


@code_ran.memo()
def built_name():
    return re.compile(vocab.table("room_words")[BUILT], re.IGNORECASE | re.ASCII)


def stands_in_wood(terrains):
    city = sum(1 for terrain in terrains if terrain == CITY)
    return city >= CITY_LEAST and sum(1 for terrain in terrains if terrain == WOOD) > city


def is_lawn(terrain, name, terrains):
    return terrain == CITY and stands_in_wood(terrains) and built_name().search(name) is None


def laid(rooms, frames):
    """`rooms` {room: its facts} with the ground of every wood city's lawns, for the side stages that read the map's terrain."""
    out = dict(rooms)
    for frame in (frames or {}).values():
        here = {rid: rooms[rid] for rid in frame["rooms"] if rid in rooms}
        terrains = [row.get("terrain") for row in here.values()]
        if not stands_in_wood(terrains):
            continue
        for rid, row in here.items():
            if is_lawn(row.get("terrain"), str(row.get("name") or ""), terrains):
                out[rid] = dict(row, terrain=GROUND)
    return out
