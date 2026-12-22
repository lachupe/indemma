"""A town's rooms and ways as the next bake lays them. The rooms' rectangles come from the layout solved now over the hand's rows
(data/overlays/layout_hand.json), and every way stands on the stretch its two rooms share by the edge step's own rule
(bake/edges/way_sides.py centre_windows()). What the layout does not move is read from the last bake: a room's sky, floor and terrain, a
way's door. So the houses are planned, audited and tested before the bake that draws them."""
from __future__ import annotations

import copy
import functools
import gzip
import json
from pathlib import Path
from types import SimpleNamespace

from bake.edges import way_sides
from bake.layout_py import map_layout
from bake.room_rules.room_facts.layout import Layout
from bake.ways import way_records

from tools import street_fronts

WORLD = Path(__file__).resolve().parents[2] / "data" / "world"


def baked(name: str) -> dict:
    with gzip.open(WORLD / name, "rt", encoding="utf-8") as handle:
        return json.load(handle)


def view_of(layout, room: str) -> dict:
    return {"frame": map_layout.frame_of(layout, room), "cell": map_layout.cell_of(layout, room), "centre": map_layout.centre_of(layout, room),
            "size": map_layout.dims_of(layout, room), "scale": map_layout.scale_of(layout, room)}


@functools.lru_cache(maxsize=1)
def laid_out(frames: tuple[str, ...]) -> tuple[dict, dict]:
    """({frame: {"rooms": {room: edge table row}}}, {way: side row}) of `frames`."""
    layout = street_fronts.dry_layout().layout
    table = baked("edges.json.gz")
    towns = {frame: {"rooms": {room: [*map(float, map_layout.rect_of(layout, room)), *row[4:]]
                               for room, row in table["frames"][frame]["rooms"].items()}} for frame in frames}
    rooms = {room for town in towns.values() for room in town["rooms"]}
    edges = {edge["key"]: edge for edge in table["edges"]}
    sides = {key: copy.deepcopy(row) for key, row in way_records.read_sides(way_records.path_in(WORLD)).items()
             if rooms & {face["room"] for face in row["faces"].values()}}
    ends = {face["room"] for row in sides.values() for face in row["faces"].values()}
    step = SimpleNamespace(layout=Layout({room: view_of(layout, room) for room in sorted(ends)}))
    for key, row in sides.items():
        placed = way_sides.hand_placed(edges[key], row["faces"], "closed" in row["states"])
        way_sides.centre_windows(step, edges[key], row["faces"], placed)
    return towns, sides
