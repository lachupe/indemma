"""Pieces for the coarse bodies that no land change draws (borders design §3, §9; FEAT.67, P1.5 slice for coarse sides).

coarse_bodies.py marks every closed edge a big body closes (`coarse: kind:chain`). Ridges and escarpments become raised land; hand edges are the
hand's. The four below are drawn here, along the edge on the same footing as a fine course, in the same roles (core, hero, cover, small, filler):

  town_wall  a straight wall run on the side's line, its material read per chain from the room words (wall_material): stone (3 tall), a wooden
             palisade (the default, 2.6) or a hedge on a bank and ditch (2.2); the stone one has, a buttress tower now and then (a crossed pair of tall slabs at a corner
             picked by a hash of the corner, so two edges sharing it never double it)
  ruin       the ruined wall course (stubs, rubble heaps, T0 rubble fillers) with a taller column stump now and then
  forest     a band several units deep on the closed side: a dense edge of thicket mounds and trees at the line, brambles and deadfall behind,
             and standing trees through the depth
  marsh      a band of reed beds at the line, pool edges (reeds and tufts round them) behind, low tussocks between

Every function takes `sp`, the side_pieces module (this one holds no import of it, so the two never loop).
"""
from __future__ import annotations

import math
import random
import re

from bake.land import course_heights
from bake.coarse_plan import plan_world as pw
from bake.shared.grid import CELL_UNITS as CELL
from bake.inputs import sky as room_sky
from bake.side_pieces import gap_rule
from bake.side_pieces import walk_step

LAND = ("ridge", "escarpment")      # raised land (surface solve): the pieces are a sparse rock line only, the land closes the side (no T0 filler)
DRAWN = ("forest", "marsh", "town_wall", "ruin") + LAND
BAND_DEPTH = 6.5            # a forest or marsh band reaches this far onto the closed side
WALL_BAND = 1.0             # a built run's band: half a width each way
TOWER_ONE_IN = 3            # of the corners a wall or ruin edge starts at, one in this many carries a tower or stump
TREE_AREA = 8.0             # a forest's standing trees: one per this many square units of band behind the edge
LOG_EVERY = 14.0            # a forest's deadfall: one log per this many units of edge
UNDER_WATER = ("UNDERWATER",)     # a plate room under the ground (its sky, bake/inputs/sky.py) or under the water has no surface side to draw; the water half is room.water's, later
MAIN = {"ridge": "crag", "escarpment": "boulder_field", "forest": "forest_edge", "marsh": "reed_bed", "town_wall": "town_wall", "ruin": "ruined_wall"}
WALL_MATERIALS = ("palisade", "hedge", "stone")       # the order that breaks a tie: the user prefers wood unless stone is said
WALL_MAIN = {"stone": "town_wall", "palisade": "palisade", "hedge": "hedgerow"}     # the piece kind a material's gaps are filled with (T0)
WALL_WORDS = {
    "palisade": re.compile(r"\b(palisades?|palisaded|stockades?|stakes?|staked|(?:wooden|timber|log|wood) (?:walls?|ramparts?|fortifications?))\b"),
    "hedge": re.compile(r"\b(hedges?|hedgerows?|dikes?|dykes?|ditch(?:es)?|thorns?|thorny|thornhedges?)\b"),
    "stone": re.compile(r"\b(masonry|battlements?|crenell?ations?|crenellated|parapets?|ramparts? of stone|stone ramparts?|stonework|stone-?built|"
                        r"(?:stone|granite) walls?|walls? of (?:\w+ )?stone)\b"),
}
BARE_STONE = re.compile(r"\b(stone)\b")           # the bare word counts in the side's own sentences only
GARDEN = re.compile(r"\b(low|little|small|crumbl\w*|broken|borken|ruined|lawns?|gardens?|yards?|houses?|cottages?|courtyards?|fields?|pastures?)\b")
PALISADE_H = course_heights.height_of("palisade")   # data/course_heights.json (course.height)
HEDGE_H = 2.2


