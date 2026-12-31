"""The landform field (FEAT.226): the bake's one reader of land_compile's objects (bake/surface/land_compile.py writes
data/world/landform_groups.json and room_land.json; bake/shared/manifest.py lists both as inputs, so bake/needs.py sees them change).

The user's rule 1 (2026-11-12): the land's shape follows passability; height is only a means. Per hill (one body of connected hill
rooms, land_compile's `hill` object):
  - a closed side from a member to different land (room_land.json edge `face`) is an ABRUPT face: the member stands at least
    FACE_LEAST over the room across, high enough to read impassable on its own, even on a small hill (a face to another hill's
    member lifts neither: two hills never chase each other up);
  - an exit (edge `walk`) stays walkable: the clamps of the solve (water_rules.step_limit) hold it to its step, the member held, so
    the room outside climbs to the hill, never the hill sinking to it;
  - smooth inside the body: the lift never makes a step between two members that walk to each other (or share a smooth side)
    steeper than the solve had it or than STEP_MAX, whichever is more (raised, never lowered: nothing inside a hill becomes a face,
    and a hill lying along a long slope keeps its slope: the face's lift fades inward, it never levels the body into a plateau);
  - at most FACE_LIFT_MOST: where the terrain map puts the land across far over the hill (the words and the map disagree), the
    hill is lifted two storeys and no more; the face stays short and is counted (faces_beyond), never a tower;
  - one hilltop, no step: touching summit rooms joined by a walk stay level unless the reading gives a grade.

    from bake.land import landform_field as lf
    land = lf.load(dir)                  # Land(hills, rows) from the folder land_compile wrote them into
    lf.hill_rooms(land)                  # {room id (str)} of every hill member
    lf.side_forms(land)                  # {room id: "crown" | "flank"} (side_compose's landform kinds)
    lf.hill_lifts(height, land, members=ids, skip=channel)   # {room id: lift >= 0} by the rules above
    lf.faces_beyond(height, land, members=ids)               # [(member, room across, lift asked)] over FACE_LIFT_MOST
    lf.stand_faces(height, land, ids, skip, clamp)        # room_heights(): lift, clamp, lift again until the faces stand
    lf.face_rows(faces, height)          # the story's solve's inequalities that keep the standing faces standing
    lf.face_pairs(land)                  # [(member, room across)] of every hill face (room_planes holds them a face at the side)
    lf.edge(land, rid, letter)           # the room_land.json edge entry of a side, or None
    lf.STEP_MAX, lf.FACE_LEAST

The canyons (FEAT.227 round R1; storage-notes canyons/canyon-design-2026-11-12.md section 2), the mirror of the hills: a canyon body
(land_compile's `trench` object, tools/land_trench.py) goes DOWN into the land, the plain round it stays put:
  - on every walled side of a member (a closed side to different land, or a free side with no room across) the member stands at least
    its `depth` under the rim: the room across, or on a free side the member's own floor before the sink (the land there);
  - smooth inside the body: no step between two members that walk to each other steeper than the solve had it or than STEP_MAX
    (lowered, never raised: the sink runs along the chain);
  - the canyon wins over a walk out (the user, 2026-11-12): the clamps hold the room OUTSIDE (canyon_clamps()), so the plain never
    follows the bed down, and a walled member too: it keeps its depth and the exit is a notch or steps cut in the wall (canyon_steps(),
    counted); a member with no wall ramps up to the exit; a step into a fall cell (a deathtrap) is no walk and takes no clamp;
  - its floor slopes the way its words say (slope_rises(): an exit's word, fall, flow or climb between two members): each member's own
    depth under its rim never turns the line against them (115325 "slopes up to the north and down to the south");
  - never under the water beside it (`least`: the solve's water rooms beside the member), at most CANYON_SINK_MOST x its depth
    (counted: canyons_beyond); a river member of the channel takes no sink (the water is the bed, cut after the sink);
  - a deck spans its member (the body's `spans`, a deck over the member's cell): the member stands at least settle.BRIDGE_CLEARANCE
    under the deck (where the solve stands it, else under its banks, where the settle stands it); the deck never moves for it;
  - a crossing (the member row's `crossing`, land_trench.crossings(): a walked path comes in and leaves again) of a body with a wall goes
    down some, not by the canyon's depth (the user, ADR 0451: "drop the height by some, but not awfully much"; "It shouldn't be the
    deepest room of the canyon for sure"): CROSSING_DIP under its lowest way, never so far that a walk of it within its limit passes it,
    never under the lowest other member, as that one ramps down from the crossings, nor the water beside it;
    no wall, join or slope word sinks it further, a deck over it does. The canyon's other members ramp down from it. The body's other
    rooms stay as deep as their words;
  - no walk within its limit before the sink stands over it after, but a walk out of a walled member that is no crossing
    (walks_broken(), the bake's check canyon_walks).
    lf.canyon_rooms(land)                # {room id: (body index, member row)} of every canyon member (fall cells included)
    lf.canyon_inputs(land)               # the surface's {"canyon_members", "canyon_gorges"}
    lf.canyon_sinks(height, land, members=ids, skip=channel, solved=solved, least=least)    # {room id: sink >= 0}
    lf.sink_canyons(height, land, ids, skip, clamp, least)   # room_heights(): sink, clamp (the outside held), sink again
    lf.crossings(land)                   # {room id: [its ways]} of the crossings that dip
    lf.canyon_rim(across, bed, depth, crossing)   # the level a wall stands to (canyon_planes draws it, closed_sides reads it)
    lf.canyon_pairs(land, members)       # [(rim, member, depth)] of the walled sides to a room across (the story's rows)
    lf.canyon_rows(pairs, height)        # the story's inequalities keeping each standing canyon wall standing
    lf.canyons_short(height, land, members)   # [(rim | None, member, asked, got)] of walls standing less than their depth
    lf.room_canyons(...), lf.canyon_census(...)   # room_heights()'s call and its report `canyons`
"""
import gzip
import hashlib
import json
import os
from typing import NamedTuple

