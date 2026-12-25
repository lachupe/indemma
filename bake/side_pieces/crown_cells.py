"""The cells an outer crown fills (data/house_kit/outer_crowns.json, tools/house_lab/outer_crowns.py): the crown walls its cell in itself, so the closed
borders of the rooms round it, which face that cell, are never laid (side_pieces.run(): held CROWN). Derived from the table and the way-in edges whose
portal enters a crowned space; no room is listed."""
from __future__ import annotations

from bake.shared.outer_crowns import crowned

HELD = "crown"
TOUCH = 1e-6
FACING = {"west": (-1, 0), "east": (1, 0), "south": (0, -1), "north": (0, 1)}


def lattice_bounds(room):
    if not room:
        return None
    if room.get("rect"):
        return tuple(float(v) for v in room["rect"])
    if "x" not in room or "y" not in room:
        return None
    return (float(room["x"]), float(room["y"]), float(room["x"]) + 1.0, float(room["y"]) + 1.0)


def cells(world, edges):
    """[(west, south, east, north)]: the cell beyond the side of the outside room each way-in edge of a crowned space stands on."""
    rows, table, out = world.get("rooms") or {}, crowned(), []
    for e in edges:
        portal = e.get("portal") or {}
        if str(portal.get("space", "")) not in table:
            continue
        face = str(portal.get("face", "a"))
        outside, side = (e.get("a"), e.get("dir_a")) if face == "a" else (e.get("b"), e.get("dir_b"))
        rect = lattice_bounds(rows.get(outside))
        if rect is None or side not in FACING:
            continue
        dx, dy = FACING[side]
        mx, my = (rect[0] + rect[2]) / 2.0, (rect[1] + rect[3]) / 2.0
        cx = mx + dx * ((rect[2] - rect[0]) / 2.0 + 0.5)
        cy = my + dy * ((rect[3] - rect[1]) / 2.0 + 0.5)
        out.append((cx - 0.5, cy - 0.5, cx + 0.5, cy + 0.5))
    return out


def faces(rect, side, cell):
    """Whether the side `side` of rect `rect` lies along cell `cell` (shares an edge with it, more than a point long)."""
    dx, dy = FACING[side]
    if dx:
        line = rect[2] if dx > 0 else rect[0]
        meet = cell[0] if dx > 0 else cell[2]
        span = min(rect[3], cell[3]) - max(rect[1], cell[1])
    else:
        line = rect[3] if dy > 0 else rect[1]
        meet = cell[1] if dy > 0 else cell[3]
        span = min(rect[2], cell[2]) - max(rect[0], cell[0])
    return abs(line - meet) < TOUCH and span > TOUCH


def faced(world, edges):
    """The keys of the closed borders that face a crown's cell: an edge with one room only, whose side lies along the cell."""
    filled = cells(world, edges)
    if not filled:
        return set()
    rows = world.get("rooms") or {}
    out = set()
    for e in edges:
        if e.get("kind") not in ("closed", "void") or e.get("b"):
            continue
        rect = lattice_bounds(rows.get(e.get("a")))
        if rect is not None and e.get("dir_a") in FACING and any(faces(rect, e["dir_a"], cell) for cell in filled):
            out.add(e["key"])
    return out