def body_of(rec):
    """The body kind a record's `coarse` id names ("forest:38.-58.0" -> "forest"), or "" when it is none this module draws."""
    if (rec or {}).get("stands_back") or (rec or {}).get("foot"):      # S4b B7: a hand ridge or a water-held band whose own fine course is laid, like a ridge that stands back; P1.8 `foot`: a slope with no face, laid as a ridge's foot
        return "ridge"
    kind = str((rec or {}).get("coarse") or "").split(":")[0]
    return kind if kind in DRAWN else ""


def sub(sp, g, lo, hi):
    """The same side with another band across it (lo, hi), the course and the position along the run kept."""
    return sp.Geo(g.key, (g.px, g.py), g.xy(g.L, 0.0), (g.nx, g.ny), lo, hi, g.course, g.lo_t, g.hi_t, g.forward)


def geo_of(sp, world, e, body):
    """The frame of a coarse edge: a built run on the side's line, a mass on the closed side (out of face a). The wander is keyed by the body id
    and the world position along the line, so neighbouring edges of a chain carry one curve."""
    a = world["rooms"].get(e["a"]) or (world.get("plates") or {}).get(e["a"])         # a town wall runs round CITY plate rooms the land does not hold
    if a is None or (room_sky.covered(room_sky.of_room(a)) or a.get("terrain") in UNDER_WATER) and not e.get("outdoors_a") or e.get("dir_a") not in pw.SIDES:
        return None         # a room under the ground or a roof draws its own walls; one the edge bake calls outdoors (S4 B4) is the land's
    p, q = pw.stretch_of(dict(world["rooms"], **{e["a"]: a}), e)
    n = pw.SIDES[e["dir_a"]]
    along = p[0] * CELL if p[0] != q[0] else p[1] * CELL
    course = sp.sc.run_course(str(e.get("coarse")), 1, BAND_DEPTH)
    if body in ("forest", "marsh") + LAND:
        lo, hi = -0.5, BAND_DEPTH
    else:
        lo, hi = -WALL_BAND, WALL_BAND
    return sp.Geo(e["key"], sp.plan_to_world(p), sp.plan_to_world(q), n, lo, hi, course, along, along + CELL, True)


def fine_geo(sp, world, e, g):
    """The frame a body's side is laid on with its own fine course (the ridge stands back, S4b B7): the body's line with a fine course's band
    (side_compose.band_depth(): 3-6 units across the line), not the body's mass BAND_DEPTH deep, whose wandering course strewed the course's mounds
    across half the cell (S4b B9: the banks' fingers round the courtyard miniature 105509). The wander stays keyed by the body id along the line."""
    d = sp.sc.band_depth(world, e)
    course = sp.sc.run_course(str(e.get("coarse")), 1, d["total"])
    return sp.Geo(g.key, (g.px, g.py), g.xy(g.L, 0.0), (g.nx, g.ny), -d["a"], d["b"] + d["beyond"], course, g.lo_t, g.hi_t, g.forward)


def corner_hit(sp, g, e):
    """Whether this edge starts (at its low corner) a tower or stump: one in TOWER_ONE_IN of the corners, by a hash of the corner itself."""
    return sp.seed_of(str(e.get("coarse")), "corner", round(g.px, 1), round(g.py, 1)) % TOWER_ONE_IN == 0


def tower(sp, g, rng, h=4.6, w=2.4):
    """Two crossed tall slabs on the side's line at u = w/2: the buttress or tower stand-in."""
    out = []
    for turn in (0.0, math.pi / 2):
        p = sp.make(g, rng, "town_wall", "hero", w / 2.0 + 0.2, w, 0.0)
        p.h, p.yaw = h, g.dir + turn
        p.ar = w / 2.0 if turn == 0.0 else 0.2
        out.append(p)
    return out


def stump(sp, g, rng):
    """A column stump: a squat block of stone on the line."""
    p = sp.make(g, rng, "ruined_wall", "hero", 0.7, 1.1, 0.0)
    p.mesh, p.h, p.r, p.wr, p.ar, p.yaw = "stone", rng.uniform(1.6, 2.2), 0.4, 0.8, 0.8, rng.uniform(0, 6.28)
    return [p]


