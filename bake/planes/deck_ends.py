"""A bridge's walked ends: the abutment the planes stage lays (planes_faces held_points_step) and what the doors' hold leaves alone there
(a cave door of the room under the deck, on the deck's end side, once pulled the bank down to the canyon floor: 115363, 7176, 257)."""
import numpy as np

from bake.water.deck_plates import _points_of, _rect, decks_of


## A bridge's walked end: the abutment the planes stage lays (planes_faces ABUT_UNDER under the deck, then the bank past it). One place for it:
## the doors' hold (bake/edges/door_sites.py) leaves it alone and a door on that side line reaches no further out.
DECK_END_UNDER = 2.2             # units under the deck's end the abutment holds (planes_faces.ABUT_UNDER)
DECK_END_OUT = 11.0              # units past the deck's end the bank strip is kept: the most a door's threshold reaches out (DOOR_OUT + DOOR_FADE, its wander)


def deck_ends(plates):
    """[(side, line, lo, hi, rect)] each bridge's two walked ends: the side of the deck the walk leaves by (east/west for a deck along x,
    north/south along y), the line's coordinate in cells (x for east/west, y for north/south), the deck's extent across it (cells), the deck's rect."""
    out = []
    for _pid, kind, _top, p in decks_of(plates):
        if kind != "bridge":
            continue
        w, s, ww, hh = r = _rect(p)
        if p.get("along", "x") == "x":
            out += [("west", w, s, s + hh, r), ("east", w + ww, s, s + hh, r)]
        else:
            out += [("south", s, w, w + ww, r), ("north", s + hh, w, w + ww, r)]
    return out


def deck_end_mask(plates, box, shape):
    """Bool mask of the bank strip at every bridge's walked ends: from DECK_END_UNDER under the deck to DECK_END_OUT past it, the deck's width."""
    mask = np.zeros(shape, bool)
    under, out = DECK_END_UNDER / 16.0, DECK_END_OUT / 16.0
    for side, line, lo, hi, (w, s, ww, hh) in deck_ends(plates):
        if side in ("west", "east"):
            a, b = (line - out, line + under) if side == "west" else (line - under, line + out)
            rect = (a, s, b - a, hh)
        else:
            a, b = (line - out, line + under) if side == "south" else (line - under, line + out)
            rect = (w, a, ww, b - a)
        j0, j1, i0, i1 = _points_of(rect, box, shape)
        if j0 < j1 and i0 < i1:
            mask[j0:j1, i0:i1] = True
    return mask