import numpy as np

from bake.shared import dry_ground, solver
from bake.shared.common import PROJECT
from bake.shared.grid import STEEP_MIN, STEP_MAX

WORLD = os.path.join(PROJECT, "data", "world")
GROUPS = "landform_groups.json"
ROOMS = "room_land.json.gz"
# A closed side between a hill and different land stands at least a storey (grid.STEEP_MIN, bake.json heights.rough_step_max): twice
# a walked step, head-high and over, so it reads closed with no wall on it.
FACE_LEAST = STEEP_MIN
SUMMIT_MIN = 0.5
# The most a face lifts its member: two storeys. Beyond, the land across stands far over the hill on the terrain map (a disagreement of
# the words and the map, the 2026-11-11 preview: 71 of 1,206 faces asked 10-49 m, towers); counted, left for the words-vs-map pass.
FACE_LIFT_MOST = 2 * STEEP_MIN
ROUNDS = 50                 # hill_lifts' sweeps at most (each only raises; a body settles in a few)
FACE_ROUNDS = 6             # stand_faces(): the hills lifted again over the clamped land, at most (most faces stand after one)
FACE_WEIGHT = 0.03          # face_rows(): a standing face's weight in the story's solve, under a walked step's 0.3 (the exits win)
FACE_TOLERANCE = 0.05       # a face within this of FACE_LEAST stands (faces_short(), face_rows())
TOP_ROLES = ("summit",)


CANYON_SINK_MOST = 2.0      # a member sinks at most twice its depth under the solve (the words and the terrain map disagree: counted)
CANYON_TOLERANCE = 0.05     # a wall within this of its depth stands
CROSSING_DIP = 1.0
WALK_TOLERANCE = 0.01
SLOPE_LEAST = 0.5           # units a canyon member its words say stands lower than the next along the line sinks under it at least


class Land(NamedTuple):
    hills: list             # [{"members": [str], "summits": [str], "ridge": [str], "flanks": [...]}]
    rows: dict              # {room id (str): room_land.json row}
    canyons: list = []      # [{"members": [str], "floors": [str], "rooms": {str: member row}, ...}] (tools/land_trench.py)
    crests: list = []       # [{"line": [str], "rooms": {str: crest row}, ...}] (tools/land_crest.py; bake/planes/crest_planes.py lays them)
    saddles: list = []      # [{"top", "crossing" (str), "members" (the chain's room ids), "seat", "up", "down"}] (tools/land_crest.py saddles())
    perches: dict | None = None
    dry: dict | None = None


def _ids(xs):
    return [str(x) for x in xs]


def from_docs(groups, rooms):
    """A Land from the two parsed documents (the tests build them by hand)."""
    hills = [dict(h, members=_ids(h.get("members", ())), summits=_ids(h.get("summits", ())), ridge=_ids(h.get("ridge", ())))
             for h in (groups or {}).get("hill") or ()]
    canyons = [dict(t, members=_ids(t.get("members", ())), floors=_ids(t.get("floors", ())), rims=_ids(t.get("rims", ())),
                    spans={str(d): _ids(v) for d, v in (t.get("spans") or {}).items()},
                    banks={str(d): _ids(v) for d, v in (t.get("banks") or {}).items()}, below=_ids(t.get("below", ())))
               for t in (groups or {}).get("trench") or ()]
    crests = [dict(c, line=_ids(c.get("line", ())), rooms={str(k): v for k, v in (c.get("rooms") or {}).items()})
              for c in (groups or {}).get("crest") or () if c.get("line")]
    saddles = [dict(s, top=str(s["top"]), crossing=str(s["crossing"])) for s in (groups or {}).get("saddle") or ()]
    perches = {str(k): v for k, v in ((groups or {}).get("perch") or {}).items()}
    return Land(hills, {str(k): v for k, v in ((rooms or {}).get("rooms") or {}).items()}, canyons, crests, saddles, perches,
                (groups or {}).get(dry_ground.RECORD) or {})