def trees(sp, g, rng, band_lo, band_hi, per_area=TREE_AREA):
    """Standing trees through a band: one per `per_area` square units, apart by jitter on a stratified grid."""
    out = []
    n = int(round(g.L * (band_hi - band_lo) / per_area + rng.random() - 0.5))
    for _ in range(max(0, n)):
        u = rng.uniform(0.4, g.L - 0.4)
        v = rng.uniform(band_lo, band_hi)
        t = sp.make(g, rng, "lone_tree", "small", u, 1.0, v)
        t.h = rng.uniform(5.5, 9.0)
        out.append(t)
    return out


def lay_forest(sp, g, rng):
    front = sub(sp, g, g.lo, g.lo + 2.2)
    mid = sub(sp, g, g.lo + 2.2, g.lo + 4.6)
    back = sub(sp, g, g.lo + 4.6, g.hi)
    out = sp.lay_course(front, rng, "forest_edge", 0.0, g.L)
    out += sp.lay_course(mid, rng, "bramble", 0.0, g.L, "cover")
    out += trees(sp, g, rng, g.lo + 0.5, g.hi, TREE_AREA)
    for _ in range(int(g.L / LOG_EVERY + rng.random())):
        u = rng.uniform(1.5, max(1.6, g.L - 1.5))
        out.append(sp.make(g, rng, "deadfall", "small", u, rng.uniform(2.2, 3.4), rng.uniform(g.lo + 1.0, g.hi - 0.5)))
    out += sp.lay_course(back, rng, "bramble", 0.0, g.L, "small") if rng.random() < 0.5 else []
    return out


LAND_CLOSES = 0.5   # the share of a side's length where the land across its band is not walkable (T0's own test): then the land closes it


def land_closes(sp, g, ground):
    """Whether the raised land closes a ridge or escarpment side from the room: across at least LAND_CLOSES of its length the land in the band is
    not walkable (a step over walk_step.WALK_STEP, or a cut face). Where it is not (the ridge stands back: room 5345's north side has 22
    units of flat grass before the rise) nothing closes the side, and it is a fine blocker like any other: lay_course of the side's own kind
    (side_compose's `fine`, from its words, closure and terrain: a field's walls or growth, rock only where they call for it), T0."""
    import numpy as np
    us, vs = np.arange(0.25, g.L, 0.5), np.arange(g.lo, g.hi + 0.01, 0.5)
    spans = gap_rule.land_closed(ground, g.xy, us, vs) if len(vs) > 1 and len(us) > 1 else []
    return sum(b - a for a, b in spans) >= LAND_CLOSES * g.L


def face_shown(g, ground):
    """Whether the land that closes side `g` shows it (MAPEDIT.523, the coordinator's rule 2026-11-07): a cut face of the land in the side's
    band (a cliff's or a notch's face, where the lip's crags stand). A slope the land closes by its steepness alone shows nothing: the user
    saw Dead End 120445's sides as missing. Such a side gets its look from the bake instead: lay_foot() (P1.8)."""
    import numpy as np
    if ground.cuts is None:
        return False
    us, vs = np.arange(0.25, g.L, 0.5), np.arange(g.lo, g.hi + 0.01, 0.5)
    U, V = np.meshgrid(us, vs)
    X, Y = g.xy(U, V)
    return bool(np.any(ground.cut_at(X, Y)))


FOOT_STEP = 0.5          # the foot line's samples along the side and across its band (gap_rule.land_closed()'s grid)


def foot_line(sp, g, ground):
    """The foot line of a slope that closes side `g` by its steepness alone (P1.8): at each sample along the side, the v across the band where the
    land first turns unwalkable from the room (a step over walk_step.WALK_STEP between two samples FOOT_STEP apart: where the rise or the fall
    begins). Returns (us, vs); a sample with no such step takes the middle of the others (the slope stands back there, its foot carries on)."""
    import numpy as np
    us, vs = np.arange(FOOT_STEP / 2.0, g.L, FOOT_STEP), np.arange(g.lo, g.hi + 0.01, FOOT_STEP)
    U, V = np.meshgrid(us, vs, indexing="ij")
    X, Y = g.xy(U, V)
    steep = np.abs(np.diff(ground.at(X, Y), axis=1)) > walk_step.WALK_STEP
    found = steep.any(axis=1)
    feet = np.where(found, vs[np.argmax(steep, axis=1)], np.nan)
    return us, np.where(found, feet, float(np.nanmedian(feet)) if found.any() else g.lo)


