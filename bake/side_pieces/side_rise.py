"""How high a closed side's pieces stand (FIX.375): a side without an exit reads closed only where what closes it tops out at eye height
(gap_rule.CLOSE_H) over the higher of its own foot and the room's floor. The one place that makes a course as tall as the rule asks, after it stands.

A piece whose foot lies in a dip under the floor rises by the dip as well, at most FALL; where the land along the line mostly falls further than
that, the side is a drop (FIX.1350) and the course is measured from its own foot. Openings keep their width: nothing here widens or moves a piece.

On open land (every room of the side OPEN_LAND, no drop, not a roof over a room) a course stays a field's course, not a tower:
  OPEN_MOST     no piece tops out higher than that over its own foot, but trees, a forest's edge and rock faces (FREE_KINDS)
  UNNAMED_MOST  a LOW_WALLS course neither the words, the place nor a hand names (NAMED_BY) stays that low on a side without an exit, and a row of
                SCREEN stands behind it and closes the side
  NAMED_MOST    a named one, and one beside an exit's way, rises to that at the most
  DIP_MOST      a foot that lies deeper under the floor is not raised by more; the rest is the land's (or a drop's)

On every land a fence (FENCES), named or not, stands at the one height data/course_heights.json holds, over its own foot (MAPEDIT.901)."""
import math
import random

import numpy as np

from bake.shared import course_heights
from bake.side_pieces import battlements as bl
from bake.side_pieces import gap_rule, way_clear

FALL = 1.5
OPEN_LAND = ("FIELD", "ROAD", "BRUSH")
OPEN_MOST = 2.6
UNNAMED_MOST = 1.5
NAMED_MOST = 2.0
DIP_MOST = 0.8
FREE_KINDS = ("forest_edge", "lone_tree", "canopy", "cliff_face", "crag", "lip_crag")
LOW_WALLS = ("drystone_wall",)
FENCES = ("fence", "field_fence")
NAMED_BY = ("words", "place", "hand")
SWAY = 0.25
SCREEN = "bramble"
SCREEN_OFF = 0.45
SCREEN_DEEP = 0.8
STOUT = 1.0
LONG_ENOUGH = ("log", "post")
OVER = {True: (0.02, 0.07), False: (0.05, 0.45)}
HERO_SHARE = 0.17
ROLES = ("core", "hero", "cover", "filler", "enclosure", "join")


def floor_of(world, e):
    """The higher floor of the rooms edge `e` parts, None where neither has one."""
    rooms = world.get("rooms") or {}
    floors = [(rooms.get(str((e or {}).get(k))) or {}).get("floor") for k in ("a", "b")]
    return max((float(f) for f in floors if f is not None), default=None)


def line_heights(g, ground):
    us = np.arange(0.25, g.L, 0.5)
    at = [g.xy(u, g.centre(u)) for u in us]
    return np.asarray(ground.at(np.array([a[0] for a in at]), np.array([a[1] for a in at])), float)


def falls(g, ground, floor, k=1.0):
    """Whether the land along side `g`'s line mostly lies more than FALL under `floor` (or the side is too short to tell): a drop, not a dip."""
    line = line_heights(g, ground)
    return not len(line) or float(np.median(floor - line)) > FALL * k


def look_of(world, e, rec, g, ground, terrains, k=1.0):
    floor = floor_of(world, e)
    course = rec.get("blocker") or (rec.get("enclosure") or {}).get("kind")
    by = rec.get("by") or (rec.get("enclosure") or {}).get("by")
    aloft = all(bl.roof_room(world, e[f]) for f in ("a", "b") if (e or {}).get(f)) and bool(e)
    return {"open": not aloft and bool(terrains) and all(t in OPEN_LAND for t in terrains) and not (floor is not None and falls(g, ground, floor, k)),
            "shut": "entrance" not in rec and (e or {}).get("kind") in ("closed", "void"),
            "named": [course] if course and by in NAMED_BY else []}


def on_rim(look, kind):
    """What the limits read of a side whose `kind` course stands on a drop's rim (side_rim.py): no open land, the course named."""
    return dict(look or {}, open=False, named=[kind])


def seen(g):
    return getattr(g, "look", None) or {}


def named(g, kind):
    return kind in seen(g).get("named", ())


def screened(g, kind):
    """Whether a `kind` course on side `g` stays under the closing height, so that a row of SCREEN behind it closes the side."""
    return low(seen(g), kind)


def low(look, kind):
    return bool(look.get("open") and look["shut"]) and kind in LOW_WALLS and kind not in look["named"] and UNNAMED_MOST < gap_rule.CLOSE_H