def load(world_dir):
    """The compiled objects of `world_dir` (land_compile writes them); a missing file is an error."""
    docs = []
    for name in (GROUPS, ROOMS):
        with (gzip.open if name.endswith(".gz") else open)(os.path.join(world_dir, name), "rt", encoding="utf-8") as handle:
            docs.append(json.load(handle))
    return from_docs(*docs)


def sums(world_dir):
    """{file: the sha256 of its unpacked text} of the compiled objects of `world_dir`."""
    made = {}
    for name in (GROUPS, ROOMS):
        with (gzip.open if name.endswith(".gz") else open)(os.path.join(world_dir, name), "rb") as handle:
            made[name] = hashlib.sha256(handle.read()).hexdigest()
    return made


def hill_rooms(land):
    return {i for h in land.hills for i in h["members"]}


def hill_and_dry(world_dir):
    land = load(world_dir)
    return hill_rooms(land), land.dry or {}


def side_forms(land):
    """{room id: "crown" (a summit or the ridge line) | "flank" (any other member)}."""
    out = {}
    for h in land.hills:
        crown = set(h["summits"]) | set(h["ridge"])
        for i in h["members"]:
            out[i] = "crown" if i in crown else "flank"
    return out


def edge(land, rid, letter):
    return ((land.rows.get(str(rid)) or {}).get("edges") or {}).get(letter)


def _targets(e):
    if e.get("edge") == "walk":
        return _ids(e.get("to") or ())
    return _ids([e["nb"]]) if e.get("nb") is not None else []


def summit_rims(land, known, uphill=None):
    uphill = uphill or {}
    return {i: {j for j, relation in land.rows.get(i, {}).get("summit_sides", {}).items()
                if relation == "below" and j in known and j not in uphill.get(i, ())}
            for hill in land.hills for i in hill["summits"] if i in known}


def summit_measure(height, top, rim):
    row = {"minimum": SUMMIT_MIN, "met": False}
    if rim:
        across = max(rim, key=lambda i: (height[i], i))
        got = height[top] - height[across]
        row.update(across=across, got=round(got, 6), met=got >= SUMMIT_MIN - 1e-9)
        if not row["met"]:
            row["short_by"] = round(SUMMIT_MIN - got, 6)
    return row


def summit_results(height, rims, before, skip):
    results = {}
    for top, rim in rims.items():
        row = summit_measure(height, top, rim)
        if not rim:
            row["why"] = "no surrounding room in solve"
        elif not row["met"]:
            needed = height[row["across"]] + SUMMIT_MIN - before[top]
            if top in skip:
                row["why"] = "held"
            elif needed > FACE_LIFT_MOST + 1e-9:
                row.update(why="capped", beyond_cap=round(needed - FACE_LIFT_MOST, 6))
            else:
                row["why"] = "adjusted after lift"
        results[top] = row
    return results


def level_pairs(land, members):
    return sorted({tuple(sorted((a, b))) for a in members
                   for b, relation in land.rows.get(a, {}).get("summit_sides", {}).items()
                   if relation == "level" and b in members})


def level_summits(land, tops):
    said = lambda i: [b for b, relation in (land.rows.get(i) or {}).get("summit_sides", {}).items() if relation == "level"]
    level = {i for i in tops if i in land.rows and any(b in land.rows for b in said(i))}
    return level | {b for a in land.rows for b in said(a) if b in tops and b in land.rows}


def standing_summits(land, rims, results, before, skip):
    joined = level_summits(land, rims)
    lower = {j for rim in rims.values() for j in rim}
    return {i: (sorted(rim), before[i] + FACE_LIFT_MOST) for i, rim in rims.items()
            if rim and i not in skip and i not in lower and i not in joined and results[i]["met"]}


def summit_floors(land, rooms):
    height = {i: row["floor"] for i, row in rooms.items() if row.get("core") and row.get("floor") is not None}
    uphill = {i: row["summit_solve"]["uphill"] for i, row in rooms.items()
              if (row.get("summit_solve") or {}).get("uphill")}
    rims = summit_rims(land, set(height), uphill)
    results = {}
    for top in sorted({i for hill in land.hills for i in hill["summits"]}):
        if top not in height:
            results[top] = {"met": False, "why": "no ground floor"}
            continue
        row = summit_measure(height, top, rims[top])
        solved = rooms[top].get("summit_solve")
        if not rims[top]:
            perch = (land.perches or {}).get(top, {})
            kind = perch.get("kind")
            row["why"] = {"crown": "tree crown", "deck": "down exit only"}.get(kind, "no surrounding ground")
            if perch:
                parent = str(perch["parent"])
                row["parent"] = parent
                if parent in height:
                    row["floor_gap"] = round(height[top] - height[parent], 6)
        elif not row["met"]:
            if not solved:
                row["why"] = "no solve record"
            elif solved["met"]:
                row["why"] = "short after solve"
            elif solved.get("across") != row["across"]:
                row["why"] = "different limiting room"
            else:
                row["why"] = solved["why"]
        if solved:
            row["solve"] = solved
        results[top] = row
    return results