FOOT_ROCK_EVERY = {"ridge": 4.5, "escarpment": 3.0}     # units of side per accent rock at the foot (an escarpment's foot is rockier)
FOOT_ROCK = {"ridge": ("crag", "rockfall"), "escarpment": ("rockfall", "boulder_field")}
FOOT_SCREE_EVERY = 1.6      # units of side per scree stone between the rocks
FOOT_ROCK_W = (1.2, 2.2)
FOOT_SCREE_W = (0.5, 0.9)
FOOT_IN = (-0.9, 0.3)        # a piece stands this far across the foot line (onto the room's side mostly, embedded where the slope starts)


def lay_foot(sp, g, rng, body, ground):
    """P1.8: a slope of raised land (a ridge's or an escarpment's) that closes the side by its steepness alone, with no cut face, gets its look from
    the bake: accent rocks along the slope's foot line (foot_line()) with scree between, so the player sees where the land closes the room (the user
    saw Dead End 120445's sides as missing, MAPEDIT.523). The land still closes the side (no filler, no gap rule); footing (T1), ways (T3, T9) and
    water are the caller's, as for any side."""
    import numpy as np
    us, feet = foot_line(sp, g, ground)

    def foot(u):
        return float(np.interp(u, us, feet))
    out = []
    for _ in range(max(1, int(g.L / FOOT_ROCK_EVERY[body] + rng.random()))):
        u = rng.uniform(0.6, max(0.7, g.L - 0.6))
        out.append(sp.make(g, rng, rng.choice(FOOT_ROCK[body]), "small", u, rng.uniform(*FOOT_ROCK_W), foot(u) + rng.uniform(*FOOT_IN)))
    for _ in range(int(g.L / FOOT_SCREE_EVERY + rng.random())):
        u = rng.uniform(0.4, max(0.5, g.L - 0.4))
        out.append(sp.make(g, rng, "scree", "small", u, rng.uniform(*FOOT_SCREE_W), foot(u) + rng.uniform(*FOOT_IN)))
    return out


LIP_WIDTH = (4.5, 9.0)     # visible width, spread: the bulk (half of it, over its distance back) reaches over the step; the footing hull is half
LIP_STEP = (0.35, 0.75)    # the next crag's middle this share of the width on: they touch or overlap into one broken rock lip, unevenly spaced
LIP_BREAK = (0.15, 0.6, 2.0)   # one step in this many breaks the lip with a short bare stretch of up to so many units (a notch of the cut face)
LIP_BACK = (0.41, 0.45)    # a crag's middle stands this share of its width behind the lip's cut line (its footing hull then clears the cut's quads)
LIP_SCALE = (0.55, 1.05)   # low and wide, each its own height (trial 7: tall upright blocks read as a row of standing stones)
LIP_SUNK = (0.3, 0.38)     # one crag in three sinks this share of its height into the crest (the rest the crag kind's own bury)


def lay_lip(sp, g, rng):
    """Crags along a ridge or cliff lip (bake/surface/ridge_lips.py) as one broken rock lip: low, wide crags touching or overlapping at uneven steps, now
    and then a short notch, some sunk deeper. A piece has a yaw only, no tilt, so each stands just behind the step with its visible bulk wider than
    its distance to the edge, reaching out over it. g: the lip as a side (u along it, v behind it, onto the crest side)."""
    out = []
    u = rng.uniform(0.0, 1.0)
    while u < g.L - 0.3:
        w = rng.uniform(*LIP_WIDTH)
        p = sp.make(g, rng, "lip_crag", "small", u, w, w * rng.uniform(*LIP_BACK), rng.uniform(*LIP_SCALE))
        if rng.random() < 1.0 / 3.0:
            p.blo = rng.uniform(*LIP_SUNK)
            p.bhi = max(p.bhi, p.blo + 0.1)
        out.append(p)
        u += w * rng.uniform(*LIP_STEP) + (rng.uniform(LIP_BREAK[1], LIP_BREAK[2]) if rng.random() < LIP_BREAK[0] else 0.0)
    return out


