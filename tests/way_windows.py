"""Test fixtures' windows (FIX.793 S3): a side plan opens a way at its window, the edge step's side row (WaySides; bake/side_pieces/side_compose.py
window_for(), NoWindow where none). The hand-built edge tables of the side tests have no side rows; they state a window here, as their
`stone()` faces state a dungeon (FIX.793 T2). Only where the world holds no rows at all: a table with rows goes through the real reader,
so the stop still guards a real bake. The sizes are the fixtures' (a door 1.2 x 2.2, a man's least door), not the game's table.
"""
from bake.side_pieces import side_compose as sc

WIDTHS = {"door": 1.2, "hidden": 1.2, "gate": 3.0, "gateway": 2.8, "arch": 2.8, "portal": 2.4, "cleft": 2.2, "ford": 3.0, "stile": 1.0}

_real = sc.window_for


def stated(world, e, rid):
    if (world or {}).get("way_sides"):
        return _real(world, e, rid)
    size = float((e.get("door") or {}).get("size", 1.0) or 1.0)
    return {"at": [0.0, 0.0], "width": round(WIDTHS.get(e.get("way_kind") or "", 2.6) * size, 2), "height": 2.2, "depth": 0.6}


sc.window_for = stated
