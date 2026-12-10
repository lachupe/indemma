"""R10 of the water rules (water_verdict.py): the channel between rooms of water side by side. Split out of water_verdict.py (file sizes);
water_verdict re-exports these names."""
from __future__ import annotations

import numpy as np

from bake.land.water_rules import WATER_GAP
from bake.water.rect_faces import faces_across


## Rooms of water side by side are one water (closed_sides(): no bank between them): their water stays joined, through a channel at least
## CHANNEL_LEAST points across where both rooms' own water is that wide (a rill narrower than that is joined at its own width). The outline
## polish (bake/water/outlines.py) and every pass after the water is laid keep it (water track S7b: the polish broke Nan Duin's river into pools).
CHANNEL_LEAST = 3
CHANNEL_MARGIN = 4               # points about the two rooms' rects the channel may wind through


def water_links(plates, box, shape):
    from bake.water import water_verdict as V
    """[(room a, room b, (j0, j1, i0, i1) of a, the same of b)] the rooms of water whose rects lie side by side (WATER_GAP, as closed_sides()
    reads them): surface.json plates with a `water` level, no bridge or deck, in the grid."""
    rooms = []
    for pid, p in plates.items():
        if "water" not in p or not p.get("c") or p.get("kind") in ("bridge", "deck") or p.get("deck") is not None:
            continue
        pts = V._points_of(V._rect(p), box, shape)
        if pts[0] < pts[1] and pts[2] < pts[3]:
            rooms.append((pid, V._rect(p), pts))
    by_cell = {}
    for k, (_pid, rect, _pts) in enumerate(rooms):
        by_cell.setdefault((int(np.floor(rect[0])), int(np.floor(rect[1]))), []).append(k)
    out = []
    for k, (pid, rect, pts) in enumerate(rooms):
        cx, cy = int(np.floor(rect[0])), int(np.floor(rect[1]))
        for dx in (-2, -1, 0, 1, 2):
            for dy in (-2, -1, 0, 1, 2):
                for m in by_cell.get((cx + dx, cy + dy), ()):
                    if m <= k:
                        continue
                    other = rooms[m]
                    if any(faces_across(rect, side, other[1], WATER_GAP) for side in V.SIDES):
                        out.append((pid, other[0], pts, other[2]))
    return sorted(out, key=lambda t: (int(t[0]), int(t[1])))


def _plus_core(wet):
    """The wet points whose four neighbours are wet (a channel CHANNEL_LEAST points across holds a line of them)."""
    core = wet.copy()
    core[1:] &= wet[:-1]
    core[:-1] &= wet[1:]
    core[:, 1:] &= wet[:, :-1]
    core[:, :-1] &= wet[:, 1:]
    core[0] = core[-1] = False
    core[:, 0] = core[:, -1] = False
    return core


def _joined(mask, seed, goal):
    """Whether the 4-connected region of `mask` grown from `seed` reaches a `goal` point (bool arrays of one window)."""
    reach = mask & seed
    if not reach.any() or not (mask & goal).any():
        return False
    while True:
        if (reach & goal).any():
            return True
        grown = reach.copy()
        grown[1:] |= reach[:-1]
        grown[:-1] |= reach[1:]
        grown[:, 1:] |= reach[:, :-1]
        grown[:, :-1] |= reach[:, 1:]
        grown &= mask
        if (grown == reach).all():
            return False
        reach = grown


def link_fault(wet, a, b, margin=CHANNEL_MARGIN):
    """None, or "apart" (the two rooms' water is not joined) or "narrow" (joined only through water under CHANNEL_LEAST points across while
    both rooms' own water is that wide), for rooms of water with point boxes `a`, `b` ((j0, j1, i0, i1)) on the bool grid `wet`. A room
    with no water in its box (a realised space, water drawn elsewhere) is no fault."""
    rows, cols = wet.shape
    j0, j1 = max(min(a[0], b[0]) - margin - 1, 0), min(max(a[1], b[1]) + margin + 1, rows)
    i0, i1 = max(min(a[2], b[2]) - margin - 1, 0), min(max(a[3], b[3]) + margin + 1, cols)
    w = wet[j0:j1, i0:i1]
    sa, sb = np.zeros(w.shape, bool), np.zeros(w.shape, bool)
    sa[a[0] - j0:a[1] - j0, a[2] - i0:a[3] - i0] = True
    sb[b[0] - j0:b[1] - j0, b[2] - i0:b[3] - i0] = True
    if not (w & sa).any() or not (w & sb).any():
        return None
    if not _joined(w, sa, sb):
        return "apart"
    core = _plus_core(w)
    if (core & sa).any() and (core & sb).any() and not _joined(core, sa, sb):
        return "narrow"
    return None


def channel_faults(wet, plates, box, links=None, marsh=frozenset()):
    """R10: {"apart": [(room a, room b)], "narrow": [(room a, room b)]} the rooms of water side by side whose water is not joined, or joined only through a
    channel under CHANNEL_LEAST points across where both are wider (link_fault()); not a pair with a room of `marsh`: marsh water is pools (the user,
    2026-11-02), and marsh pools touching a river or another water through a thin joint is how a marsh looks, not a fault (coordinator, 2026-11-13)."""
    out = {"apart": [], "narrow": []}
    for ra, rb, a, b in (water_links(plates, box, wet.shape) if links is None else links):
        kind = None if ra in marsh or rb in marsh else link_fault(wet, a, b)
        if kind:
            out[kind].append((ra, rb))
    return out


