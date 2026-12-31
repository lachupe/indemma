"""Coarse bodies (borders design §3, slice P1.2, FEAT.67): big bodies over chains of closed sides, before any fine blocker.

The user, 2026-11-03: "we often have 3 rooms, with the side walls going like -|_|-, and that means we could place a whole ridge there instead of
just boulders ... higher level heuristics that take the zone, the local landscape and sets of rooms into consideration and add BIG blockers."

The pass, in the design's order, on the closed edges of data/world/edges.json.gz (bake/steps/bake_edges.gd):
  1. chain      closed sides that share a lattice corner and a storey, split where three or more closed sides meet (a T or a crossing)
  2. shape      straight front, L, stepped (-|_|-), pocket, short chain; a corridor is two facing chains a row or two apart
  3. behind     what lies on the other side, a band 1..REACH_MOST cells deep: empty land, another mapped room, the drop (3D), water, a road
  4. choose     one body for the whole chain, the first that fits (chooser()): hand, town wall, ruin, forest, marsh, escarpment, ridge, none (a ravine: the canyon body's)
  5. fit        edges whose room the body cannot serve (a landmark's rooms plus a cell, a gap under GAP_LEAST, a drop that closes the side by
                itself) are handed to the fine pass with a reason; never left bare
  6. mark       `coarse` on every edge the body closes (the body id), `coarse_why` on the edges handed on

Outputs: land bodies as the surface solve's own constraints (`ridges` records, the shape ridge_areas() takes),
masses (forest and marsh cells, ForestBand's rule moved here, D16) for data/world/masses.json, the coarse marks, the report.

The 3D gap test (the user's remark on D15): between two mapped rooms a body fits only where the gap between their plates is GAP_LEAST or more AND
the floors of the two rooms differ by less than DROP_CLOSES. A side between rooms at very different heights (a cliff, a canyon floor, a tree, a wall,
a building's storey) is closed by the drop itself; no body fills the air between a canyon floor and the rim above, or blocks an upper storey.

Everything is a function of its inputs (a `World` of plain dicts); no room, count or id is named. Deterministic: hashes of cells, no randomness.
Run as `python3 -m bake.coarse_plan.coarse_bodies` from the project (it imports the package bake).
"""
from __future__ import annotations

import gzip
import json
import math
import os
import sys
from collections import Counter, defaultdict

from bake.surface import desolation
from bake.land import landform_field
from bake.coarse_plan.ridge_raise import RAISE
from bake.coarse_plan.plan_world import DROP_CLOSES, SIDES, WET_TERRAINS, WORDS, apart, both_say_hedge, chains_of, load_world, plate_half, read_edges, segments
from bake.inputs.side_words import PLACE_WORDS, near_sentences, side_sentences
from bake.shared import call_cache

from bake.shared.grid import CELL_UNITS as CELL  # noqa: E402
from bake.shared import code_ran
from bake.shared.gzip_io import gzip_writer
TOWARD = {"east": 0.0, "north": 90.0, "west": 180.0, "south": 270.0}

MIN_ROOMS = 3
REACH_MOST = 5
REACH_NEAR_WAY = 2
WAY_NEAR = 2
GAP_LEAST = 6.0
PROMINENCE = 5.0
WANDER_KNOT = 3.0
WANDER_ACROSS = 1.5
WANDER_WAVE = 4.0
WANDER_ENDS = 1.5
ROOM_HALF = 8.0
REACH_IN = 6.0
CLEAR_HALF = 4.0
EXIT_CLEAR = 3.0
EXIT_GAP = 2.0
EXIT_GAP_DEEP = 3.0
SKIRT = 1.0
CAP_CELLS = 2.0
BANK_REACH = 3
RAVINE_GAP = 4.0
TOWN_SHARE = 0.6
FOREST_SHARE = 0.5
HILL_SHARE = 0.5
HALO = 1
LONG_FRONT = 6
LONG_RUN = 5
EDGE_VOID = 8
EDGE_SHARE = 0.6
EDGE_RISE = (14.0, 18.0)
EDGE_CREST_AT = 0.3
EDGE_HILL_CREST_AT = 0.4
EDGE_HILL_RISE = 8.0
TOE_SKIRT = 0.0
WOOD_NEAR = 4
FOREST_TERRAINS = ("FOREST", "BRUSH")
HILL_TERRAINS = ("HILLS", "MOUNTAINS")
ROAD_TERRAINS = ("ROAD",)
MARSH_SHARE = 0.4
VOTERS = ("FIELD", "HILLS", "MOUNTAINS", "CITY")
FILLER_BAND = 5
LAND_BODIES = ("ridge", "escarpment")
MASS_BODIES = ("forest", "marsh")
RECORD_BODIES = ("town_wall", "ruin")

MASS_COLUMNS = ["x", "y", "z", "kind", "distance", "keep", "region", "body"]


def is_free(world, cell):
    """ForestBand's cell_free: no room of any storey stands on the cell, and it is not water nor road."""
    return cell not in world["at_cell"]


def cell_hash(x, y, k=0):
    x, y = math.floor(x), math.floor(y)
    h = (x * 73856093 ^ y * 19349663 ^ k * 83492791 ^ 0x5F3759DF) & 0xFFFFFFFF
    h ^= h >> 16
    h = (h * 2246822519) & 0xFFFFFFFF
    h ^= h >> 13
    return (h & 0xFFFFFF) / 16777215.0


def fronts(chain):
    """The distinct rooms whose side the chain is (the `a` of each edge, and the `b` where a mapped room stands across)."""
    ids = []
    for s in chain:
        for r in (s["a"], s["b"]):
            if r and r not in ids:
                ids.append(r)
    return ids