def lay_lips(sp, lips, ground, index, counts, pieces, geos, by_kind, by_role):
    """The lip crags of surface.json's `lips`: each lip a pseudo side "lip:<id>" (u along the step, v behind it onto the crest side), with the same water,
    way (T3, T9) and footing (T1) passes as any side; fills `pieces` and `geos` by key. T0 and the gap rules do not hold here (the cut's face closes it)."""
    for lip in lips:
        key = "lip:" + lip["id"]
        a, b, n = lip["a"], lip["b"], lip["n"]
        if math.hypot(b[0] - a[0], b[1] - a[1]) < 2.0 or not sp.inside_box(ground, (a[0] + b[0]) / 2.0, (a[1] + b[1]) / 2.0):
            continue
        g = sp.Geo(key, a, b, n, -1.0, 4.0, sp.sc.run_course(key, 1, 5.0))
        rng = random.Random(sp.seed_of(key, "pieces"))
        near = sp.corridors_near(index, min(a[0], b[0]), min(a[1], b[1]), max(a[0], b[0]), max(a[1], b[1]))
        ps = sp.sw.nudge_dry(g, lay_lip(sp, g, rng), ground, counts)
        ps, cleared = sp.clear_ways(ps, near, ground)
        ps, dropped = sp.stand(ground, ps, on_cut=True)
        ps, cleared2 = sp.clear_ways(ps, near, ground)
        ps, wet = sp.sw.out_of_water(ps, ground)
        counts["cleared_for_ways"] += cleared + cleared2
        counts["lip_dropped_by_footing"] += dropped
        counts["dropped_in_water"] += wet
        counts["lip_pieces"] += len(ps)
        if ps:
            pieces[key], geos[key] = ps, g
            by_kind["coarse:lip"] += len(ps)
            by_role["small"] += len(ps)


def lay_marsh(sp, g, rng):
    front = sub(sp, g, g.lo, g.lo + 2.4)
    pools = sub(sp, g, g.lo + 2.4, g.hi)
    out = sp.lay_course(front, rng, "reed_bed", 0.0, g.L)
    out += sp.lay_course(pools, rng, "marsh_pool", 0.0, g.L, "cover", raw=True)     # the pools behind the closing line stay open water and reeds (FIX.496b)
    for _ in range(int(g.L * (g.hi - g.lo) / 10.0)):                       # low tussocks between the pools
        u = rng.uniform(0.4, g.L - 0.4)
        p = sp.make(g, rng, "tussock", "small", u, rng.uniform(0.9, 1.4), rng.uniform(g.lo + 0.5, g.hi - 0.3))
        p.h = rng.uniform(0.25, 0.5)
        out.append(p)
    return out


def words_by_tier(sp, world, chain_edges):
    """[(tier, text)] of the words a chain's material is read from, strongest first: the side's own sentences, the descriptions of the chain's rooms,
    the zone's name (the same sources side_compose reads: sentences_for, the rooms of faces_of)."""
    side, rooms, seen, zone = [], [], set(), []
    for e in chain_edges:
        for rid, room, face in sp.sc.faces_of(world, e):
            side.append(sp.sc.sentences_for(room, face))
            if rid not in seen:
                seen.add(rid)
                rooms.append((room.get("text") or "").lower())
                zone.append(str(room.get("region") or "").lower().replace("_", " "))
    return [("sides", " ".join(side)), ("rooms", " ".join(rooms)), ("zone", " ".join(sorted(set(zone))))]


def wall_material(tiers):
    """(material, deciding word, tier) from [(tier, text)]: the first tier that has any wall word; within it the material with most hits, a tie going
    to wood, then hedge, then stone. No words at all: a wooden palisade."""
    for tier, text in tiers:
        if tier != "sides":         # a description names the town's wall, not a house's garden wall, a low fence or a ruin: those sentences do not count
            text = " ".join(t for t in re.split(r"(?<=[.!?])\s+", text) if not GARDEN.search(t))
        found = {}
        for m in WALL_MATERIALS:
            hits = [h if isinstance(h, str) else h[0] for h in WALL_WORDS[m].findall(text)]
            if m == "stone" and tier == "sides":
                hits += BARE_STONE.findall(text)
            if hits:
                found[m] = hits
        if found:
            m = max(WALL_MATERIALS, key=lambda k: (len(found.get(k, ())), -WALL_MATERIALS.index(k)))
            return m, found[m][0], tier
    return "palisade", "", "default"