def hill_lifts(height, land, members=None, skip=(), step_max=STEP_MAX, face_least=FACE_LEAST, lift_most=FACE_LIFT_MOST, solved=None, rims=None):
    """{room id: lift >= 0} that makes every hill follow the rules of the module text over `height` ({room id: height}). `members`: the
    rooms the solve stands (others are neither lifted nor read); `skip`: rooms that take no lift (the river channel). `solved`: the
    solve before any lift (default `height`), which FACE_LIFT_MOST and the inner steps are measured from: room_heights() calls this
    again on the clamped heights (a walk pulled the foot of a face up), and a hill rises at most two storeys over the solve in all."""
    known = set(height) if members is None else set(members) & set(height)
    skip = set(skip)
    solved = height if solved is None else solved
    h = {i: height[i] for i in known}
    if rims is None:
        rims = summit_rims(land, known)
    comparisons = [(top, rim) for top, rim in rims.items() if rim and top not in skip]
    bodies, faces_of = [], {}
    for i, j in face_pairs(land, known):
        faces_of.setdefault(i, []).append(j)
    for hill in land.hills:
        body = [i for i in hill["members"] if i in known and i not in skip]
        if not body:
            continue
        inside = set(body)
        faces, joins = [], []
        for i in body:
            faces.extend((i, j) for j in faces_of.get(i, ()) if j in known)
            for e in ((land.rows.get(i) or {}).get("edges") or {}).values():
                if e.get("edge") in ("walk", "smooth"):
                    joins.extend((i, j) for j in _targets(e) if j in inside and j != i)
        top_pairs = level_pairs(land, inside)
        bodies.append((faces, joins, top_pairs))
    for _ in range(ROUNDS):
        moved = False
        for top, rim in comparisons:
            target = min(max(h[i] for i in rim) + SUMMIT_MIN, solved.get(top, height[top]) + lift_most)
            if h[top] < target - 1e-9:
                h[top], moved = target, True
        for faces, joins, top_pairs in bodies:
            for i, j in faces:                       # the face: the member a storey over the different land across
                need = min(height[j] + face_least, solved.get(i, height[i]) + lift_most)
                if h[i] < need - 1e-9:
                    h[i], moved = need, True
            for a, b in joins:                       # smooth inside: no step steeper than the solve's or than STEP_MAX
                need = h[b] - max(step_max, solved.get(b, height[b]) - solved.get(a, height[a]))
                if h[a] < need - 1e-9:
                    h[a], moved = need, True
            for a, b in top_pairs:
                if h[a] > h[b]:
                    a, b = b, a
                need = min(h[b], solved.get(a, height[a]) + lift_most)
                if h[a] < need - 1e-9:
                    h[a], moved = need, True
        if not moved:
            break
    return {i: h[i] - height[i] for i in h if h[i] - height[i] > 1e-9}


def stand_faces(height, land, members, skip, clamp, rounds=FACE_ROUNDS, rims=None):
    """The hills lifted over `height` (in place) and held by the solve's clamps, `clamp(lifts)` (which holds the lifted rooms, then clamps
    the walks to their limits): the foot of a face climbs with the clamps where the room across walks up to the hill elsewhere (488 under
    489 Limestone Hills, its walk to 487), so the hills are lifted again over the land the clamps left, and clamped again, until every
    face stands or its hill stands FACE_LIFT_MOST over `height` as it came (counted: faces_short)."""
    solved = dict(height)
    for k in range(rounds + 1):
        more = hill_lifts(height, land, members=members, skip=skip, solved=solved, rims=rims)
        if k and not more:
            return
        for i, amount in more.items():
            height[i] += amount
        clamp(more)


def face_rows(faces, height, weight=FACE_WEIGHT, tolerance=FACE_TOLERANCE):
    """The story's solve's inequalities (upper, lower, need, weight) that keep each face of `faces` ((member, room across), face_pairs())
    standing that stands in `height`: its springs pulled 489's feet up 0.3 and 0.6. A face already short is not pulled there."""
    return [(i, j, FACE_LEAST, weight) for i, j in faces or () if i in height and j in height and solver.stands(height[i] - height[j], FACE_LEAST - tolerance)]