def shape_of(chain):
    """short (under MIN_ROOMS front rooms), straight (5 or more collinear, one line), line (a shorter straight run), L (two straight runs),
    stepped (-|_|-: three or more runs alternating the two axes), pocket (the chain closes three sides round rooms: runs on three directions)."""
    if len(fronts_a(chain)) < MIN_ROOMS:
        return "short"
    runs = runs_of(chain)
    dirs = {s["side"] for s in chain}
    if len(runs) == 1:
        return "straight" if len(chain) >= 5 else "line"
    if len(dirs) >= 3:
        return "pocket"
    if len(runs) == 2:
        return "L"
    return "stepped"


def fronts_a(chain):
    return sorted({s["a"] for s in chain})


def axis(s):
    return "h" if s["side"] in ("north", "south") else "v"


def runs_of(chain):
    """Maximal runs of collinear sides with one facing: [[seg...]] sorted along the line."""
    by = defaultdict(list)
    for s in chain:
        line = s["p"][1] if axis(s) == "h" else s["p"][0]
        by[(axis(s), line, s["side"], s["z"], s.get("deck", 0))].append(s)
    runs = []
    for k in sorted(by):
        group = sorted(by[k], key=lambda s: s["p"])
        cur = [group[0]]
        for s in group[1:]:
            if s["p"] == cur[-1]["q"]:
                cur.append(s)
            else:
                runs.append(cur)
                cur = [s]
        runs.append(cur)
    return runs


def corridors_of(chains):
    """Pairs of chain indices that face each other across a row or two of rooms (a valley): a straight run of one faces the opposite side of a
    run of the other, 1-2 cells apart, overlapping 3 or more cells."""
    runs = []
    for ci, chain in enumerate(chains):
        for run in runs_of(chain):
            if len(run) >= 3:
                s = run[0]
                line = s["p"][1] if axis(s) == "h" else s["p"][0]
                lo = min(r["p"][0] if axis(r) == "h" else r["p"][1] for r in run)
                hi = max(r["q"][0] if axis(r) == "h" else r["q"][1] for r in run)
                runs.append((ci, axis(s), line, s["side"], (s["z"], s.get("deck", 0)), lo, hi))
    opposite = {"north": "south", "south": "north", "east": "west", "west": "east"}
    pairs = set()
    for i, (ci, ax, line, side, z, lo, hi) in enumerate(runs):
        for cj, ax2, line2, side2, z2, lo2, hi2 in runs[i + 1:]:
            if ci == cj or ax != ax2 or z != z2 or side2 != opposite[side]:
                continue
            toward = SIDES[side][1 if ax == "h" else 0]
            apart = (line2 - line) * toward
            if 1 <= apart <= 3 and min(hi, hi2) - max(lo, lo2) >= 3:
                pairs.add((min(ci, cj), max(ci, cj)))
    return pairs


def depth_free(world, room, side, most=REACH_MOST):
    """How many cells of empty land lie across `side` of `room` before a room, water or road, at most `most`; and what stopped it."""
    dx, dy = SIDES[side]
    for k in range(1, most + 1):
        c = (room["x"] + dx * k, room["y"] + dy * k)
        if not is_free(world, c):
            return k - 1, "room"
    return most, "land"


def wet_or_road_near(world, room, side, cells=WAY_NEAR):
    """Whether a mapped water or road room stands within `cells` of the band across a side (beside the band as well)."""
    dx, dy = SIDES[side]
    for k in range(1, REACH_MOST + 1):
        for off in range(-cells, cells + 1):
            c = (room["x"] + dx * k + (off if dx == 0 else 0), room["y"] + dy * k + (off if dy == 0 else 0))
            for rid in world["at_cell"].get(c, ()):
                if world["rooms"][rid].get("terrain") in WET_TERRAINS + ROAD_TERRAINS and max(abs(off), k) <= cells + 1:
                    return True
    return False


def gap_units(world, s):
    """The horizontal gap between the plates of the two rooms on a mapped side."""
    ra, rb = world["rooms"][s["a"]], world["rooms"][s["b"]]
    return CELL - plate_half(ra) - plate_half(rb)


def drop_of(world, s):
    """The floors' difference across a mapped side, 0 when a floor is unknown (then only the horizontal gap counts)."""
    ra, rb = world["rooms"][s["a"]], world["rooms"][s["b"]]
    if ra.get("floor") is None or rb.get("floor") is None:
        return 0.0
    return abs(float(ra["floor"]) - float(rb["floor"]))


def side_words(world, s):
    """The words of the front room's description about the side's direction (side_sentences()), lower case."""
    return side_sentences(world["rooms"][s["a"]].get("text"), s["side"], directions=PLACE_WORDS)


def read_behind(world, chain):
    """What lies behind a chain: counts over its edges."""
    rooms = world["rooms"]
    n = len(chain)
    free = mapped = drop = 0
    depth = []
    near_way = wet = road = 0
    gaps = []
    for s in chain:
        ra = rooms[s["a"]]
        if s["b"]:
            mapped += 1
            if drop_of(world, s) >= DROP_CLOSES:
                drop += 1
            gaps.append(gap_units(world, s))
            continue
        d, stop = depth_free(world, ra, s["side"])
        depth.append(d)
        if d >= 1:
            free += 1
        if wet_or_road_near(world, ra, s["side"]):
            near_way += 1
        dx, dy = SIDES[s["side"]]
        for rid in world["at_cell"].get((ra["x"] + dx * (d + 1), ra["y"] + dy * (d + 1)), ()):
            t = rooms[rid].get("terrain")
            wet += t in WET_TERRAINS
            road += t in ROAD_TERRAINS
    terr = Counter(rooms[r].get("terrain", "") for r in fronts_a(chain))
    total = max(1, sum(terr.values()))
    words = " ".join(side_words(world, s) for s in chain)
    near = " ".join(near_sentences(rooms[s["a"]].get("text"), s["side"]) for s in chain)
    relief = relief_behind(world, chain)
    return {"edges": n, "free": free, "mapped": mapped, "drop": drop, "depth": sorted(depth), "near_way": near_way, "wet": wet, "road": road,
            "gap_min": min(gaps) if gaps else None, "terrain": dict(terr), "total": total, "words": words, "near": near, "relief": relief,
            "free_share": free / n, "reach": reach_of(depth, near_way, n)}


