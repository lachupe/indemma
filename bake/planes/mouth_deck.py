"""The cave mouths and the bridges' decks (FEAT.224 E22; beside bake/planes/mouth_land.py, which re-exports these): the deck over a mouth roofs
its land (deck_roof(), under_roof(), roofed()), and a bridge room's own deck is its mouth's threshold (own_deck()). Pure but deck_roof()'s
read of the plates."""
from __future__ import annotations

import numpy as np

from bake.shared.grid import FINE


def deck_roof(plates, box, shape):
    """Per fine point of `shape`, the land's highest under a bridge's deck (bake/water/bridges_under.py: DECK_CLEAR under its top; float16 never
    over it), +inf off the bridges' cells. A mouth under a bridge (116953 W, the culvert under 116934) is roofed by the deck: its land is
    laid no higher (roofed(), so the decks' clearance never undoes it) and a wall that meets the deck's underside stands to the deck."""
    from bake.water import bridges_under as bu
    roof = np.full(shape, np.inf)
    for _bid, b in sorted(plates.items()):
        if b.get("kind") != "bridge" or "c" not in b or "f" not in b:
            continue
        j0, j1, i0, i1 = bu._cell_points(b, box, FINE, shape)
        if j0 < j1 and i0 < i1:
            roof[j0:j1, i0:i1] = np.minimum(roof[j0:j1, i0:i1], float(bu._under_top(float(b["f"]))))
    return roof


def under_roof(land, roof, mine=None):
    """`land` let down to the deck's underside where it stands over it but not ABOVE_MOST over the deck (as clear_under_decks() would, so
    the decks find nothing to let down in a mouth's land); `roof` None or all +inf: unchanged. `mine`: the points the mouth may set (not
    another's: walks, stand areas, water, an earlier mouth's ground; the bake re-check moved 116953 W's and 118750 E's bridge walks)."""
    if roof is None or not np.isfinite(roof).any():
        return land
    from bake.water import bridges_under as bu
    near = (land > roof) & (land <= roof + bu.DECK_CLEAR + bu.ABOVE_MOST)
    if mine is not None:
        near &= mine
    return np.where(near, roof, land).astype(land.dtype)


def own_deck(plate, roof, floor):
    """Bool over `roof`'s window (deck_roof()): the points under a deck standing at the door's `floor` (its underside DECK_CLEAR under it,
    within LIP) when the mouth's own room is a bridge (its plate's kind): the deck itself is that mouth's threshold, the land under it the
    gorge's (112509 S, a gorge deck whose south bank is the cave: its mouth's pocket at the deck's end is the abutment); None for any
    other room (a deck over another room's edge leaves its threshold dipped: E22). Pure."""
    if roof is None or plate.get("kind") != "bridge" or not np.isfinite(roof).any():
        return None
    from bake.water import bridges_under as bu
    from bake.planes.mouth_land import LIP
    return np.isfinite(roof) & (np.abs(roof + bu.DECK_CLEAR - floor) <= LIP)


def roofed(land, roof, floor):
    """Bool: the points of `land` that meet a deck's underside (deck_roof(), within TOLERANCE) where that underside stands the opening's
    height (INSET_HEIGHT) or more over the door's `floor`: a wall there stands to the deck. A deck lower than that roofs no opening (the
    bake re-check: 112509 S, beside a bridge at its own floor, read its threshold as roofed)."""
    from bake.planes.mouth_land import INSET_HEIGHT, TOLERANCE
    return (land >= roof - TOLERANCE) & (roof >= floor + INSET_HEIGHT - TOLERANCE)