def hill_boundaries(land, members=None):
    """Different land across a closed hill side, excluding horizontal exits in either direction."""
    every = hill_rooms(land)
    for i in sorted(every if members is None else every.intersection(members)):
        edges = land.rows.get(i, {}).get("edges") or {}
        for e in edges.values():
            if e.get("edge") != "face":
                continue
            for j in _targets(e):
                if j in every:
                    continue
                across = land.rows.get(j, {}).get("edges") or {}
                if any(side.get("edge") == "walk" and target in _targets(side)
                       for sides, target in ((edges, j), (across, i)) for side in sides.values()):
                    continue
                yield i, j, e.get("hill_exclusion", "")


def face_pairs(land, members=None):
    """Hill boundaries eligible for lift, a steep profile and cliff material."""
    return sorted({(i, j) for i, j, excluded in hill_boundaries(land, members) if not excluded})


def side_toward(land, i, j):
    """The letter of the closed side of room `i` that room `j` lies across (a pair of face_pairs())."""
    return next(letter for letter, e in land.rows[str(i)]["edges"].items() if e.get("edge") == "face" and str(j) in _targets(e))


def faces_beyond(height, land, members=None, face_least=FACE_LEAST, lift_most=FACE_LIFT_MOST):
    """[(member, room across, lift asked)] of every hill face that would need more than `lift_most` over `height` (the solve before the
    lifts): where the terrain map stands the land across far over the hill. hill_lifts() lifts these `lift_most` only."""
    known = set(height) if members is None else set(members) & set(height)
    asked = [(i, j, round(height[j] + face_least - height[i], 2)) for i, j in face_pairs(land, known) if j in known]
    return [a for a in asked if a[2] > lift_most + 1e-9]


def faces_short(height, land, members=None, face_least=FACE_LEAST, tolerance=FACE_TOLERANCE):
    """[(member, room across, step)] of every hill face standing less than `face_least` over the room across in `height` (the solve's
    report after the clamps: a walk elsewhere may pull a held face's foot up)."""
    known = set(height) if members is None else set(members) & set(height)
    return [(i, j, round(height[i] - height[j], 2)) for i, j in face_pairs(land, known)
            if j in known and height[i] - height[j] < face_least - tolerance]


# ------------------------------------------------------------------------------------------------------------------ the canyons
class _Every:
    """Every room (canyon_pairs() over the whole land)."""
    def __contains__(self, _):
        return True


def canyon_rooms(land):
    """{room id: (body index, member row)} of every canyon member, the fall cells included."""
    return {i: (n, (t.get("rooms") or {}).get(i) or {}) for n, t in enumerate(land.canyons) for i in t["members"]}


def fall_cells(land):
    return {i for t in land.canyons for i in t["floors"]}


def _walled(row):
    return float((row or {}).get("depth") or 0.0) > 0 and "wall" in ((row or {}).get("walls") or {}).values()


def crossings(land):
    return {i: _ids(row["crossing"]) for t in land.canyons if any(map(_walled, (t.get("rooms") or {}).values()))
            for i, row in (t.get("rooms") or {}).items() if row.get("crossing")}


def canyon_rim(across, bed, depth, crossing):
    if across is None:
        return bed + depth
    return np.maximum(across, bed + np.minimum(depth, STEEP_MIN)) if crossing else across


def canyon_inputs(land):
    """The surface's inputs of the canyons (world_bake.py; FEAT.227 R2): `canyon_members` (their water a canyon's, their fall cells
    among them) and `canyon_gorges` (the memberless bodies under a deck: bake/surface/canyon_gorge.py places them)."""
    return {"canyon_members": sorted(canyon_rooms(land), key=int),
            "canyon_gorges": [{"gorge": t["gorge"]} for t in land.canyons if t.get("gorge")]}


def _across(land, i, letter):
    """The room across a member's closed side (room_land.json's `nb`), or None for a free side."""
    e = edge(land, i, letter) or {}
    return str(e["nb"]) if e.get("nb") is not None else None


def _canyon_rules(land, known, skip):
    """Per body: (walls [(member, room across | None, depth)], joins [(a, b)] between members that walk to each other or share a side,
    decks [(rooms, member)]: a deck over a member (the body's `spans`) clears it by settle.BRIDGE_CLEARANCE, the deck standing at its
    own height where the solve stands it, else at its banks' (the body's `banks`: the settle stands a deck at its banks)."""
    out = []
    for t in land.canyons:
        inside = set(t["members"])
        walls, joins = [], []
        decks = []
        for d, under in sorted((t.get("spans") or {}).items()):
            at = [d] if d in known else [b for b in (t.get("banks") or {}).get(d) or () if b in known]
            decks += [(at, i) for i in under if at and i in known and i not in skip]
        for i in t["members"]:
            if i not in known or i in skip:
                continue
            row = (t.get("rooms") or {}).get(i) or {}
            depth = float(row.get("depth") or 0.0)
            for letter, kind in sorted((row.get("walls") or {}).items()):
                if kind == "wall" and depth > 0:
                    j = _across(land, i, letter)
                    if j is None or j not in inside:
                        walls.append((i, j if j in known else None, depth))
            for e in ((land.rows.get(i) or {}).get("edges") or {}).values():
                for j in _targets(e):
                    if j in inside and j in known and j != i and j not in skip and e.get("edge") in ("walk", "smooth"):
                        joins.append((i, j))
        out.append((walls, joins, decks))
    return out


