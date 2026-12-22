"""How high a closed side's pieces stand (FIX.375): a side without an exit reads closed only where what closes it tops out at eye height
(gap_rule.CLOSE_H) over the higher of its own foot and the room's floor. The one place that makes a course as tall as the rule asks, after it stands.

A piece whose foot lies in a dip under the floor rises by the dip as well, at most FALL; where the land along the line mostly falls further than
that, the side is a drop (FIX.1350) and the course is measured from its own foot. Openings keep their width: nothing here widens or moves a piece."""
import random

import numpy as np

from bake.side_pieces import gap_rule, way_clear

FALL = 1.5
STOUT = 1.0
OVER = {True: (0.02, 0.07), False: (0.05, 0.45)}
HERO_SHARE = 0.17
ROLES = ("core", "hero", "cover", "filler", "enclosure", "join")


def floor_of(world, e):
    """The higher floor of the rooms edge `e` parts, None where neither has one."""
    rooms = world.get("rooms") or {}
    floors = [(rooms.get(str((e or {}).get(k))) or {}).get("floor") for k in ("a", "b")]
    return max((float(f) for f in floors if f is not None), default=None)


def stout(sp, p, k=1.0):
    """Whether piece `p` is broad enough to stand eye high: a wall's or a fence's length, or a body STOUT across. A pebble is not stretched to a post."""
    return p.role == "filler" or p.mesh in sp.LONG_MESHES + ("log", "post", "block") or 2.0 * p.wr >= STOUT * k


def bases(g, ps, ground, floor):
    """What each piece's top is measured from: the higher of the ground at its foot and `floor`, the floor left out where the side falls away."""
    foot = np.asarray(ground.at(np.array([p.x for p in ps]), np.array([p.y for p in ps])), float)
    if floor is None:
        return foot, foot
    us = np.arange(0.25, g.L, 0.5)
    at = [g.xy(u, g.centre(u)) for u in us]
    line = np.asarray(ground.at(np.array([a[0] for a in at]), np.array([a[1] for a in at])), float)
    if not len(line) or float(np.median(floor - line)) > FALL:
        return foot, foot
    return foot, foot + np.clip(floor - foot, 0.0, FALL)


def raised(sp, g, ps, ground, floor=None, k=1.0):
    """The standing pieces `ps` of side `g`, each that closes the side made tall enough to close it at eye height, never lower than it was."""
    up = [p for p in ps if p.lift <= 0 and p.mesh not in sp.sparse.MESHES and not (p.mesh == "block" and p.cap <= 0) and p.h > way_clear.CLEAR_H * k
          and (p.role in ROLES and stout(sp, p, k) or p.role in ROLES + ("small",) and sp.closes(p, k))]
    if not up or g.floor is not None:
        return ps
    feet, base = bases(g, up, ground, floor)
    for p, foot, b in zip(up, feet, base):
        lo, hi = OVER[p.kind in sp.STRAIGHT_KINDS]
        top = float(b) + (gap_rule.CLOSE_H + random.Random("%s:%.2f:%.2f" % (g.key, p.u, p.v)).uniform(lo, hi)) * k
        if p.z + p.h + p.cap >= top:
            continue
        if p.mesh == "block":
            p.cap = top - p.z - p.h
            continue
        if p.role == "hero":
            p.z = min(p.z, round(float(foot) - HERO_SHARE * (top - float(foot)) / (1.0 - HERO_SHARE), 2))
        p.h = top - p.z
    return ps
