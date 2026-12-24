"""The rock the cave shell owns in a frame, and the ways out of a frame (one rule for the shell's rooms, the shell's surround plane and the frame's land)."""
import numpy as np

from bake.room_rules.side_records.frame_rect import lattice_rect
from bake.shared import vocab
from bake.shared.grid import CELL_UNITS, FINE

OUT_SIDES = ("north", "east", "south", "west")
TAKEN = 0.05
SKY_AT = 8
TERRAIN_AT = 9
WALLS_AT = 7
ALOFT_LETTER = "a"
CLOSED_SKIES = ("underground", "roofed")
NO_LAND = tuple(vocab.terrain("water_and_under")) + tuple(vocab.terrain("town"))


def claim():
    """Cells past a bounded room's rectangle the shell's rock may be claimed: MOUTH_REACH (the massif's grow and roll-off, the cave shell's own
    constants) in cells, less one grid step. Imported when asked: the cave shell's field reads this module through rooms."""
    from bake.cave_shell.field import MOUTH_REACH
    return MOUTH_REACH / CELL_UNITS - 1.0 / FINE


def bounded_rooms(rows, shell, order):
    """The rooms of `shell` whose rock stops at claim() cells (FIX.1673): a shell room under open sky on a storey whose `order` also keeps a room
    under open sky (the row's sky, as frame_land.inside_rock() tells a surface storey): the cave shell's massif ends MOUTH_REACH units past
    the room, and the land beyond is that kept room's, not rock. claim() is that reach less one grid step, so the first point past the rock
    is under the drawn rock's edge whatever face the client skips. Underground or roofed rooms, rooms of water or under it, and built ones
    (the terrain sets water_and_under and town: no open ground beyond them) and storeys of shell rooms alone keep the
    nearer() claim without a limit. A frame with a room up a tree (the walls' letter ALOFT: its rooms stand in the crowns, FIX.1367, and a
    tunnel beside such a room is a canopy tunnel) keeps the nearer() claim whole: ground at that height is no land to give."""
    if any(ALOFT_LETTER in row[WALLS_AT] for row in rows.values()):
        return []
    def open_sky(rid):
        return rows[rid][SKY_AT] not in CLOSED_SKIES
    if not any(open_sky(rid) for rid in order if rid not in shell):
        return []
    return [rid for rid in shell if open_sky(rid) and rows[rid][TERRAIN_AT] not in NO_LAND]


def shell_rock(rects, shell, order, px, py, bounded=()):
    """The points of a frame the cave shell's rock owns: nearer a room of `shell` than any other of `order` (nearer()), over the rooms given:
    one storey's rooms (frame_land.storey_rock(), FIX.974). The one rule for the surround's plane (shell_plane()) and the land's kind SHELL
    (make(), by the storey of the room each point's land comes from, which leaves a room's own points and the strip past a way out to the
    land, as shell_plane() leaves it to the surround's way out)."""
    return nearer(rects, shell, [rid for rid in order if rid not in shell], px, py, bounded)


def nearer(rects, shell, others, px, py, bounded=()):
    """The points nearer (or at equal distance to) a room the cave shell draws (`shell`) than any other room's rectangle: the shell's rock,
    not the land (FIX.640/641, FIX.1279). Ties go to the shell so a shell room's closed side keeps its band when touching a kept room at a
    corner. Rectangle by rectangle. Past claim() cells of the rectangles of `bounded` (bounded_rooms()) a point nearest one of them is not the
    shell's (FIX.1673)."""
    if not shell:
        return np.zeros((py.size, px.size), bool)
    if not others:
        return np.ones((py.size, px.size), bool)

    def nearest(rids):
        best = np.full((py.size, px.size), np.inf)
        for rid in rids:
            x0, y0, x1, y1 = rects[rid]
            dx = np.maximum(np.maximum(x0 - px, px - x1), 0.0)[None, :]
            dy = np.maximum(np.maximum(y0 - py, py - y1), 0.0)[:, None]
            np.minimum(best, np.hypot(dx, dy), out=best)
        return best
    rock = nearest(shell) <= nearest(others)
    if bounded:
        loose = nearest([rid for rid in shell if rid not in bounded])
        held = nearest(bounded)
        rock &= ~((held <= loose) & (held > claim()))
    return rock


def outside_box(rect, side):
    """The outside cell past side `side` of lattice rectangle `rect` (x0, y0, x1, y1): a cell deep, the side wide."""
    x0, y0, x1, y1 = rect
    return {"north": (x0, y1, x1, y1 + 1), "south": (x0, y0 - 1, x1, y0), "east": (x1, y0, x1 + 1, y1), "west": (x0 - 1, y0, x0, y1)}[side]


def frame_ways_out(rows, edges):
    found = set()
    for e in edges:
        if e.get("passage") == "vertical" or e.get("kind") == "closed" or not (e.get("exit_a") or e.get("exit_b")):
            continue
        for s, o in (("a", "b"), ("b", "a")):
            rid, side, far = e.get(s), str(e.get("dir_" + s) or ""), e.get(o)
            if rid in rows and far and far not in rows and side in OUT_SIDES:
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
