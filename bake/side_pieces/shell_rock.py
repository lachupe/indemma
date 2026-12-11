"""The rock the cave shell owns in a frame, and the ways out of a frame (one rule for the shell's rooms, the shell's surround plane and the frame's land)."""
import numpy as np

OUT_SIDES = ("north", "east", "south", "west")
TAKEN = 0.05


def lattice_rect(row):
    """A row's rectangle on the lattice [west, south, east, north] (side_frames.rect_of())."""
    w, s = float(row[0]) + 0.5, float(row[1]) + 0.5
    return (w, s, w + float(row[2]), s + float(row[3]))


def shell_rock(rects, shell, order, px, py):
    """The points of a frame the cave shell's rock owns: nearer a room of `shell` than any other of `order` (nearer()), over every storey.
    The one rule for the surround's plane (shell_plane()) and the land's kind SHELL (make(), which leaves a room's own points and the strip
    past a way out to the land, as shell_plane() leaves it to the surround's way out)."""
    return nearer(rects, shell, [rid for rid in order if rid not in shell], px, py)


def nearer(rects, shell, others, px, py):
    """The points nearer a room the cave shell draws (`shell`) than any other room's rectangle: the shell's rock, not the land
    (FIX.640/641). The land of a frame's open rooms spread over the whole frame, its caves too; the surround's rock stood over it there,
    but where the shell is the rock (FEAT.212) the surround gives way round its rooms (the shell's rock, shell_rock(): FIX.652) and
    the land lay bare: a flat sheet with the rooms cut out, 8438 at Goblin-town's mouth floating on it. Rectangle by rectangle."""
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
    return nearest(shell) < nearest(others)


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