def reach_of(depth, near_way, n):
    """How far a body reaches: the median free depth, at most REACH_MOST, REACH_NEAR_WAY where a way lies near (D14)."""
    if not depth:
        return 0
    med = depth[len(depth) // 2]
    return min(med, REACH_NEAR_WAY if near_way * 2 >= max(1, n) else REACH_MOST)


def relief_behind(world, chain):
    """rising / falling / flat from the land two cells behind against the front rooms' floors; flat when the land is unknown."""
    land = world.get("land_at")
    if land is None:
        return "flat"
    rooms = world["rooms"]
    delta = []
    for s in chain:
        if s["b"]:
            continue
        ra = rooms[s["a"]]
        if ra.get("floor") is None:
            continue
        dx, dy = SIDES[s["side"]]
        delta.append(float(land((ra["x"] + 2 * dx, ra["y"] + 2 * dy))) - float(ra["floor"]))
    if not delta:
        return "flat"
    m = sum(delta) / len(delta)
    return "rising" if m > 2.0 else "falling" if m < -2.0 else "flat"


def seeds_near(world, chain, cells=3):
    """Forest and brush rooms of a filler region within `cells` of the chain's rooms."""
    rooms = world["rooms"]
    n = 0
    mine = set(fronts_a(chain))
    for rid in mine:
        r = rooms[rid]
        for dy in range(-cells, cells + 1):
            for dx in range(-cells, cells + 1):
                for other in world["at_cell"].get((r["x"] + dx, r["y"] + dy), ()):
                    o = rooms[other]
                    spec = world["filler"].get(o.get("region", ""))
                    if spec and o.get("terrain") in spec.get("seeds", FOREST_TERRAINS) and o["z"] == r["z"]:
                        n += 1
    return n


def wood_near(world, chain, cells=WOOD_NEAR):
    """Forest and brush rooms of any region within `cells` of the chain's front rooms (same storey), not on the chain's own far side count too."""
    rooms = world["rooms"]
    mine = set(fronts_a(chain))
    n = 0
    seen = set()
    for rid in mine:
        r = rooms[rid]
        for dy in range(-cells, cells + 1):
            for dx in range(-cells, cells + 1):
                for other in world["at_cell"].get((r["x"] + dx, r["y"] + dy), ()):
                    if other in seen or other in mine:
                        continue
                    o = rooms[other]
                    if o.get("terrain") in FOREST_TERRAINS and o["z"] == r["z"]:
                        seen.add(other)
    return len(seen)


def at_map_edge(world, chain):
    """Whether most front sides of the chain have no room (and no water or road) within EDGE_VOID cells behind: the mapped area ends here."""
    rooms = world["rooms"]
    far = [s for s in chain if not s["b"] and depth_free(world, rooms[s["a"]], s["side"], EDGE_VOID)[0] >= EDGE_VOID]
    return len(far) >= EDGE_SHARE * len(chain)


def is_long(chain):
    """A long closed front: LONG_FRONT rooms, or a straight run of LONG_RUN sides."""
    return len(fronts_a(chain)) >= LONG_FRONT or max((len(r) for r in runs_of(chain)), default=0) >= LONG_RUN


def landmark_halo(world):
    """cell -> [landmark] for each landmark's rooms plus HALO cells."""
    halo = defaultdict(list)
    rooms = world["rooms"]
    for lm in world["landmarks"]:
        for rid in lm.get("rooms", ()):
            r = rooms.get(rid)
            if r is None:
                continue
            for dy in range(-HALO, HALO + 1):
                for dx in range(-HALO, HALO + 1):
                    halo[(r["x"] + dx, r["y"] + dy)].append(lm)
    return halo


RAVINE_PARKED = "a canyon body's (FEAT.227)"


def chooser(world, chain, behind, shape):
    """The body for a chain: (kind, why). The first that fits (design §3's table); "none" with the reason when none."""
    if shape == "short":
        return "none", "short chain"
    terr, total, words = behind["terrain"], behind["total"], behind["words"]
    share = lambda names: sum(terr.get(t, 0) for t in names) / total
    hand = [r for r in fronts_a(chain) if r in world["hand_rooms"]]
    if len(hand) * 2 >= len(fronts_a(chain)):
        return "hand", "a hand layer covers the rooms"
    if share(("CITY",)) >= TOWN_SHARE:
        return "town_wall", "city rooms along the chain"
    fronts, states = fronts_a(chain), world.get("desolation")
    if WORDS["wall"].search(behind["near"]) and any(desolation.ruined(states, r) for r in fronts) \
            and sum(desolation.desolated(states, r) for r in fronts) * 2 >= len(fronts):
        return "ruin", "the desolation record calls the fronts' rooms overgrown or worse, one of them ruined (FEAT.318), and the words name a wall"
    free = behind["free_share"] >= 0.5
    if WORDS["cliff"].search(words) and not WORDS["ravine"].search(words) and (behind["reach"] >= 1 or behind["mapped"] > 0):
        return "escarpment", "cliff words"
    forest_signal = (share(FOREST_TERRAINS) >= FOREST_SHARE or WORDS["forest"].search(words) or behind["near_seeds"] > 0
                     or "woodland" in behind.get("biome", "") or "forest" in behind.get("biome", ""))
    if free and forest_signal and behind["reach"] >= 1:
        return "forest", "a wood that way"
    if free and (WORDS["marsh"].search(words) or share(("MARSH", "SWAMP")) >= MARSH_SHARE or behind["wet"] * 2 >= behind["edges"]):
        return "marsh", "wet land behind"
    if (WORDS["ravine"].search(words) or behind["corridor"]) and (behind["reach"] >= 1 or (behind["gap_min"] or 0) >= RAVINE_GAP):
        if share(HILL_TERRAINS) >= HILL_SHARE or WORDS["ravine"].search(words):
            return "none", RAVINE_PARKED
    if behind["drop"] * 2 >= max(1, behind["mapped"]) and behind["mapped"] > 0 or WORDS["cliff"].search(words) or behind["relief"] == "falling":
        if behind["reach"] >= 1 or behind["mapped"] > 0:
            return "escarpment", "a drop across the chain or cliff words"
    if share(HILL_TERRAINS) >= HILL_SHARE or WORDS["hills"].search(words) or behind["relief"] == "rising":
        if behind["reach"] >= 1 or behind["mapped"] > 0:
            return "ridge", "hills or mountains, the relief behind rising or flat"
    if free and behind["reach"] >= 1 and behind.get("long"):
        if behind.get("near_wood", 0) > 0:
            return "forest", "a long open front with a wood near: a forest line"
        if behind.get("edge"):
            return "escarpment", "a long front at the edge of the mapped area: a cliff line"
        return "ridge", "a long open front: a ridge line"
    return "none", "nothing behind fits"


def wet_near(world, cells, reach=BANK_REACH):
    """The mapped water rooms within `reach` cells (either axis) of any of `cells`."""
    found = set()
    for cx, cy in cells:
        for dx in range(-reach, reach + 1):
            for dy in range(-reach, reach + 1):
                found.update(world["wet"].get((cx + dx, cy + dy), ()))
    return found


def footprint(world, s, behind):
    """The cells a land body on this edge covers: its room, and across the side the band it reaches (the mapped room across, for a side between rooms)."""
    ra = world["rooms"][s["a"]]
    if s["b"]:
        rb = world["rooms"][s["b"]]
        return [(ra["x"], ra["y"]), (rb["x"], rb["y"])]
    dx, dy = SIDES[s["side"]]
    return [(ra["x"] + dx * k, ra["y"] + dy * k) for k in range(0, max(1, behind["reach"]) + 1)]


def both_name_hedge(world, s):
    """both_say_hedge() for a segment of segments()."""
    return both_say_hedge(world["rooms"], s["a"], s["b"], s["side"], s.get("closures") or ("", ""))


def fit_edge(world, s, kind, behind, halo):
    """Whether a body of `kind` may serve this edge: (True, "") or (False, reason)."""
    rooms = world["rooms"]
    ra = rooms[s["a"]]
    for lm in halo.get((ra["x"], ra["y"]), ()):
        if kind not in lm.get("agrees", ()):
            return False, "landmark"
    if kind == "town_wall" and both_name_hedge(world, s):
        return False, "both rooms name a hedge"
    if kind in RECORD_BODIES or kind == "hand":
        return True, ""
    if kind in LAND_BODIES:
        if wet_near(world, footprint(world, s, behind)):
            return False, "water bank"
    if s["b"]:
        if kind in MASS_BODIES:
            return False, "no empty land between mapped rooms"
        if drop_of(world, s) >= DROP_CLOSES:
            return False, "drop"
        if gap_units(world, s) < GAP_LEAST:
            return False, "gap"
        return True, ""
    d, _ = depth_free(world, ra, s["side"])
    if d < 1:
        return False, "no land behind"
    return True, ""


def chain_id(chain):
    s = min(chain, key=lambda s: (s["z"], s.get("deck", 0), s["p"], s["q"]))
    return "%d.%d.%d" % (s["p"][0], s["p"][1], s["z"]) + (".d%d" % s["deck"] if s.get("deck") else "")


def plan(world, edges):
    """The whole pass. Returns {"bodies": [...], "chains": [...], "coarse": {edge key: body id}, "handed": {edge key: reason}, "ridges": [...],
    "masses": [...], "kinds": Counter}."""
    segs = segments(world, edges)
    world["exits"] = {(e[k], e[d]) for e in edges if e.get("kind") != "closed" for k, d, x in (("a", "dir_a", "exit_a"), ("b", "dir_b", "exit_b"))
                      if e.get(k) and e.get(x) and e.get(d) in SIDES}
    chains = chains_of(segs)
    corridor = set()
    for i, j in corridors_of(chains):
        corridor.update((i, j))
    halo = landmark_halo(world)
    bodies, rows, coarse, handed, ridges = [], [], {}, {}, []
    for ci, chain in enumerate(chains):
        shape = shape_of(chain)
        behind = read_behind(world, chain)
        behind["corridor"] = ci in corridor
        behind["near_seeds"] = seeds_near(world, chain) if shape != "short" else 0
        behind["long"] = shape != "short" and is_long(chain)
        behind["near_wood"] = wood_near(world, chain) if behind["long"] else 0
        behind["edge"] = behind["long"] and at_map_edge(world, chain)
        region = world["rooms"][chain[0]["a"]].get("region", "")
        behind["biome"] = world["biomes"].get(region, "")
        kind, why = chooser(world, chain, behind, shape)
        cid = chain_id(chain)
        rows.append({"id": cid, "shape": shape, "kind": kind, "edges": len(chain), "rooms": len(fronts_a(chain)), "why": why, "reach": behind["reach"],
                     "free": behind["free"], "mapped": behind["mapped"], "drop": behind["drop"], "gap_min": behind["gap_min"]})
        if kind == "none":
            for s in chain:
                handed[s["key"]] = why
            continue
        served = []
        for s in chain:
            ok, reason = fit_edge(world, s, kind, behind, halo)
            if ok:
                served.append(s)
                coarse[s["key"]] = "%s:%s" % (kind, cid)
            else:
                handed[s["key"]] = reason
        if kind == "hand" or not served:
            rows[-1]["served"] = len(served)
            continue
        rows[-1]["served"] = len(served)
        body = {"id": "%s:%s" % (kind, cid), "kind": kind, "chain": cid, "shape": shape, "reach": behind["reach"], "edges": [s["key"] for s in served]}
        bodies.append(body)
        if kind in LAND_BODIES:
            ridges.extend(land_records(world, kind, cid, served, behind))
    join_crests(ridges, world["rooms"])
    masses = band_cells(world) if world["filler"] else []
    masses = merge_masses(masses, mass_cells(world, bodies, chains, segs))
    return {"bodies": bodies, "chains": rows, "coarse": coarse, "handed": handed, "ridges": ridges, "masses": masses,
            "kinds": Counter(r["kind"] for r in rows)}


def rise_at(h0, h1, t, factor=1.0):
    """The rise of a crest above the local floor at position `t` rooms along a run: wanders smoothly between hashed knots every WANDER_KNOT rooms,
    RAISE[0]..RAISE[1] (times `factor`), never above RAISE[1]."""
    k = math.floor(t / WANDER_KNOT)
    f = t / WANDER_KNOT - k
    f = f * f * (3.0 - 2.0 * f)
    w = cell_hash(h0, h1, k) * (1.0 - f) + cell_hash(h0, h1, k + 1) * f
    return min(RAISE[1], RAISE[0] + (RAISE[1] - RAISE[0]) * w * factor)


def wander_at(h0, h1, i, n):
    """The sideways offset (units, + outward / - into the room) of a body's line at room `i` of a run of `n`: a smooth hashed bend of WANDER_WAVE rooms,
    at most WANDER_ACROSS either way, tapered to 0 over WANDER_ENDS rooms at both run ends (exits and corners)."""
    k = math.floor(i / WANDER_WAVE)
    f = i / WANDER_WAVE - k
    f = f * f * (3.0 - 2.0 * f)
    w = cell_hash(h0, h1, k + 1000) * (1.0 - f) + cell_hash(h0, h1, k + 1001) * f
    e = min(1.0, max(0.0, min(i, n - 1 - i) / WANDER_ENDS))
    return WANDER_ACROSS * (2.0 * w - 1.0) * e * e * (3.0 - 2.0 * e)


def clamp_wander(off, length):
    """`off` limited to WANDER_ACROSS either way and so that a line `length` units from the room's middle stays out of the clear middle
    (CLEAR_HALF) and no more than REACH_IN into the room (D2)."""
    least = max(CLEAR_HALF, ROOM_HALF - REACH_IN)
    return max(least - length, min(WANDER_ACROSS, max(-WANDER_ACROSS, off)))


@code_ran.memo(4, key=lambda rooms: (id(rooms), len(rooms)))
def _buckets_of(rooms):
    buckets = defaultdict(list)
    for order, (oid, o) in enumerate(rooms.items()):
        buckets[(o["z"], math.floor(o["x"]), math.floor(o["y"]))].append((order, oid))
    return buckets


def rooms_near(world, me, reach):
    """The ids of `world`'s rooms on `me`'s storey whose cell lies within `reach` of it (a square), in the rooms' own order: clear_of()'s
    candidates from an index by storey and cell (made once per rooms dict, again when it changes size), not a scan of every room per call
    (bake-speed 4b: 1357 calls over ~30k rooms took 18 s of the coarse pass). The caller still applies its exact test."""
    buckets, z, x, y = _buckets_of(world["rooms"]), me["z"], me["x"], me["y"]
    found = []
    for bx in range(math.floor(x - reach), math.floor(x + reach) + 1):
        for by in range(math.floor(y - reach), math.floor(y + reach) + 1):
            found.extend(buckets.get((z, bx, by), ()))
    return [oid for _order, oid in sorted(found)]


def clear_of(world, rid, cells, skirt=SKIRT, own=()):
    """What a coarse strip from room `rid` keeps clear (cell offsets from the room, y north): `avoid` rects (x0, y0, x1, y1) -- every mapped room of the same
    storey within the strip's reach with its plate and SKIRT, and the gap of every exit side whose next cell holds no mapped room of that storey
    (EXIT_GAP wide, EXIT_GAP_DEEP out from the room's middle) -- and `caps` (dx, dy, floor): the rooms near which the crest stands at most RAISE[1] over their floor."""
    rooms = world["rooms"]
    me = rooms[rid]
    reach = cells + 2.0 + EXIT_GAP_DEEP
    avoid, caps = [], []
    for oid in rooms_near(world, me, reach):
        o = rooms[oid]
        dx, dy = o["x"] - me["x"], o["y"] - me["y"]
        if o["z"] != me["z"] or max(abs(dx), abs(dy)) > reach:
            continue
        half = 0.5 + (skirt if oid in own else SKIRT)
        avoid.append((dx - half, dy - half, dx + half, dy + half))
        if o.get("floor") is not None:
            caps.append((dx, dy, round(float(o["floor"]), 2)))
        for side, (sx, sy) in SIDES.items():
            if (oid, side) not in world.get("exits", ()):
                continue
            if any(rooms[n]["z"] == o["z"] for n in world["at_cell"].get((o["x"] + sx, o["y"] + sy), ())):
                continue
            w = EXIT_GAP / 2.0
            far = EXIT_GAP_DEEP
            x0, x1 = (dx - far, dx) if sx < 0 else (dx, dx + far) if sx > 0 else (dx - w, dx + w)
            y0, y1 = (dy - far, dy) if sy < 0 else (dy, dy + far) if sy > 0 else (dy - w, dy + w)
            if sx:
                y0, y1 = dy - w, dy + w
            if sy:
                x0, x1 = dx - w, dx + w
            avoid.append((x0, y0, x1, y1))
    return avoid, caps


def land_records(world, kind, cid, served, behind):
    """`ridges` records (the shape ridge_areas() takes): per straight run, the rooms of the run, `toward` the way across, `cells` how far, `crest`
    the absolute top. An escarpment is a steeper, higher one (`grade` 1.0: a face). A run's rooms are the run's front rooms (a mapped room across is not a start)."""
    rooms = world["rooms"]
    out = []
    fronts = {s["a"] for s in served}
    for k, run in enumerate(runs_of(served)):
        rids = sorted({s["a"] for s in run})
        floors = [float(rooms[r]["floor"]) for r in rids if rooms[r].get("floor") is not None]
        top = max(floors) if floors else 0.0
        h = cell_hash(run[0]["p"][0], run[0]["p"][1])
        mapped = all(s["b"] for s in run)
        rec = {"id": "coarse:%s:%s:%d" % (kind, cid, k), "rooms": rids, "toward": TOWARD[run[0]["side"]],
               "cells": 0.75 if mapped else float(max(1, behind["reach"])), "grade": 0.5, "coarse": kind,
               "reason": "FEAT.67 P1.2: a %s over a chain of %d closed sides" % (kind, len(run))}
        pos_a = {}
        for i, sg in enumerate(run):
            pos_a.setdefault(sg["a"], i)
        p0, p1 = run[0]["p"]
        pos = pos_a
        factor = 0.4 if mapped and kind == "ridge" else 1.0
        edge = kind == "escarpment" and behind.get("edge") and not mapped
        border = kind == "ridge" and behind.get("edge") and not mapped
        if kind == "escarpment":
            factor = 0.5 + 0.5 * h
            rec["grade"] = 1.0
        if edge:
            rec["edge"], rec["crest_at"] = True, EDGE_CREST_AT
        if border:
            rec["border"], rec["crest_at"], factor = True, EDGE_HILL_CREST_AT, 1.0
        crests = {}
        for rid in rids:
            f = rooms[rid].get("floor")
            f = float(f) if f is not None else (sum(floors) / len(floors) if floors else 0.0)
            rise = EDGE_RISE[0] + (EDGE_RISE[1] - EDGE_RISE[0]) * cell_hash(p0, p1, pos[rid] + 77) if edge else rise_at(p0, p1, pos[rid], factor)
            crests[rid] = round(f + min(RAISE[1], max(rise, EDGE_HILL_RISE) if border else rise), 1)
        rec["crests"] = crests
        if kind == "ridge" and not mapped:
            rec["proms"] = {rid: PROMINENCE for rid in rids}
        rec["crest"] = max(crests.values())
        if not mapped:
            rec["lengths"] = {rid: float(min(rec["cells"], max(1, depth_free(world, rooms[rid], run[0]["side"])[0]))) for rid in rids}
        length = rec["cells"] * 16.0
        rec["wander"] = {rid: round(clamp_wander(wander_at(run[0]["p"][0], run[0]["p"][1], pos_a[rid], len(run)), length), 2) for rid in rids}
        rec["avoid"], rec["caps"] = {}, {}
        for rid in rids:
            rec["avoid"][rid], rec["caps"][rid] = clear_of(world, rid, rec["cells"], SKIRT if mapped else TOE_SKIRT, fronts)
        out.append(rec)
    return out


def join_crests(ridges, rooms):
    """Unmapped land body strips share the crest where they meet: `across` {room: [crest of the strip a cell to the right of the way across, crest of the one
    to the left]} (the strip's own crest where none stands there). The strip next door is the one beside it, or else one cell along either way (a bend)."""
    held = {}
    for rec in ridges:
        if "lengths" in rec:
            for rid, crest in rec["crests"].items():
                held[(rec["toward"], rooms[rid]["x"], rooms[rid]["y"], rooms[rid]["z"])] = crest
    for rec in ridges:
        if "lengths" not in rec:
            continue
        ex, ny = round(math.cos(math.radians(rec["toward"]))), round(math.sin(math.radians(rec["toward"])))
        rec["across"] = {}
        for rid, own in rec["crests"].items():
            r = rooms[rid]
            sides = []
            for sx, sy in ((ny, -ex), (-ny, ex)):
                near = [held.get((rec["toward"], r["x"] + sx + ex * a, r["y"] + sy + ny * a, r["z"])) for a in (0, 1, -1)]
                sides.append(next((c for c in near if c is not None), own))
            rec["across"][rid] = sides
    return ridges


def band_cells(world):
    """ForestBand.light_all(): every seed room (forest and brush of a region with a `filler` block, not indoors) raises a band of cells round it,
    within the block's `band`, on open cells, when the vote holds (no voting room strictly nearer than the seed). {cell: [d, region, z, seed]}."""
    rooms = world["rooms"]
    seeds, voters = {}, set()
    for rid, r in rooms.items():
        spec = world["filler"].get(r.get("region", ""))
        cell = (r["x"], r["y"])
        if spec and r.get("terrain") in spec.get("seeds", FOREST_TERRAINS) and rid not in world["indoor"]:
            seeds.setdefault(cell, [r["region"], r["z"]])
        elif r.get("terrain") in VOTERS and rid not in world["indoor"]:
            voters.add(cell)
    for cell in seeds:
        voters.discard(cell)
    nearest = {}
    for seed, (region, z) in seeds.items():
        reach = min(int(world["filler"][region].get("band", FILLER_BAND)), REACH_MOST)
        for dy in range(-reach, reach + 1):
            for dx in range(-reach, reach + 1):
                cell = (seed[0] + dx, seed[1] + dy)
                if cell in seeds or cell in voters:
                    continue
                d = max(abs(dx), abs(dy))
                was = nearest.get(cell)
                if was is None or (d, region, seed[1], seed[0]) < (was[0], was[1], was[3][1], was[3][0]):
                    nearest[cell] = [d, region, z, seed]
    out = {}
    for cell, (d, region, z, seed) in nearest.items():
        if d < 1 or not is_free(world, cell):
            continue
        if any(max(abs(dx), abs(dy)) == r and (cell[0] + dx, cell[1] + dy) in voters
               for r in range(1, d) for dy in range(-r, r + 1) for dx in range(-r, r + 1)):
            continue
        out[cell] = {"kind": "forest", "d": d, "region": region, "z": z, "seed": list(seed), "by": "band"}
    return out


def mass_cells(world, bodies, chains, segs):
    """The cells of the forest and marsh bodies: for each served edge, the free cells across it up to the body's reach, density falling with the
    distance (the filler's default `keep` curve)."""
    keep = [1.0, 0.9, 0.7, 0.4, 0.2]
    by_key = {s["key"]: s for s in segs}
    out = {}
    for body in bodies:
        if body["kind"] not in MASS_BODIES:
            continue
        for key in body["edges"]:
            s = by_key[key]
            ra = world["rooms"][s["a"]]
            dx, dy = SIDES[s["side"]]
            for k in range(1, body["reach"] + 1):
                cell = (ra["x"] + dx * k, ra["y"] + dy * k)
                if not is_free(world, cell):
                    break
                cur = out.get(cell)
                if cur is None or k < cur["d"]:
                    out[cell] = {"kind": body["kind"], "d": k, "region": ra.get("region", ""), "z": ra["z"], "seed": [ra["x"], ra["y"]],
                                 "by": body["id"], "keep": keep[min(k, len(keep)) - 1]}
    return out


def merge_masses(band, chain_cells):
    """One cell, one mass: a chain's body wins over the band (it closes a chain); the band's cell nearer its seed keeps the lower distance."""
    merged = dict(band)
    merged.update(chain_cells)
    rows = []
    for (x, y), m in sorted(merged.items()):
        rows.append([x, y, m["z"], m["kind"], m["d"], m.get("keep", 1.0), m["region"], m["by"]])
    return rows


def apply_marks(edges, result):
    """`coarse` on every edge a body closes (its body id); `coarse_why` on an edge handed to the fine pass. Returns the number marked."""
    n = 0
    for e in edges:
        if e.get("kind") != "closed":
            continue
        if e["key"] in result["coarse"]:
            e["coarse"] = result["coarse"][e["key"]]
            n += 1
        elif e["key"] in result["handed"]:
            e["coarse"] = ""
            e["coarse_why"] = result["handed"][e["key"]]
    return n


def unmark_off_land(edges, on_land):
    """Drop the coarse marks of the edges with a face off the land (`on_land`: room ids): side_compose reads such an edge as local_space, and
    no side of it is the bake's. Returns the number unmarked."""
    n = 0
    for e in edges:
        if any(e.get(k) and str(e[k]) not in on_land for k in ("a", "b")) and ("coarse" in e or "coarse_why" in e):
            e.pop("coarse", None)
            e.pop("coarse_why", None)
            n += 1
    return n


def unmark_walls_without_city(edges, rooms):
    """Drop the town_wall mark of the edges of a chain none of whose edges left on the land has a CITY room (`rooms`: load_world()'s). A chain is
    chosen with the rooms of an instance at their MMapper cells (extras()), so the halls' city rooms made a wall of the one land side they
    share a line with: the palisade on 86 S beside the Blue Mountains gate (MAPEDIT.330). Returns the number unmarked."""
    chains = defaultdict(list)
    for e in edges:
        if str(e.get("coarse") or "").startswith("town_wall:"):
            chains[e["coarse"]].append(e)
    n = 0
    for chain in chains.values():
        if any((rooms.get(str(e.get(k) or "")) or {}).get("terrain") == "CITY" for e in chain for k in ("a", "b")):
            continue
        for e in chain:
            e.pop("coarse", None)
            e.pop("coarse_why", None)
            n += 1
    return n


def report_text(result, edges=None):
    """Chains by body kind, with the edges each serves and why the others were handed on."""
    lines = ["coarse bodies (borders design §3, P1.2)", ""]
    by_kind = defaultdict(lambda: [0, 0, 0])
    for r in result["chains"]:
        row = by_kind[r["kind"]]
        row[0] += 1
        row[1] += r["edges"]
        row[2] += r.get("served", 0)
    lines.append("%-12s %7s %9s %9s" % ("body", "chains", "edges", "served"))
    for kind in sorted(by_kind, key=lambda k: -by_kind[k][1]):
        c, e, sv = by_kind[kind]
        lines.append("%-12s %7d %9d %9d" % (kind, c, e, sv))
    lines += ["", "by shape:"]
    shape = Counter(r["shape"] for r in result["chains"])
    for k, v in shape.most_common():
        lines.append("  %-10s %6d chains" % (k, v))
    lines += ["", "edges handed to the fine pass, by reason:"]
    for k, v in Counter(result["handed"].values()).most_common():
        lines.append("  %-34s %6d" % (k, v))
    lines += ["", "edges closed by a body: %d; handed on: %d" % (len(result["coarse"]), len(result["handed"])),
              "land records (ridge, escarpment): %d" % len(result["ridges"]),
              "mass cells: %d (%s)" % (len(result["masses"]), ", ".join("%s %d" % kv for kv in Counter(m[3] for m in result["masses"]).most_common()))]
    if edges is not None:
        closed = sum(1 for e in edges if e.get("kind") == "closed")
        lines.append("closed edges in the table: %d; not in any chain of the world's land (local spaces): %d"
                     % (closed, closed - len(result["coarse"]) - len(result["handed"])))
    return "\n".join(lines) + "\n"


def extras(map_path, edges_table, floors, overlays_dir, out_dir):
    """The bake's call (world_bake.fine_field_stage): the pass over the edges table `edges_table` (dict or zero-arg loader) on the solve's floors. Writes masses.json and the
    table with its `coarse` marks (edges.json.gz) into `out_dir`; returns (ridge records for land_extras, the report text). FIX.397: an edge with a
    face off the world's land (bake/inputs/spaces.py land_floors(), by the table's own `frames`) keeps no mark (the side passes leave it to its frame),
    while the bodies and ridges stay planned on all of `floors`: a room of an instance still holds the land at its cell (avoid, caps), as before
    the fix (pits verify)."""
    from bake.inputs.spaces import land_floors
    from bake.sockets import gem_fronts
    given = edges_table() if callable(edges_table) else edges_table
    table = dict(given, edges=gem_fronts.own(given["edges"]))
    world = load_world(map_path, floors, overlays_dir, table.get("world"), *landform_field.hill_and_dry(out_dir))
    gem_fronts.apply(table["edges"], gem_fronts.hand_fronts(map_path))
    result = plan(world, table["edges"])
    apply_marks(table["edges"], result)
    unmark_off_land(table["edges"], set(land_floors(floors, table.get("frames"))))
    unmark_walls_without_city(table["edges"], world["rooms"])
    os.makedirs(out_dir, exist_ok=True)
    with open(os.path.join(out_dir, "masses.json"), "w", encoding="utf-8") as handle:
        handle.write(json.dumps({"schema": 1, "columns": MASS_COLUMNS, "cells": result["masses"]}, separators=(",", ":")))
    write_marked(table, os.path.join(out_dir, "edges.json.gz"))
    return result["ridges"], report_text(result, table["edges"])


def write_marked(table, path):
    """The marked edge table (the edge step's table with the coarse marks): the one writer of that file (extras(), carry();
    tests/test_transform_edges.py forbids any other). Never through a link (a preview's links point into data/world)."""
    if os.path.islink(path):
        os.unlink(path)
    temporary = path + ".part"
    with gzip_writer(temporary) as handle:
        handle.write(json.dumps(table, separators=(",", ":"), sort_keys=True).encode("utf-8"))
    os.replace(temporary, path)


MARKS = ("coarse", "coarse_why")


def marks_of(edges):
    """{edge key: its coarse marks} of the closed records of `edges` that carry any."""
    return {record["key"]: {k: record[k] for k in MARKS if k in record} for record in edges
            if record.get("kind") == "closed" and any(k in record for k in MARKS)}


def lay_marks(edges, marks):
    """marks_of()'s `marks` on every closed record of `edges` they name (step 7 lays the land's marks on the answered table, a preview that does
    not bake the land the shipped ones; a new closed edge has none: the side pass composes it fine). Returns the number marked."""
    n = 0
    for record in edges:
        for k in MARKS:
            record.pop(k, None)
        if record.get("kind") == "closed" and record.get("key") in marks:
            record.update(marks[record["key"]])
            n += 1
    return n


def carry(argv):
    """`carry BASE TABLE OUT`: the marks of the marked table BASE (data/world/edges.json.gz) carried onto the edge step's TABLE, written
    to OUT (tools/preview_bake.sh: an edge step without a land bake). Exit 0 written, 2 usage or an unreadable file."""
    if len(argv) != 3:
        print("usage: python3 -m bake.coarse_plan.coarse_bodies carry BASE.json.gz TABLE.json.gz OUT.json.gz", file=sys.stderr)
        return 2
    base_path, table_path, out = argv
    try:
        with gzip.open(base_path, "rt", encoding="utf-8") as handle:
            base = json.load(handle)
        with gzip.open(table_path, "rt", encoding="utf-8") as handle:
            table = json.load(handle)
    except (OSError, ValueError) as error:
        print("coarse_bodies carry: %s" % error, file=sys.stderr)
        return 2
    n = lay_marks(table["edges"], marks_of(base["edges"]))
    write_marked(table, out)
    print("coarse_bodies carry: the coarse marks of %d closed edges carried from %s into %s" % (n, base_path, out))
    return 0


def main(argv=None):
    import argparse
    argv = sys.argv[1:] if argv is None else argv
    if argv[:1] == ["carry"]:
        return carry(argv[1:])
    here = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    parser = argparse.ArgumentParser(description="the coarse pass over data/world/edges.json.gz: a report (and, with --masses, masses.json)")
    parser.add_argument("--map", required=True)
    parser.add_argument("--edges", required=True)
    parser.add_argument("--heights", required=True)
    parser.add_argument("--overlays", default=os.path.join(here, "data", "overlays"))
    parser.add_argument("--report", default=None)
    parser.add_argument("--masses", default=None)
    args = parser.parse_args(argv)
    with open(args.heights, encoding="utf-8") as handle:
        floors = {rid: r["floor"] for rid, r in json.load(handle)["rooms"].items()}
    table = read_edges(args.edges)
    world = load_world(args.map, floors, args.overlays, table.get("world"), *landform_field.hill_and_dry(os.path.dirname(os.path.abspath(args.edges))))
    result = plan(world, table["edges"])
    text = report_text(result, table["edges"])
    print(text)
    if args.report:
        with open(args.report, "w", encoding="utf-8") as handle:
            handle.write(text)
    if args.masses:
        with open(args.masses, "w", encoding="utf-8") as handle:
            handle.write(json.dumps({"schema": 1, "columns": MASS_COLUMNS, "cells": result["masses"]}, separators=(",", ":")))
    return 0


def coarse_plan(map_path, edges_table, floors, overlays_dir, out_dir, edges_digest):
    """extras() (world_bake.fine_field_stage), kept: masses.json and the marked edges.json.gz written into `out_dir`, (ridge
    records, report) returned."""
    return call_cache.kept("coarse_bodies", [floors, edges_digest],
                           [os.path.join(out_dir, "masses.json"), os.path.join(out_dir, "edges.json.gz")],
                           lambda: extras(map_path, edges_table, floors, overlays_dir, out_dir),
                           call_cache.roots(map_path=map_path, overlays_dir=overlays_dir, out_dir=out_dir))


if __name__ == "__main__":
    raise SystemExit(main())