def wall_materials(sp, world, edges):
    """{chain id: (material, word, tier)} for every town_wall chain: one material for the whole run."""
    chains = {}
    for e in edges:
        c = str(e.get("coarse") or "")
        if c.startswith("town_wall"):
            chains.setdefault(c, []).append(e)
    return {c: wall_material(words_by_tier(sp, world, es)) for c, es in chains.items()}


def lay_palisade(sp, g, rng, e, u0=0.0, u1=None, role="core"):
    """A straight row of vertical logs, a hair apart and overlapping, on the side's line from u0 to u1 (the whole side by default)."""
    u1 = g.L if u1 is None else u1
    out = []
    n = max(1, int(math.ceil((u1 - u0) / 0.7)))
    for i in range(n):
        p = sp.make(g, rng, "palisade", role, u0 + (i + 0.5) * (u1 - u0) / n, 0.8, 0.0, rng.uniform(0.92, 1.08))
        out.append(p)
    return out


def lay_hedge(sp, g, rng, e):
    """A dense straight hedge band with a bank and a ditch on the outside (the positive side, away from the city rooms)."""
    out = []
    n = max(1, int(math.ceil(g.L / 1.2)))
    for i in range(n):
        out.append(sp.make(g, rng, "hedgerow", "core", (i + 0.5) * g.L / n, 1.8, 0.0, HEDGE_H / 1.5))
    m = max(1, int(math.ceil(g.L / 1.4)))
    for i in range(m):
        u = (i + 0.5) * g.L / m
        out.append(sp.make(g, rng, "bank", "cover", u, 1.0, 0.35))
        out.append(sp.make(g, rng, "ditch", "cover", u, 1.4, 0.72))
    return out


def lay_wall(sp, g, rng, e, material="stone"):
    if material == "palisade":
        return lay_palisade(sp, g, rng, e)
    if material == "hedge":
        return lay_hedge(sp, g, rng, e)
    out = []
    step = 1.9
    n = max(1, int(math.ceil(g.L / step)))
    for i in range(n):
        w = g.L / n + 0.3
        out.append(sp.make(g, rng, "town_wall", "core", (i + 0.5) * g.L / n, w, 0.0))
    if corner_hit(sp, g, e):
        out += tower(sp, g, rng)
    return out


def lay_ruin(sp, g, rng, e):
    out = sp.lay_course(g, rng, "ruined_wall", 0.0, g.L)
    if corner_hit(sp, g, e):
        out += stump(sp, g, rng)
    return out


def lay(sp, g, rng, e, body, material="stone"):
    if body == "forest":
        return lay_forest(sp, g, rng)
    if body == "marsh":
        return lay_marsh(sp, g, rng)
    if body == "town_wall":
        return lay_wall(sp, g, rng, e, material)
    return lay_ruin(sp, g, rng, e)


STEP_RISE = 0.24             # a tread's slab height where its flight states no rise (a side_land.json of before the rises)
STEP_TOP = 0.39              # a tread stone stays under way_clear.CLEAR_H: it is walked on, never in the way (T3)
STEP_FOOT = 0.15             # a tread's footing radius: on a flight's slope (risers nearly every half unit) a wide foot straddles risers (T1 dropped 650 of 684, trial 5)
STEP_MODULE = 1.1            # a made tread's module about this wide: the trail-step model is 0.48 as deep as wide, so a tread of modules side by side is
                             # about half a unit deep, a tread's run on a flight (one module the flight wide was 1.6 deep, sank uphill: no stair read, trial 7)
STEP_DEPTH = 1.3314 / 2.7986  # urgent_trail_step_module's depth to its width


MODEL_SIDES = {}       # path -> {"room:dir"}, read once


