from __future__ import annotations

from bake.inputs import hand_layers
from bake.room_rules.room_facts import reads

SHORT_SIDES = {"north": "n", "east": "e", "south": "s", "west": "w", "up": "u", "down": "d"}
OPEN = "none"


def spaces():
    return hand_layers.read("instances").get("spaces") or {}


def of(space, rid, direction):
    reads.touch(reads.room_token("space", space))
    row = spaces().get(space, {})
    if not isinstance(row, dict):
        return {}
    side = SHORT_SIDES.get(direction, direction)
    for site in row.get("sites", [row]):
        for entrance in site.get("entrances", ()) if isinstance(site, dict) else ():
            if isinstance(entrance, dict) and str(int(entrance.get("room", -1))) == rid and str(entrance.get("side", "")) == side:
                return entrance
    return {}


def stated_open(space, rid, direction):
    return of(space, rid, direction).get("door") == OPEN