def wall_tall(sp, g, kind):
    """(low, high) of the height a dry-stone wall is laid at on side `g`."""
    if screened(g, kind):
        return UNNAMED_MOST - SWAY, UNNAMED_MOST
    return sp.NAMED_TALL if named(g, kind) else sp.WALL_TALL


def most_of(g, kind, mesh, role):
    """The height over its own foot a piece of `kind` on side `g` may have."""
    return math.inf if role not in ROLES + ("small",) or mesh == "tree" else limit(seen(g), kind)


def fence_top(ground, p):
    """The height a standing piece `p` tops out at where it is a fence's panel, None for any other piece (side_pieces.stand())."""
    if p.mesh != "fence" or p.kind not in FENCES or p.most == math.inf or p.lift > 0:
        return None
    return float(ground.at(np.array([p.x]), np.array([p.y]))[0]) + p.most


def limit(look, kind):
    """The height a course of `kind` may have on a side read as `look`."""
    if kind in FENCES:
        return course_heights.height_of("fence")
    if not look.get("open") or kind in FREE_KINDS:
        return math.inf
    if kind not in LOW_WALLS:
        return OPEN_MOST
    return min(OPEN_MOST, UNNAMED_MOST if low(look, kind) else NAMED_MOST)


def behind(sp, g):
    """Side `g` with the band behind a wall on its line: the deeper of the two halves the line parts, clear of the wall."""
    mid = max(g.lo + 0.4, min(g.hi - 0.4, 0.0))
    if g.hi - mid >= mid - g.lo:
        return sp.sb.sub(sp, g, max(g.lo, min(mid + SCREEN_OFF, g.hi - SCREEN_DEEP)), g.hi)
    return sp.sb.sub(sp, g, g.lo, min(g.hi, max(mid - SCREEN_OFF, g.lo + SCREEN_DEEP)))


def lay_screened(sp, g, rng, kind, u0, u1, role):
    """A course of a screened() kind over [u0, u1] and the SCREEN behind it."""
    return sp.lay_course(g, rng, kind, u0, u1, role, True) + sp.lay_course(behind(sp, g), rng, SCREEN, u0, u1, role)


def stout(sp, p, k=1.0):
    """Whether piece `p` is broad enough to stand eye high: a wall's or a fence's length, or a body STOUT across. A pebble is not stretched to a post."""
    return p.role == "filler" or p.mesh in sp.LONG_MESHES + LONG_ENOUGH or 2.0 * p.wr >= STOUT * k


def bases(g, ps, ground, floor):
    """What each piece's top is measured from: the higher of the ground at its foot and `floor`, the floor left out where the side falls away."""
    foot = np.asarray(ground.at(np.array([p.x for p in ps]), np.array([p.y for p in ps])), float)
    if floor is None:
        return foot, foot
    if falls(g, ground, floor):
        return foot, foot
    return foot, foot + np.clip(floor - foot, 0.0, DIP_MOST if seen(g).get("open") else FALL)


def raised(sp, g, ps, ground, floor=None, k=1.0):
    """The standing pieces `ps` of side `g`, each that closes the side made tall enough to close it at eye height, never lower than it was."""
    up = [p for p in ps if p.lift <= 0 and p.mesh not in sp.sparse.MESHES and p.h > way_clear.CLEAR_H * k
          and ((p.role in ROLES and stout(sp, p, k)) or (p.role in ROLES + ("small",) and sp.closes(p, k)))]
    if not up or g.floor is not None:
        return ps
    feet, base = bases(g, up, ground, floor)
    for p, foot, b in zip(up, feet, base, strict=True):
        lo, hi = OVER[p.kind in sp.STRAIGHT_KINDS]
        top = float(b) + (gap_rule.CLOSE_H + random.Random("%s:%.2f:%.2f" % (g.key, p.u, p.v)).uniform(lo, hi)) * k
        top = min(top, float(foot) + p.most)
        if p.z + p.h >= top:
            continue
        if p.role == "hero":
            p.z = min(p.z, round(float(foot) - HERO_SHARE * (top - float(foot)) / (1.0 - HERO_SHARE), 2))
        p.h = top - p.z
    return ps


def towering(sp, g, ps, ground, floor, height):
    up = [p for p in ps if p.lift <= 0 and p.mesh == sp.SPEC["hedgerow"][0]]
    if not up or floor is None:
        return ps
    feet = np.asarray(ground.at(np.array([p.x for p in up]), np.array([p.y for p in up])), float)
    for p, foot in zip(up, feet, strict=True):
        top = max(floor, float(foot)) + height + random.Random("%s:%.2f:%.2f" % (g.key, p.u, p.v)).uniform(-SWAY, SWAY)
        p.h = max(p.h, top - p.z)
    return ps