def _kept_walks(land, limits, ways, solved):
    inside, falls = canyon_rooms(land), fall_cells(land)
    out = {}
    for a, b, limit in limits:
        if a in falls or b in falls or a not in solved or b not in solved:
            continue
        gap = abs(solved[a] - solved[b])
        if gap > limit + WALK_TOLERANCE:
            continue
        for i, j in ((a, b), (b, a)):
            if i in ways and (j in ways or j not in inside):
                out.setdefault(i, []).append((j, max(limit, gap)))
    return out


def _ramp_steps(land, limits, ways, skip):
    inside, falls = canyon_rooms(land), fall_cells(land)
    bodies = {inside[i][0] for i in ways}
    return [(i, j, limit) for a, b, limit in limits if a in inside and b in inside and inside[a][0] in bodies and not {a, b} & falls
            for i, j in ((a, b), (b, a)) if j not in ways and j not in skip]


def _ramped(h, ways, steps):
    low = {i: h[i] for i in ways}
    moved = True
    while moved:
        moved = False
        for i, j, limit in steps:
            if i in low and low[i] - limit > low.get(j, -1e9) + 1e-9:
                low[j], moved = low[i] - limit, True
    return low


def canyon_sinks(height, land, members=None, skip=(), step_max=STEP_MAX, sink_most=CANYON_SINK_MOST, solved=None, least=None, rises=(),
                 limits=()):
    """{room id: sink >= 0} that makes every canyon follow the rules of the module text over `height` ({room id: height}). `members`:
    the rooms the solve stands; `skip`: rooms that take no sink (the river channel); `solved`: the solve before any sink (the free
    sides' land and CANYON_SINK_MOST are measured from it); `least` {room: lowest height} (the water beside a member). A deck over a
    member (the body's `spans`) stands at least settle.BRIDGE_CLEARANCE over it: the member sinks under it, the deck stays. `rises`
    [(lower, upper)]: the exits whose words or flags say which end stands higher (the solve's wanted steps, slope_rises()): between two
    members joined along the line the lower sinks to at least SLOPE_LEAST under the upper (each member's own depth under its rim must
    never turn the canyon's floor against its words: 115325 "slopes up to the north and down to the south").
    `limits` [(a, b, limit)]: the solve's walks, which a crossing's dip keeps."""
    from bake.land.settle import BRIDGE_CLEARANCE
    known = set(height) if members is None else set(members) & set(height)
    skip = set(skip)
    solved = height if solved is None else solved
    least = least or {}
    h = {i: height[i] for i in known}
    rules = _canyon_rules(land, known, skip)
    along = {frozenset(p) for _walls, joins, _decks in rules for p in joins}
    rises = [(lo, hi) for lo, hi in rises if frozenset((lo, hi)) in along and lo not in skip]
    rises = [(lo, hi) for lo, hi in rises if (hi, lo) not in set(rises)]
    ways = {i: [j for j in js if j in height] for i, js in crossings(land).items() if i in known and i not in skip}
    rises = [(lo, hi) for lo, hi in rises if lo not in ways or hi in ways]
    walks = _kept_walks(land, limits, ways, solved) if ways else {}
    ramp_steps = _ramp_steps(land, limits, ways, skip) if ways else []
    ramps = {}
    others = {i: [m for m in t["members"] if m in known and m not in ways] for t in land.canyons for i in t["members"] if i in ways}

    def lowest(i):
        low = least.get(i, -1e9)
        if i not in ways:
            return low
        return max([low, min((max(h[m], ramps.get(m, -1e9)) for m in others[i]), default=-1e9)] + [h.get(j, height[j]) - limit for j, limit in walks.get(i, ())])

    for _ in range(ROUNDS):
        moved, ramps = False, _ramped(h, ways, ramp_steps)
        for walls, joins, decks in rules:
            for at, i in decks:
                need = max(min(height[d] for d in at) - BRIDGE_CLEARANCE, least.get(i, -1e9))
                if h[i] > need + 1e-9:
                    h[i], moved = need, True
            for i, j, depth in walls:
                if i in ways:
                    continue
                rim = height[j] if j is not None else solved.get(i, height[i])
                need = max(rim - depth, solved.get(i, height[i]) - sink_most * depth, lowest(i))
                if h[i] > need + 1e-9:
                    h[i], moved = need, True
            for a, b in joins:
                if a in ways and b not in ways:
                    continue
                need = max(h[b] + max(step_max, solved.get(a, height[a]) - solved.get(b, height[b])), lowest(a))
                if h[a] > need + 1e-9:
                    h[a], moved = need, True
        for i, outside in ways.items():
            need = max(min((height[j] for j in outside), default=h[i]) - CROSSING_DIP, lowest(i))
            if outside and h[i] > need + 1e-9:
                h[i], moved = need, True
        for lo, hi in rises:
            need = max(h[hi] - SLOPE_LEAST, lowest(lo))
            if h[lo] > need + 1e-9:
                h[lo], moved = need, True
        if not moved:
            break
    return {i: height[i] - h[i] for i in h if height[i] - h[i] > 1e-9}


