"""The room graph the height solve hands to the surface areas' solves (BAKE.11): a value object built once by room_heights() from what
the first solve knows of the rooms, in place of the 19-key dict it passed before. The facts are read-only for an area's solve; `height`,
`edges`, `taken` and `owner` are the ones it writes (the heights in place, the exits it consumed, the rooms and the area that owns them)."""
from __future__ import annotations

from dataclasses import dataclass, field


@dataclass
class RoomGraph:
    rooms: dict                  # room id -> the bake's room
    settings: dict               # bake.json heights
    ids: list                    # the rooms the solve stood on the land, in solve order
    members: set
    prior: dict                  # room id -> the heightmap's height under the room, with the lift of its terrain
    edges: dict                  # (a, b) with a < b -> {"word", "climb", "fall", "flow", "vertical", "compass", "pair", ...}
    named: dict                  # room id -> the lift its name gives
    height: dict                 # room id -> where the first solve left it; the areas' solves write here
    solved: dict                 # room id -> the soft solve's level, before the lifts and the water
    at_cell: dict                # (x, y) -> the rooms standing there
    anywhere: set                # every cell a room stands on
    prior_of: object             # (x, y) -> the heightmap's height
    key_of: dict                 # room id -> its name in the map's own keys
    flows: list                  # (upstream, downstream) pairs of the channel
    channel: set                 # the rooms the river runs through
    spread: dict                 # water room -> the land's rise beside its river
    silent: object = field(default_factory=dict)   # heights.silent: rooms no room hears (placed last)
    first: object = None         # room id -> the first solve's height, kept to measure what an area moved
    taken: set = field(default_factory=set)        # the rooms an earlier area stood
    owner: dict = field(default_factory=dict)      # room id -> the name of the area that stood it
