"""The layout step's piece kinds (bake/layout_rooms/transform_layout_rooms.py): the kinds it writes, the `meta` key of its `layout_room`
piece for the whole map and the producer schema a reader refuses an older one by."""
from __future__ import annotations

NAME = "layout_rooms"
OUTPUT = "layout_room"
SPACE = "layout_space"
STAIR = "layout_stair"
STOREY = "layout_storey"
LAND = "layout_land"
ELEVATION = "layout_elevation"
SCHEMA = 14
STAIRS_SCHEMA = 1
META = "meta"
