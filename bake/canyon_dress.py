"""The growth and scree a canyon-walled side's words name, laid beside its wall (FEAT.227; the user, 2026-11-13: "keep the canyon wall for now,
and place the thorns, trees and scree the words name along those sides too, at the top and the foot").

A side the canyon walls (bake/side_plan/closed_sides.py canyon_wall_sides(); heights.json row `canyon_walls`, its letters) is a cliff the planes stage
draws: the wall from the bed up to the rim, the rim's lip out to the side's line. What the words of either room of the side name on it
(thorns, a hedge, trees, scree: the side's own sentences, side_compose.sentences_for()) stood nowhere before; the wall is kept, and the named
growth is laid in addition:
  top   along the rim, on the high side of the line (the hedge that stands above the gully wall);
  foot  along the canyon floor beside the wall: where the ground, going from the line into the canyon, first reaches the bed.
Pieces are pseudo sides "dress:<edge>:top" / ":foot" with the same water, way and footing passes as a lip's (side_bodies.lay_lips()).
Every function takes `sp`, the side_pieces module (no import of it here, so the two never loop).
"""
from __future__ import annotations

import random
import re

import numpy as np

from bake.shared import vocab

LETTER = vocab.letters(4)
NAMED = (       # the piece kind a named growth or scree is laid as, in the order the words are read
    ("bramble", re.compile(r"\b(?:thorns?|thorny|brambles?|briars?|thickets?|brush|bushes|shrubs?|hedges?|hedgerows?|tangled?)\b")),
    ("forest_edge", re.compile(r"\b(?:trees?|woods?|woodland|oaks?|pines?|firs?|birch\w*|elms?|willows?|yews?|beech\w*|ash trees?|saplings?)\b")),
    ("scree", re.compile(r"\b(?:scree|loose stones?|shingle|rubble|talus|fallen boulders?|boulders?|rock ?slides?|rock ?falls?)\b")),
)
FOOT_EVERY = {"bramble": 2.4, "forest_edge": 3.2, "scree": 0.9}     # units of side per foot piece
FOOT_WIDTH = {"bramble": (1.0, 1.8), "forest_edge": (1.2, 2.0), "scree": (0.5, 0.9)}
TOP_BAND = (-0.4, 2.6)      # the rim's band: from the line out onto the high side
LOOK_IN = 8.0               # how far into the canyon from the line the foot is looked for
WALL_DROP = 1.0             # the line stands at least this over the bed where a wall is
BED_WITHIN = 0.4            # the foot: the first sample this near the lowest
FOOT_OUT = (0.3, 1.0)       # a foot piece stands this far on from the foot line, onto the floor


def named_kinds(sp, world, e):
    """The piece kinds the side's own words of either room name: a tuple of the NAMED kinds, in order."""
    text = " ".join(sp.sc.sentences_for(room, side) for _rid, room, side in sp.sc.faces_of(world, e))
    return tuple(kind for kind, rx in NAMED if rx.search(text))


def walled(sp, world, e):
    """Whether the canyon walls this side: a face of the edge whose room holds the side's letter in `canyon_walls`."""
    held = world.get("canyon_walls") or {}
    return any(LETTER.get(side) in (held.get(rid) or "") for rid, _room, side in sp.sc.faces_of(world, e))


def lay_side(sp, world, e, ground, rng, kinds):
    """({"top": pieces, "foot": pieces}, (g_top, g_foot)) of one walled side, or None where it has no frame or no wall in the ground."""
    g = sp.sb.geo_of(sp, world, e, "town_wall")
    if g is None:
        return None
    us = np.arange(0.5, g.L, 0.5)
    mid = g.L / 2.0
    lows = [float(ground.at(*[np.array([c]) for c in g.xy(mid, s * 3.0)])[0]) for s in (1.0, -1.0)]
    s = 1.0 if lows[0] < lows[1] else -1.0                 # the canyon lies this way along the side's normal
    top = sp.Geo(g.key, (g.px, g.py), g.xy(g.L, 0.0), (-s * g.nx, -s * g.ny), TOP_BAND[0], TOP_BAND[1], g.course, g.lo_t, g.hi_t, g.forward)
    foot = sp.Geo(g.key, (g.px, g.py), g.xy(g.L, 0.0), (s * g.nx, s * g.ny), 0.0, LOOK_IN + 1.0, g.course, g.lo_t, g.hi_t, g.forward)
    vs = np.arange(0.0, LOOK_IN + 0.01, 0.5)
    U, V = np.meshgrid(us, vs, indexing="ij")
    X, Y = foot.xy(U, V)
    heights = ground.at(X, Y)
    bed = heights.min(axis=1)
    has_wall = (heights[:, 0] - bed) >= WALL_DROP
    reach = np.argmax(heights <= (bed + BED_WITHIN)[:, None], axis=1)
    feet = vs[reach]
    if not has_wall.any():
        return None
    out = {"top": [], "foot": []}
    for kind in kinds:
        out["top"] += sp.lay_course(top, rng, kind, 0.0, g.L, "small")
        if kind == "forest_edge":
            out["top"] += [sp.make(top, rng, "lone_tree", "small", rng.uniform(0.6, max(0.7, g.L - 0.6)), 1.0, rng.uniform(0.2, 1.6)) for _ in range(int(g.L / 6.0 + rng.random()))]
        for _ in range(max(1, int(g.L / FOOT_EVERY[kind] + rng.random()))):
            k = int(rng.randrange(len(us)))
            if not has_wall[k]:
                continue
            out["foot"].append(sp.make(foot, rng, kind, "small", float(us[k]), rng.uniform(*FOOT_WIDTH[kind]), float(feet[k]) + rng.uniform(*FOOT_OUT)))
    return out, (top, foot)


def lay(sp, world, edges, ground, index, counts, pieces, geos, by_kind, by_role):
    """Every canyon-walled closed side whose words name growth or scree gets its top and foot pieces (pseudo sides in `pieces`, `geos`)."""
    if not world.get("canyon_walls"):
        return
    for e in edges:
        if e.get("kind") not in ("closed", "void") or e.get("dir_a") not in sp.cb.SIDES or not walled(sp, world, e):
            continue
        kinds = named_kinds(sp, world, e)
        if not kinds:
            continue
        rng = random.Random(sp.seed_of(e["key"], "canyon_dress"))
        laid = lay_side(sp, world, e, ground, rng, kinds)
        if laid is None or not sp.inside_box(ground, *laid[1][0].xy(laid[1][0].L / 2.0, 0.0)):
            continue
        counts["canyon_dress_sides"] += 1
        for where, g in zip(("top", "foot"), laid[1]):
            ps = laid[0][where]
            near = sp.corridors_near(index, *sp.box_of(g))
            ps = sp.sw.nudge_dry(g, ps, ground, counts)
            ps, cleared = sp.clear_ways(ps, near, ground)
            ps, dropped = sp.stand(ground, ps)
            ps, cleared2 = sp.clear_ways(ps, near, ground)
            ps, wet = sp.sw.out_of_water(ps, ground)
            counts["cleared_for_ways"] += cleared + cleared2
            counts["canyon_dress_dropped_by_footing"] += dropped
            counts["dropped_in_water"] += wet
            counts["canyon_dress_" + where] += len(ps)
            if ps:
                key = "dress:%s:%s" % (e["key"], where)
                pieces[key], geos[key] = ps, g
                by_kind["canyon:" + where] += len(ps)
                by_role["small"] += len(ps)
