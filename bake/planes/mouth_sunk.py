"""The bare opening of an ordinary cave mouth, beside bake/planes/mouth_land.py, which lays it first for an ordinary mouth (lay()). The file's name
is from the sunk opening it replaced (the user, 2026-11-17); B3 of the cave/wall/ground blocks (docs/tasks/blocks/BLOCKS.md): the seat fits the
place, not the place the model, so nothing sinks any more: the opening's sill is the room's own floor at that side.

An ordinary mouth (ordinary(): a knoll's, an outcrop's or a fissure's, not a lip on the side line, a crawl opening, a hand's site or a grand
way: grand()) is a bare opening WIDTH wide and at most CLEAR high at the room's floor; the land over and behind it stands TOP over the floor (the
opening's top, CLEAR, and COVER over it; the mound adds its tolerance and CRAG) as ONE mound (mouth_land.mound_lift()) WIDTH and POCKET_RIM
either side across, falling off to the land round it no steeper than MOUND_SLOPE, rounded: no side walls, no box. The opening is never taller than the face it is cut into (mouth_frames.frames_of() clamps its height to the
face behind it). Never in a room of water, nor where water lies within REACH of it (wet_near()) or the land beside its trough stands under
the floor (fault()'s `before`): there the mouth is laid as before (the row's `unbare`). Pure."""
from __future__ import annotations

import numpy as np

from bake.shared import lexicon

WIDTH = 5.0                         # units: the opening's width (wide and low: a wide opening covers the grid's ramps beside its floor)
CLEAR = 2.4                         # units: its clear height at most (data/races.json: a troll stands 2.30)
LEAST = 1.2                         # units: the least clear height a face may leave it (a stooped opening)
HALF = WIDTH / 2.0
STEP = 2.0                          # units between the land's points (bake/shared/grid.py FINE: 8 a cell of 16): the floor row's length
COVER = 0.3                         # units of land over it (mouth_frames.BARE_UNDER)
TOP = CLEAR + COVER                # units the land round the opening stands over the floor at least (its walls, the mound's top)
CRAG = 0.25                         # units of noise on the mound's top (mouth_land.CRAG["hump"]; its top over the need: 0.2, the half floats' room)
REACH = 4.0                         # units beside the trough and past its back within which water or land under the floor forbids it
VALUES = ("hump", "outcrop", "fissure")     # the values whose mouth is the bare opening (a rock face's and a lip's are cut into standing rock)
LOW = "the land beside the opening lies under the floor"
WET = "water within reach of the opening"


def grand(look):
    """Whether a way's reading makes its mouth grand (today's framed mouth): its own words say great, wide, a gate, a hall or an arch
    (the lexicon's `mouth_words` "grand"), or its style is dwarven or worked (mouth_frames.style(): the dwarves' and the carved doors)."""
    from bake.planes import mouth_frames
    look = look or {}
    words = str(look.get("words", "")).replace("_", " ")
    return bool(lexicon.mouth_word("grand").search(words)) or bool(mouth_frames.style(look))


def ordinary(m, band=False):
    """Whether the mouth `m` ({value, crawl, hand, hill, look}) takes the bare opening (VALUES; never a lip, a crawl, a hand's site, a hill
    or a grand way). Only a mouth whose reading was looked up (`look`: mouth_land.apply() gives every mouth one, {} where none); a mouth
    given without (a made-up one) is laid as before."""
    return m.get("value") in VALUES and not band and not m.get("crawl") and not m.get("hand") and not m.get("hill") \
        and m.get("look") is not None and not grand(m.get("look"))


def _a(along, seat):
    return np.abs(along - (float(seat[1]) if isinstance(seat, (list, tuple)) and len(seat) > 1 else 0.0))


def _s(seat):
    return float(seat[0]) if isinstance(seat, (list, tuple)) else float(seat)


def sill_of(seat):
    """(units past the side where the floor row begins, where it ends): one grid step (STEP) before the pocket's back line, so it holds
    exactly one row of points whatever the seat, and ends at the back line, mouth_land.POCKET_DEPTH behind the seat (just behind the plate:
    the hill behind the plate whole, MAPEDIT.887: "behind the entrance plate, there is still like a huge dip in the cliff")."""
    from bake.planes.mouth_land import POCKET_DEPTH
    end = _s(seat) + POCKET_DEPTH
    return end - STEP, end