def model_sides(path=None):
    """{"room:dir"} of every side a way-in model stands on (FIX.381): found.json `bake.inputs.spaces[*].portals` with look "model", the list the
    client's MapLayout.portals_from() draws the models from (openings: CaveMouth, HillDoor). The bake lays no mouth, frame or lintel there."""
    import os
    from bake.shared.common import PROJECT
    path = path or os.path.join(PROJECT, "data", "overlays", "found.json")
    if path not in MODEL_SIDES:
        try:
            from bake.inputs.spaces import found_part
            spaces = found_part(path)["bake"].get("spaces") or {}
        except (OSError, ValueError):
            spaces = {}
        MODEL_SIDES[path] = {"%s:%s" % (p.get("room"), p.get("dir")) for s in spaces.values() for p in s.get("portals") or ()
                             if p.get("look") == "model"}
    return MODEL_SIDES[path]


def entrances_of(sides, pieces, models=frozenset(), courses=frozenset()):
    """{edge key: [along, width, type, mesh, look(, along_b)]} of every entrance side_pieces framed (FEAT.67 P2.2 S2: SideDraw draws the frame, the
    client hangs only the leaf there): `along` the gap's middle from the middle of the key's first room's side in units (east along a north or south
    side, north along a west or east one), as side_compose planned it (side_compose.along_of()); `along_b` the second room's, only where it differs
    (a room wider than a cell met on part of its side, FIX.417). Every way has its row, a secret's too (FIX.793 S3); type "model" under a way-in model (the model is the frame and holds its
    own leaf: the client hangs none; `models`: a local frame's own, model_of()); `mesh` the kit's piece in a way through a kit wall
    (side_kits.door_mesh(), S3.3 C: the room hangs the leaf in it), "" for the land's frame; `look` the entrance's {frame, leaf, material,
    opening} (FEAT.217, side_frame.header_look(); the opening is the way's, side_pieces.face_walls(), FIX.922). `courses`: the keys
    of a gate of the land's course (side_miniature.course_gate(), FIX.569): its place's hut stands behind it, so the side hangs the gate, never "model"."""
    from bake.side_pieces import side_frame as fr, side_kits as sk
    out = {}
    for key in pieces:
        rec = sides.get(key) or {}
        ent = rec.get("entrance")
        if ent:           # every way, a secret's too (FIX.793 S3: no wall runs whole over a way)
            along = {f.get("room"): f["along"] for f in (ent.get("faces") or {}).values() if "along" in f}
            ka, kb = (half.split(":")[0] for half in (key.split("|") + [""])[:2])
            row = [round(float(along.get(ka, ent.get("along", 0.0))), 3), round(float(ent["width"]), 3), "model" if model_of(key, models) and key not in courses else ent["type"],
                   sk.door_mesh(rec, key), fr.header_look(ent)]
            if kb in along and abs(along[kb] - row[0]) > 1e-3:
                row.append(round(float(along[kb]), 3))        # FIX.417: room b's own `along` where its side's middle is not a's (a room wider than a cell)
            out[key] = row
    return out


def model_of(key, models=frozenset()):
    """Whether either face of the edge `key` ("room:dir|room:dir") has a way-in model on it: found.json's portals (model_sides()), or `models`, the
    faces a local frame's way-in models stand on (the edge bake's `frames[f].models`, FrameGeometry.models_of(), FEAT.67 S3.4 D1: a cave mouth
    inside an instance is the model's, not a second mouth of the bake's)."""
    return any(face in model_sides() or face in models for face in key.split("|") if face)


def under_model(key, counts, models=frozenset()):
    """Whether either face of the edge `key` has a way-in model on it (model_of()); counted as `entrance_model`."""
    hit = model_of(key, models)
    if hit:
        counts["entrance_model"] += 1
    return hit


def lips_of(folder):
    """surface.json's `lips` (bake/surface/ridge_lips.py) of a bake folder, [] when it has none."""
    import json
    import os
    path = os.path.join(folder, "surface.json")
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as handle:
        return json.load(handle).get("lips") or []


def steps_of(folder):
    """side_land.json's `flights` (bake/side_pieces/side_land.py: the flights down the high banks and the made ways' drops, and the notches cut into the stands)
    of a bake folder, [] when it has none."""
    import json
    import os
    path = os.path.join(folder, "side_land.json")
    if not os.path.exists(path):
        return []
    with open(path, encoding="utf-8") as handle:
        return json.load(handle).get("flights") or []