def slope_rises(neighbours, inside):
    """[(lower, upper)] of every exit between two canyon members (`inside`) whose wanted step in the solve (`neighbours` {room: [(room,
    target, weight)]}: the other stands `target` over the room; a word's, a fall's, a flow's, a climb's) says which end stands higher."""
    return sorted({(i, j) if t > 0 else (j, i) for i, row in neighbours.items() if i in inside for j, t, _w in row if j in inside and t})


def sink_canyons(height, land, members, skip, clamp, least=None, rounds=FACE_ROUNDS, rises=(), limits=()):
    """The canyons sunk into `height` (in place) and held by `clamp(sinks)` (which holds the rooms outside the bodies and clamps the walks
    to their limits: the bed ramps up to an exit, the plain stays): sunk again over what the clamps left, until nothing more sinks.
    Returns {room id: the sink in all}."""
    solved, total = dict(height), {}
    for k in range(rounds + 1):
        more = canyon_sinks(height, land, members=members, skip=skip, solved=solved, least=least, rises=rises, limits=limits)
        if k and not more:
            break
        for i, amount in more.items():
            height[i] -= amount
        clamp(more)
        for i, low in (least or {}).items():
            if i in height and height[i] < low:
                height[i] = low
    inside = canyon_rooms(land)
    for i in solved:
        if solved[i] - height[i] > 1e-9 and i in inside:
            total[i] = solved[i] - height[i]
    return total


def walled_members(land):
    """{room id} of every canyon member with a walled side (its depth > 0) that is no crossing: the members whose depth the words give and the
    solve keeps. A crossing under a deck is one: the deck's clearance keeps it down."""
    spanned = {i for t in land.canyons for under in (t.get("spans") or {}).values() for i in under}
    dipping = set(crossings(land)) - spanned
    return {i for t in land.canyons for i in t["members"] if _walled((t.get("rooms") or {}).get(i)) and i not in dipping}


def canyon_clamps(limits, land, held):
    """The solve's clamps [(a, b, limit, held_a, held_b)] for the canyons: a step between a canyon member and a room outside holds the room
    outside (the plain stays); where the member is walled it holds the member too (the canyon wins, the user 2026-11-12: a canyon is as
    deep as its words, the exit becomes a notch or steps cut in the wall: canyon_steps() counts them), a member with no wall ramps up to
    it; a step into a fall cell (a deathtrap) is no walk and has no clamp; a step between two members keeps `held(a, b)`'s (held_a,
    held_b). A crossing is held in every step: its sink already keeps its walks, and the other members ramp down from it. A step with
    no member at either end is no canyon's: never clamped again here (the sink moves only its members; a re-clamp of
    every walk of the map with the canyon's holds let the hills' lifts go: the Dangerous Climb massif 8250-8257 fell 20 to 24, HS.2)."""
    inside, falls, walled, crossed = canyon_rooms(land), fall_cells(land), walled_members(land), crossings(land)
    out = []
    for a, b, limit in limits:
        if (a in falls) != (b in falls):
            continue
        ia, ib = a in inside, b in inside
        if not (ia or ib):
            continue
        if ia != ib:
            out.append((a, b, limit, not ia or a in walled or a in crossed, not ib or b in walled or b in crossed))
        else:
            held_a, held_b = held(a, b)
            out.append((a, b, limit, held_a or a in crossed, held_b or b in crossed))
    return out


def canyon_steps(height, land, limits):
    """[(member, room outside, step, limit)] of every walk between a walled canyon member and a room outside left over its limit: the
    exits the planes cut as a notch or steps in the wall (canyon_planes; R3 builds the steps). Counted in the census, never clamped."""
    inside, falls, walled = canyon_rooms(land), fall_cells(land), walled_members(land)
    out = []
    for a, b, limit in limits:
        if (a in falls) != (b in falls) or (a in inside) == (b in inside) or a not in height or b not in height:
            continue
        member, outside = (a, b) if a in inside else (b, a)
        if member in walled and abs(height[a] - height[b]) > limit + 0.01:
            out.append((member, outside, round(height[outside] - height[member], 2), limit))
    return out