def walls_of(out, along, seat):
    """Bool: the points of the opening's walls at `seat` (beside its floor row, and the row behind it), which fault() reads TOP over the
    floor (the mound's top covers them: mouth_land.mound_lift()). Pure."""
    a = _a(along, seat)
    lo, end = sill_of(seat)
    return ((a >= HALF) & (a < HALF + STEP) & (out >= lo) & (out < end)) | ((a < HALF) & (out >= end) & (out < end + STEP))


def cuts(out, along, seat, wall):
    """The cuts' field of the opening at `seat` (the bake cuts the stored land's faces where it changes sign): `wall` (mouth_land pocket()'s,
    POCKET_HALF across) widened to the opening's WIDTH: its flanks and its back line (sill_of(): just behind the plate) are cut faces over
    the whole width of the plate, no ramp of the grid open behind it beside the pocket's middle. Nothing is dug or raised here: the opening's
    floor is the room's, the land over it is the mound's (mouth_land.mound_lift())."""
    from bake.planes.mouth_land import EDGE, POCKET_RIM
    a, (lo, end) = _a(along, seat), sill_of(seat)
    back = out - end + EDGE                                               # across the opening linear to its back line (the cut's crossing)
    own = np.where(a < HALF, np.where(out < lo, back, np.maximum(a - HALF + EDGE, back)), np.minimum(EDGE + out - lo, np.maximum(a - HALF + EDGE, back)))
    return np.where((a <= HALF + POCKET_RIM) & (out < end + 3.0), own, wall)


def wet_near(plate, water, out, along, run):
    """Whether the mouth's room is water or water (`water`: bool on the window, None for none) lies within REACH of where its opening
    may stand (along its side, from mouth_land.MOUTH_IN inside the room to REACH past its pocket's deepest seat)."""
    from bake.planes.mouth_land import FOOT_MID, MOUTH_IN, POCKET_DEPTH
    if plate.get("water") is not None:
        return True
    if water is None:
        return False
    deepest = 2.0 * FOOT_MID                # the foot line wanders to FOOT_MID's 3.4 +- 1.4 (mouth_land FOOT_SHARE): a seat no deeper
    zone = (np.abs(along) <= run / 2.0 + REACH) & (out >= -MOUTH_IN) & (out <= deepest + POCKET_DEPTH + REACH)
    return bool((np.asarray(water, bool) & zone).any())


def fault(out, along, over, seat, before=None):
    """Why the bare opening at `seat` does not hold on `over` (the land minus the door's floor), None where it does: the land before it at
    the floor (mouth_land.LIP; a dip, more than OPEN_LOW under it, refused), its floor row on the floor (LIP), its walls (beside its floor
    row and the row behind it) TOP over the floor; `before`: the land as it stood (the bake's check): none beside its trough (REACH) under
    the floor. The bake's own check (mouth_land lay_once()) and --verify's (bake/planes/mouth_faults.py). Pure."""
    from bake.planes.mouth_land import LIP, MOUTH_IN, OPEN_LOW, TOLERANCE
    a = _a(along, seat)
    lo, end = sill_of(seat)
    front = (a < HALF) & (out >= -MOUTH_IN) & (out < lo)
    pit = (a < HALF) & (out >= lo) & (out < end)
    walls = walls_of(out, along, seat)
    if front.any() and float(over[front].max()) > LIP + TOLERANCE:
        return "the land before the opening stands %.1f over the floor, %.1f at most" % (float(over[front].max()), LIP)
    if front.any() and float(over[front].min()) < -OPEN_LOW:
        return "the threshold dips %.1f under the floor, %.1f at most" % (-float(over[front].min()), OPEN_LOW)
    if not pit.any():
        return "no point in the opening's floor row"
    if float(np.abs(over[pit]).max()) > LIP + TOLERANCE:
        return "the opening's floor stands %.1f off the room's" % float(over[pit][np.argmax(np.abs(over[pit]))])
    if not walls.any() or float(over[walls].min()) < TOP - TOLERANCE:
        return "the opening's walls stand %.1f over the floor, %.1f needed" % (float(over[walls].min()) if walls.any() else 0.0, TOP)
    if before is not None:
        beside = (a >= HALF) & (a <= HALF + REACH) & (out >= lo) & (out <= end + REACH)
        if beside.any() and float(before[beside].min()) < -LIP:
            return LOW
    return None


def first(lay_once, m, *args, **kw):
    """The bare mouth laid by mouth_land's `lay_once` for an ordinary mouth (ordinary()), its body snug round the opening: its row `bare`;
    None for a mouth that is not ordinary."""
    band = kw.get("band", args[7] if len(args) > 7 else False)
    if not ordinary(m, band):
        return None
    return lay_once(m, *args, **dict(kw, snug=True, bare=True, framed=HALF))