def off_bridges(sp, ps, bridges, counts):
    """`ps` without the pieces taller than a bridge's clear height in a bridge's way (T9; `bridges`: run()'s index of them, by cell)."""
    if not ps or not bridges:
        return ps
    xs, ys = [p.x for p in ps], [p.y for p in ps]
    ps, gone = sp.clear_ways(ps, [w for w in sp.corridors_near(bridges, min(xs), min(ys), max(xs), max(ys)) if w.get("bridge")], None)
    counts["steps_cleared_for_bridges"] += gone
    return ps


def lay_steps(sp, flights, ground, counts, pieces, geos, by_kind, by_role, bridges=None):
    """The treads of each flight (bake/side_pieces/side_land.py: a high bank's, the user's "Open it up, show steps" at 7200; a made way's high drop), the
    pseudo side "steps:<edge key>" (u down the flight from its top, v across): on a made way one dressed slab a tread across the way, even and
    square to it, of modules side by side about a tread's run deep (STEP_MODULE); on a wild bank (Q1: no built steps out in the wild) two or three broad flat rough stones, uneven in size, turn and place, big
    enough to read as steps from the camera (the user, 2026-11-06). Stood on the final land (T1), out of the water, never taller than STEP_TOP so
    they are walked on, not in the way (T3)."""
    for f in flights:
        key = "steps:" + f["key"]
        if f.get("notch"):
            continue          # the cut in the land is the notch: no piece (a bank-notched-lip at the stand's top floated over the way, trial 8)
        if not f.get("treads"):
            continue
        rises = f.get("rises") or [STEP_RISE] * len(f["treads"])
        a = (f["x"], f["y"])
        length = f["treads"][-1] + 1.0
        b = (a[0] + f["dx"] * length, a[1] + f["dy"] * length)
        half = f["width"] / 2.0
        g = sp.Geo(key, a, b, (-f["dy"], f["dx"]), -half, half, sp.sc.run_course(key, 1, f["width"]))
        rng = random.Random(sp.seed_of(key, "pieces"))
        ps = []
        n = max(2, round(f["width"] / STEP_MODULE))
        wm = f["width"] / n
        for u, rise in zip(f["treads"], rises + [STEP_RISE] * len(f["treads"])):
            if f["made"]:                                                # trail-step modules side by side, the flight's whole width, as high as its rise
                for q in range(n):
                    ps.append(sp.Piece(g, "step", "small", u, -half + (q + 0.5) * wm, STEP_FOOT, wm / 2, min(STEP_TOP, max(0.2, rise)), g.dir + math.pi / 2,
                                       sp.tint(0x8f8a80, rng, 8), 0.3, 0.7, "steps", wr=wm / 2))
            else:
                n = rng.randint(2, 3)
                for q in range(n):
                    w = rng.uniform(1.3, 2.0) * (2.0 / n) ** 0.5
                    v = -half + (q + 0.5) * 2 * half / n + rng.uniform(-0.2, 0.2)
                    ps.append(sp.Piece(g, "stone", "small", u + rng.uniform(-0.12, 0.12), max(-half + w / 2, min(half - w / 2, v)), STEP_FOOT, w / 2,
                                       rng.uniform(0.24, 0.33), rng.uniform(0, 2 * math.pi), sp.tint(0x857f74, rng), 0.3, 0.7, "steps", wr=w / 2))
        ps, dropped = sp.stand(ground, ps)
        ps, wet = sp.sw.out_of_water(ps, ground)
        ps = off_bridges(sp, ps, bridges, counts)
        tall = [p for p in ps if p.h > STEP_TOP]
        ps = [p for p in ps if p.h <= STEP_TOP]
        counts["steps_dropped_by_footing"] += dropped
        counts["dropped_in_water"] += wet
        counts["steps_too_tall"] += len(tall)
        counts["step_pieces"] += len(ps)
        if ps:
            pieces[key], geos[key] = ps, g
            by_kind["steps"] += len(ps)
            by_role["small"] += len(ps)