def walks_broken(before, height, land, limits):
    inside, falls, crossed = canyon_rooms(land), fall_cells(land), crossings(land)
    kept_deep = {frozenset(row[:2]) for row in canyon_steps(height, land, limits)}
    bodies = {inside[i][0] for i in crossed}
    out = []
    for a, b, limit in limits:
        if a not in before or b not in before or not (a in inside or b in inside) or (a in falls) != (b in falls) or frozenset((a, b)) in kept_deep:
            continue
        was, now = abs(before[a] - before[b]), abs(height[a] - height[b])
        if was <= limit + WALK_TOLERANCE < now:
            out.append((a, b, round(was, 2), round(now, 2), limit, any(i in inside and inside[i][0] in bodies for i in (a, b))))
    return out


def crossings_deepest(height, land):
    crossed = crossings(land)
    out = []
    for i in crossed:
        others = [height[m] for t in land.canyons if i in t["members"] for m in t["members"] if m in height and m not in crossed]
        if i in height and others and height[i] < min(others) - 0.01:
            out.append(i)
    return sorted(out, key=int)


def canyon_pairs(land, members=None):
    """[(rim, member, depth)] of every walled side from a canyon member to a room across (the story's rows; a free side has no partner)."""
    known = set(members) if members is not None else _Every()
    out = set()
    for walls, *_ in _canyon_rules(land, known, ()):
        out.update((j, i, d) for i, j, d in walls if j is not None)
    return sorted(out)


def canyon_rows(pairs, height, weight=FACE_WEIGHT, tolerance=CANYON_TOLERANCE):
    """The story's solve's inequalities (upper, lower, need, weight) that keep each canyon wall standing that stands in `height`."""
    return [(j, i, d, weight) for j, i, d in pairs or () if i in height and j in height and solver.stands(height[j] - height[i], d - tolerance)]


def canyons_short(height, land, members=None, solved=None, tolerance=CANYON_TOLERANCE):
    """[(rim | None, member, depth asked, depth got)] of every canyon wall standing less than its depth in `height` (a free side measured
    against `solved`, the member's own floor before the sink); a crossing's walls ask no depth of its floor."""
    known = set(height) if members is None else set(members) & set(height)
    solved, crossed = solved or {}, crossings(land)
    out = []
    for walls, *_ in _canyon_rules(land, known, ()):
        for i, j, d in walls:
            if i in crossed:
                continue
            rim = height[j] if j is not None else solved.get(i)
            if rim is not None and rim - height[i] < d - tolerance:
                out.append((j, i, d, round(rim - height[i], 2)))
    return out


def room_canyons(height, land, ids, watery, neighbours, limits, held, skip, clamp_steps, first=None):
    """room_heights()'s canyons: the members of the solve's rooms `ids` sunk in `height` (in place) by sink_canyons(), never under the water
    beside them (`watery` {room: is water}, `neighbours` the solve's {room: [(room, target, weight)]}), the clamps canyon_clamps() over
    `limits` with `held(a, b)` for the steps outside, run by `clamp_steps(clamps)`. Returns the state canyon_census() reports."""
    inside = canyon_rooms(land)
    if not inside:
        return {"sinks": {}, "least": {}, "before": {}, "steps": [], "broken": []}
    before = dict(height)
    least = {i: max(height[j] for j, _, _ in neighbours[i] if watery.get(j)) for i in inside
             if i in height and any(watery.get(j) for j, _, _ in neighbours.get(i, ()))}
    sinks = sink_canyons(height, land, ids, skip, lambda _more: clamp_steps(canyon_clamps(limits, land, held)), least,
                         rises=slope_rises(neighbours, inside), limits=limits)
    for i in (first or {}):
        if i in before and i in height:
            first[i] += height[i] - before[i]
    return {"sinks": sinks, "least": least, "before": before, "steps": canyon_steps(height, land, limits),
            "broken": walks_broken(before, height, land, limits)}


def canyon_census(state, height, land, ids, channel):
    """room_heights()'s report `canyons` in place of the state room_canyons() returned: bodies, members, sunk (median, max), members in the
    river channel (no sink), beside water (held over it), walls short of their depth (counted, never hidden) and every sink."""
    inside = canyon_rooms(land)
    members = set(ids)
    short = canyons_short(height, land, members=ids, solved=state["before"])
    sinks = sorted(state["sinks"].values())
    least, steps, broken = state["least"], state.get("steps") or [], state.get("broken") or []
    crossed = [i for i in crossings(land) if i in members]
    state.clear()
    state.update({"bodies": len(land.canyons), "members": sum(1 for i in inside if i in members), "sunk": len(sinks),
                  "sink": {"median": round(sinks[len(sinks) // 2], 2) if sinks else 0, "max": round(sinks[-1], 2) if sinks else 0},
                  "in_the_channel": sum(1 for i in inside if i in channel), "by_water": len(least), "walls_short": len(short),
                  "short": short[:200], "exit_steps": len(steps), "steps": steps[:200],
                  "crossings": len(crossed), "crossings_deepest": crossings_deepest(height, land), "walks_broken": broken})
    return state
