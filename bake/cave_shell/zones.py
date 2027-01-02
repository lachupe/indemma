"""Where people stand in a shell room (FEAT.212 into FEAT.268's record): the hollow's own floor, not the room's square.

The cave step hands bake/play_zones.py one entry a room (OUT/play_zones_cave.json, play_zones.cave_row()): a floor mask in the room's
own frame (x east, z south of its middle, a unit a cell, row 0 the northmost), "1" where the hollow is open at least CLEAR units from its
rock and from the rim of a pit, a chasm (pits.py) or an open shaft (shaft_edge.py), and the stand point on the deepest of that floor. Scale 1: the user, 2026-11-24,
would rather grow rooms than draw people small, so the cave keeps its people at their size and only says where its floor is. A room of water, or one whose floor is too small to hold
a figure, gets no entry and keeps today's area."""
from __future__ import annotations

import json
import os

import numpy as np

from bake import play_zones
from bake.cave_shell import carved_volume, pits

CLEAR = 0.6         # units a standing cell keeps from the rock and from a drop: a figure's half width and a little
LEAST = 6           # standing cells a zone needs, else the room keeps today's area


def floor_mask(f, r):
    """(rows, stand) of room `r`'s standing floor within its own rectangle, or None where it has too little."""
    (cx, cy), (hx, hy) = r.centre, r.half
    ax = np.arange(-hx + 0.5, hx, 1.0)
    az = np.arange(-hy + 0.5, hy, 1.0)
    LX, LZ = np.meshgrid(ax, az)
    plain, rock = -f(cx + LX, cy - LZ), carved_volume.around(f, r)
    left = plain if rock is None else np.minimum(plain, rock.room_left((cx + LX).ravel(), (cy - LZ).ravel(), plain.ravel()).reshape(plain.shape))
    depth = np.minimum.reduce([left, pits.off(f, cx + LX, cy - LZ), f.shaft(cx + LX, cy - LZ)])
    open_ = depth >= CLEAR
    piece = largest_piece(open_)
    if piece.sum() < LEAST:
        return None
    margin = np.minimum(hx - np.abs(LX), hy - np.abs(LZ))
    j, i = np.unravel_index(int(np.argmax(np.where(piece, np.minimum(depth, margin), -np.inf))), depth.shape)
    rows = ["".join("1" if cell else "0" for cell in line) for line in piece]
    return rows, (float(ax[i]), float(az[j]))


def largest_piece(cells):
    """The largest 4-connected piece of a boolean grid."""
    seen = np.zeros(cells.shape, bool)
    best = np.zeros(cells.shape, bool)
    for start in zip(*np.nonzero(cells)):
        if seen[start]:
            continue
        piece, todo = [], [start]
        seen[start] = True
        while todo:
            j, i = todo.pop()
            piece.append((j, i))
            for nj, ni in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
                if 0 <= nj < cells.shape[0] and 0 <= ni < cells.shape[1] and cells[nj, ni] and not seen[nj, ni]:
                    seen[nj, ni] = True
                    todo.append((nj, ni))
        if len(piece) > best.sum():
            best = np.zeros(cells.shape, bool)
            best[tuple(np.array(piece).T)] = True
    return best


def rows_of(f, members=None):
    """{room id: play_zones.cave_row()} for the storey's shell rooms, or for `members` of them."""
    out = {}
    for r in f.members if members is None else members:
        if r.wet:
            continue
        found = floor_mask(f, r)
        if found is None:
            continue
        rows, stand = found
        hx, hy = r.half
        zone = {"mask": {"origin": [-hx, -hy], "cell": 1.0, "rows": rows}}
        out[r.id] = play_zones.cave_row(1.0, zone, stand, "the hollow's floor", (hx, hy))
    return out


def write(out, rooms):
    """OUT/play_zones_cave.json (play_zones.CAVE_FILE), read by play_zones.write()."""
    with open(os.path.join(out, play_zones.CAVE_FILE), "w", encoding="utf-8") as handle:
        json.dump({"rooms": rooms}, handle, separators=(",", ":"))
        handle.write("\n")
