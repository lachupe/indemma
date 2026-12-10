"""The deck plates (bridges and docks) and their footprints on the fine grid: pure helpers the water verdict (bake/water/water_verdict.py), the
bridge ends (bake/planes/deck_ends.py) and the doors' hold read. Kept apart so the surface tile's doors import no verdict (and through it no verifier)."""
import numpy as np

from bake.shared.grid import FINE


def _rect(plate):
    """A plate's rect in cells (west, south, width, height)."""
    cx, cy = plate["c"]
    pw, ph = (plate.get("part") or (16.0, 16.0))[:2]
    return (cx - pw / 32.0, cy - ph / 32.0, pw / 16.0, ph / 16.0)


def _points_of(rect, box, shape):
    """(j0, j1, i0, i1) half open: the fine points whose middles lie in the rect (cells)."""
    w, s, ww, hh = rect
    i0 = int(np.ceil((w - box["west"] + 0.5) * FINE - 0.5))
    i1 = int(np.floor((w + ww - box["west"] + 0.5) * FINE - 0.5)) + 1
    j0 = int(np.ceil((box["north"] + 0.5 - (s + hh)) * FINE - 0.5))
    j1 = int(np.floor((box["north"] + 0.5 - s) * FINE - 0.5)) + 1
    return max(j0, 0), min(j1, shape[0]), max(i0, 0), min(i1, shape[1])


def decks_of(plates):
    """[(id, kind, top, plate)] the deck plates, bridges and docks: a bridge plate's `f`, a dock plate's `f` (kind "deck": a dock is a deck)."""
    out = []
    for pid, p in sorted(plates.items(), key=lambda kv: int(kv[0])):
        if p.get("kind") == "bridge":
            out.append((pid, "bridge", float(p["f"]), p))
        elif p.get("kind") == "deck":
            out.append((pid, "dock", float(p["f"]), p))
        elif p.get("deck") is not None:           # (the surface stage's dock plate, until the planes stage ends: decks())
            out.append((pid, "dock", float(p["deck"]), p))
    return out


def deck_mask(plates, box, shape):
    """Bool mask of every deck's footprint points (R1 leaves them to R4)."""
    mask = np.zeros(shape, bool)
    for _pid, _kind, _top, p in decks_of(plates):
        j0, j1, i0, i1 = _points_of(_rect(p), box, shape)
        if j0 < j1 and i0 < i1:
            mask[j0:j1, i0:i1] = True
    return mask
