"""The rock the cave shell owns in a frame, and the ways out of a frame (one rule for the shell's rooms, the shell's surround plane and the frame's land)."""
import numpy as np

from bake.inputs.sky import OPEN, ROOFED, UNDERGROUND
from bake.room_rules.side_records.frame_rect import lattice_rect
from bake.shared.grid import CELL_UNITS

OUT_SIDES = ("north", "east", "south", "west")
TAKEN = 0.05
MASSIF_GROW = 1.0
EDGE_OUT = 1.5
DRAWN_REACH = (MASSIF_GROW + EDGE_OUT) / CELL_UNITS
SKY, TERRAIN = 8, 9


def surface_storeys(rows, order):
    return {int(rows[rid][4]) for rid in order if sky_at(rows[rid]) not in (UNDERGROUND, ROOFED)}


def shell_rock(rows, rects, shell, order, px, py):
    """The points of a frame the cave shell's rock owns: nearer a room of `shell` than any other of `order` (nearer()), over the rooms given:
    one storey's rooms (frame_land.storey_rock(), FIX.974). The one rule for the surround's plane (shell_plane()) and the land's kind SHELL
    (make(), by the storey of the room each point's land comes from, which leaves a room's own points and the strip past a way out to the
    land, as shell_plane() leaves it to the surround's way out). On a surface storey (surface_storeys()), and on any storey with a room the
    shell does not draw, the shell owns no point past what its mesh draws round its rooms (drawn()): the rest is the land's or the
    surround's."""
    others = [rid for rid in order if rid not in shell]
    owned = nearer(rects, shell, others, px, py)
    if others or surface_storeys(rows, order):
        owned &= drawn(rects, shell, px, py)
    return owned


def nearer(rects, shell, others, px, py):
    """The points nearer (or at equal distance to) a room the cave shell draws (`shell`) than any other room's rectangle: the shell's rock,
    not the land (FIX.640/641, FIX.1279). Ties go to the shell so a shell room's closed side keeps its band when touching a kept room at a
    corner. Rectangle by rectangle."""
    if not shell:
        return np.zeros((py.size, px.size), bool)
    if not others:
        return np.ones((py.size, px.size), bool)

    return distance(rects, shell, px, py) <= distance(rects, others, px, py)


def drawn(rects, shell, px, py):
    return distance(rects, shell, px, py) <= DRAWN_REACH


def distance(rects, rids, px, py):
    best = np.full((py.size, px.size), np.inf)
    for rid in rids:
        x0, y0, x1, y1 = rects[rid]
        dx = np.maximum(np.maximum(x0 - px, px - x1), 0.0)[None, :]
        dy = np.maximum(np.maximum(y0 - py, py - y1), 0.0)[:, None]
        np.minimum(best, np.hypot(dx, dy), out=best)
    return best


def outside_box(rect, side):
    """The outside cell past side `side` of lattice rectangle `rect` (x0, y0, x1, y1): a cell deep, the side wide."""
    x0, y0, x1, y1 = rect
    return {"north": (x0, y1, x1, y1 + 1), "south": (x0, y0 - 1, x1, y0), "east": (x1, y0, x1 + 1, y1), "west": (x0 - 1, y0, x0, y1)}[side]


def sky_at(row):
    return row[SKY] if len(row) > SKY else ""


def leaves(rows, rid, far):
    """Whether a level way of room `rid` to `far` leaves the frame's rooms: into a room the frame does not hold, or out of the rock onto
    land under the open sky, not under water, the frame holds elsewhere (not across the side: there it stands on the outside cell, and the way is no way out)."""
    return far not in rows or (sky_at(rows[rid]) == UNDERGROUND and sky_at(rows[far]) == OPEN and rows[far][TERRAIN] != "UNDERWATER")


def frame_ways_out(rows, edges):
    """[(room, side)] of the level ways out of a frame (leaves()) whose outside cell no room of the frame holds on their storey. A way
    with no edge back names its far room in `far`."""
    found = set()
    for e in edges:
        if e.get("passage") == "vertical" or e.get("kind") == "closed" or not (e.get("exit_a") or e.get("exit_b")):
            continue
        for s, o in (("a", "b"), ("b", "a")):
            rid, side, far = e.get(s), str(e.get("dir_" + s) or ""), e.get(o) or (e.get("far") if e.get("exit_" + s) else "")
            if rid in rows and far and side in OUT_SIDES and leaves(rows, rid, far):
                found.add((rid, side))
    rects = {rid: lattice_rect(r) for rid, r in rows.items()}
    out = []
    for rid, side in sorted(found):
        box = outside_box(rects[rid], side)
        storey = int(rows[rid][4])
        if not any(int(r[4]) == storey and min(box[2], rects[k][2]) - max(box[0], rects[k][0]) > TAKEN
                   and min(box[3], rects[k][3]) - max(box[1], rects[k][1]) > TAKEN for k, r in rows.items() if k != rid):
            out.append((rid, side))
    return out
