"""See-through growth never closes a side (FIX.496b): reeds, tufts and tree trunks are atmosphere, never a closing course.

The user, 2026-11-14 (MAPEDIT.622, 117122 Soggy Brush): "It seems REEDS were added as a side, which is supposed to block the way. The reeds are
way too sparse for that. Just use the wall". The look rule (decided by Fable, 2026-11-14, amends FIX.496):
  1. a piece closes only if tall (gap_rule.CLOSE_H) and dense: MESHES never close, whatever their height (side_pieces.blocking_spans());
  2. a sparse stretch on a side whose main kind closes is laid as the main kind, the growth thinned to dressing at its foot (stretch());
  3. a side whose kind is itself sparse (KINDS) is closed by CLOSER, wet-brush scrub (SCRUB_H), its growth kept as dressing in front of it and
     thinly behind (lay());
  4. a gap is filled only with a closing kind (closer_of()).
  5. a low kind (LOW: a bank, a ditch, a fallen log, loose stones) never closes by itself either (FIX.375; the user, 2026-11-16, 11031: "Its too low,
     should never be used as exit separator or side really"): its closer stands on the line and the low kind lies at its foot.
bake/side_pieces/side_pieces.py calls these with itself as `sp` (as bake/side_pieces/side_stones.py is called).
"""
from __future__ import annotations

from bake.side_pieces import gap_rule

MESHES = ("reed", "tuft", "tree")
KINDS = ("reed_bed", "marsh_pool", "tussock")
CLOSER = "marsh_scrub"
SCRUB_H = (gap_rule.CLOSE_H + 0.05, gap_rule.CLOSE_H + 0.4)
LOW = {"earth_bank": "bramble", "bank": "bramble", "gully": "bramble", "ditch": "bramble", "deadfall": "bramble",
       "stream_bed": CLOSER, "shore": CLOSER, "scree": "boulder_field"}
KEEP = 0.5
FRONT = 0.6


def closer_of(kind):
    """The kind that closes where `kind` is laid or filled: itself; CLOSER for a sparse kind; LOW's for a low one; brambles for a lone tree (its trunk shuts nothing)."""
    return CLOSER if kind in KINDS else LOW.get(kind, "bramble" if kind == "lone_tree" else kind)


def weak(kind):
    """Whether `kind` never closes a side by itself: see-through or low."""
    return kind in KINDS or kind in LOW


def scrub_h(kind, h, scale=1.0):
    """A piece's height, held to SCRUB_H for the scrub."""
    return min(max(h, SCRUB_H[0] * scale), SCRUB_H[1] * scale) if kind == CLOSER else h


def dress(sp, g, rng, kind, u0, u1):
    """A sparse course's own growth over [u0, u1] thinned to dressing (role small), off the closing line to either side of the band."""
    out = []
    for p in sp.lay_course(g, rng, kind, u0, u1, "small", raw=True):
        if rng.random() >= KEEP:
            continue
        side = 1.0 if rng.random() < FRONT else -1.0
        p.role, p.v = "small", max(g.lo + 0.3, min(g.hi - 0.3, p.v + side * 0.35 * g.span()))
        p.x, p.y = g.xy(p.u, p.v)
        out.append(p)
    return out


def lay(sp, g, rng, kind, u0, u1, role="core"):
    """A weak kind's course: its closer along [u0, u1] with the kind's growth as dressing."""
    return sp.lay_course(g, rng, closer_of(kind), u0, u1, role) + dress(sp, g, rng, kind, u0, u1)


def stretch(sp, g, rng, main, s):
    """A secondary stretch `s` ({kind, from, to}) of a side whose main kind is `main`: a sparse stretch beside a closing main kind is the main kind
    with the growth at its foot ("Just use the wall"); any other is its own course."""
    if weak(s["kind"]) and not weak(main):
        return sp.lay_course(g, rng, main, s["from"], s["to"]) + dress(sp, g, rng, s["kind"], s["from"], s["to"])
    return sp.lay_course(g, rng, s["kind"], s["from"], s["to"])
