"""The feature catalogue's land features for the planes-and-faces stage (the catalogue's step 3: land-shaping features in the bake).

  tools/land_features.py [--map=MAP] [--features=FILE] [--rooms=ID,ID,...] [--sure-only] [--out=FILE]

The catalogue (tools/feature_catalogue.py -> data/world/features.json.gz) lists what the rooms' words, exits and zone call for; its
`layer: land` entries shape the height field. Rules: docs/tasks/archive/height-field/features.md "How the bake would use it" and the
coordinator's answer of 2026-10-20: tools/side_facts.py owns every compass side that has a side fact; the catalogue adds only what
side_facts does not cover, under the same rules as the stage's side strips (never on a stand area, a walk or water; the clearance
cone over other rooms, 1.5 a unit; faces at most a cell wide; no edge along a cell line: the foot wanders).

  - trust: `sure`; `candidate` only for a room the sides reader has not read (listed in the report); never `doubted`.
  - the walk wins (K7): nothing on a side a walked compass exit crosses, but a stated drop toward the room below, an order of at most
    a storey (side_facts.walked_order, the same rule).

Two outputs, so the stage needs no rule of its own:

  A. `walls`: side facts in side_facts.py's format for the compass sides side_facts.py has no fact on: cliffs and drops, a cleft's
     rims (a cleft `here`: walls up on `rims`, else the two sides across the walked axis) and a pass's rims. The stage merges them
     into planes_faces.SIDE_FACTS before room_planes.solve() (one line: merge_walls()); its orders (a side another room shares) and
     its strips (a free side) then do the rest by their own rules. Call fit_to_bake(lf, inputs) first, with the stage's surface
     inputs: no feature on a bridge deck, none on a side meeting another room's walked side. A wall on a side next to a walked side (a cleft's or a ravine's
     rims along the way through it) goes in marked `walked` and `order_only`: room_planes orders it, the stage draws no strip
     (its strip's ends would ease past the corner onto the walk: 8 walked cliffs, 2026-10-20), and B draws it.
  B. `shapes`: what a side fact cannot say, as soft targets per tile (tile_targets(), weight and value per point like the stage's
     side_w/side_t; measure() after the solve):
       trench -- a cleft on a compass side, size d deep and size w wide: on a free side out from the foot and back up (the far rim);
                 on a side another room shares a groove between the two stand areas (no order: the far rim is not lower);
       ledge  -- a shelf at the room's floor against its higher side (the side named, else the unwalked side whose land stands
                 highest), the face rising behind it;
       corner -- a cliff, drop or cleft on a diagonal side: the land beyond that corner of the room's cell, up or down.
       wall   -- A's walls beside a walk on a free side, their ends stopping at a walked corner (easing inside the side);
       flank  -- a wall up on a side a walk crosses (a cliff's, a cleft rim's): a ridge about the side's line on both flanks of the
                 walk, at full height, the walk passing between rock shoulders (FEAT.91 package 9, the "gate");
     no shape eases past a corner onto a walked side, and a corner beside a walked side is skipped.
  A trench or a flank on a walked side (`bridge`) keeps the walk's tube and BRIDGE_SHOULDER either side of it: the path crosses a
  cleft on a natural bridge, its faces cut down either side (FEAT.91 package 9: the 327 clefts once skipped on walked sides).
  A cleft `here` with no rims named and no walked axis takes the room's closed sides (no exit) as its rims (closed_sides()).
  A wall beside a walk of CUT_RIM_LEAST or more is marked `cut_rim`: tools/word_cliffs.py cuts it as a real face (its walks kept),
  not only the strip drawn here (the 709 rims once drawn as strips only).

Deterministic and uncached: it re-runs cleanly when the catalogue grows (the A1/A2 readings)."""
from __future__ import annotations

import collections
import gzip
import json
import math
import os

from bake.shared import exit_rule
from bake.shared import paths as store_paths
from bake.shared.grid import UNIT
from bake.land import face_line  # (the one natural face line: the feet below wander on it, as the stage's strips' do)
from bake.surface import surface_plates
from bake.shared import noise, vocab

ROOT = store_paths.ROOT

LETTER = vocab.letters(4)
DIAGONAL = {"northeast": (1, 1), "northwest": (-1, 1), "southeast": (1, -1), "southwest": (-1, -1)}
ENDS = {k: "we" if k in "ns" else "sn" for k in "nsew"}  # the sides at a side's two ends (along 0 and along 1)
SOURCE_RANK = {"hand": 5, "exit": 4, "sides": 3, "reading": 2, "zone": 1, "description": 0}
TRUST_RANK = {"sure": 2, "candidate": 1}
ANGLE = {"cliff": (84.0, 6.0), "drop": (75.0, 6.0), "cleft": (80.0, 6.0), "pass": (60.0, 6.0), "ledge": (80.0, 4.5)}
CLEFT_MOST = 20.0               # units: a cleft's wall or depth at most
PASS_MOST = 8.0                 # units: a pass's rims at most over the floor (the zone source sizes them from loose words)
TRENCH_W = (3.0, 12.0)          # units: a trench's width at least and at most
LEDGE_SHELF = 3.0               # units: the shelf at the floor before the face (planes_faces.LEDGE_DEPTH)
LEDGE_WALL = 6.0                # units: the face over the shelf at least (planes_faces.LEDGE_WALL)

# the stage's strip rules (bake/planes/planes_faces.py, the side facts' constants of 2026-10-20), kept equal by hand
FOOT_IN = 1.0                   # SIDE_FOOT_IN
DEPTH = (8.0, 16.0)             # SIDE_DEPTH
FACE_MOST = 16.0                # SIDE_FACE_MOST: a face at most a cell wide
REACH_MOST = 32.0               # SIDE_REACH_MOST
END = 0.3                       # SIDE_END
LOOK = 10.0                     # SIDE_LOOK
CONE = 1.5                      # SIDE_CONE
CLEAR = 3.5                     # SIDE_CLEAR (points)
W_SHAPE = 6.0                   # W_SIDE
MET = 0.7                       # SIDE_MET
GROOVE_HALF = 4.0               # units: a groove on a shared side at most this either side of the cell edge (the two rooms' bands)
BRIDGE_SHOULDER = (0.5, 1.5)    # points off the walk's tube over which a bridged trench or a flank comes in whole (a natural bridge
                                # about 6-7 units wide over the tube: 3 points or more, the blade rule's least)
FLANK_HALF = 4.0                # units: a flank's ridge either side of the side's line (as a groove's on a shared side)
CUT_RIM_LEAST = 6.0             # units: a wall beside a walk this high or more is cut as a face (word_cliffs.HEIGHT_LEAST)


# ------------------------------------------------------------------------------------------------------------------- the catalogue
def load_catalogue(path):
    with gzip.open(path, "rt") if path.endswith(".gz") else open(path) as fh:
        return json.load(fh)


def size_of(e, *dims):
    s = e.get("size") or {}
    for d in dims:
        if s.get(d):
            return float(s[d])
    return ANGLE[e["kind"]][1]


def closed_sides(room):
    """The compass letters a room has no exit by at all (no way, no door, no climb): the sides a cleft's rims may stand on."""
    exs = room.get("exs") or {}
    if isinstance(exs, str):
        exs = eval(exs)                                              # pandora_match keeps them as Python reprs
    return [letter for letter in "nesw" if letter not in exs]


def build(map_path, features_path=None, side_facts=None, mm=None, read=None, use_candidates=True, canyons=None):
    """{"walls": {room id str: {letter: fact}}, "shapes": {room id str: [shape]}, "report"}. `side_facts`: the stage's SIDE_FACTS
    (tools/side_facts.py): its sides are left alone. `canyons`: the canyon members (None: the world's land objects,
    landform_field.canyon_rooms()), whose clefts are their body's walls (bake/planes/canyon_planes.py, FEAT.227 R2), never a catalogue cleft. A wall fact has side_facts.py's fields (way, height, angle, kind, source, basis,
    quote, sentence, height_why; walked for an order down a walked side) and `land_feature`, `trust`."""
    from bake.inputs import pandora_match as pm
    from bake.side_plan import side_facts as sf
    features_path = features_path or os.path.join(ROOT, "data", "world", "features.json.gz")
    side_facts = side_facts or {}
    if mm is None:
        mm = pm.load_mmapper(map_path)
    if read is None:
        raise ValueError("land_features.build() needs read, the ids whose sides reading is stored (feature_catalogue.sides_read_ids())")
    cat = load_catalogue(features_path)
    if canyons is None:
        from bake.land import landform_field
        canyons = landform_field.canyon_rooms(landform_field.load())
    counts = collections.Counter()
    candidates = []
    walls = collections.defaultdict(dict)
    shapes = collections.defaultdict(dict)          # room -> {slot: shape}; slot: a letter, a diagonal, "ledge"

    def offer(store, rid, slot, item, rank, what):
        old = store[rid].get(slot)
        if old is None or rank > old["_rank"]:
            if old is not None:
                counts["%s: lost to a stronger entry there" % old["_what"]] += 1
            item["_rank"], item["_what"] = rank, what
            store[rid][slot] = item
        else:
            counts["%s: lost to a stronger entry there" % what] += 1

    for key, room in sorted(cat["rooms"].items()):
        i = room["id"]
        if i not in mm:
            counts["room not in the map"] += 1
            continue
        rid = str(i)
        walked = sf.walked_sides(mm[i], mm)
        deaths = sf.death_sides(mm[i], mm)
        have = side_facts.get(rid, {})
        desc = mm[i].get("desc", "")
        for e in room["features"]:
            if e.get("layer") != "land":
                continue
            kind, trust, side = e["kind"], e.get("trust"), e.get("side")
            if trust == "doubted":
                counts["%s doubted (never)" % kind] += 1
                continue
            if trust == "candidate":
                if not use_candidates:
                    counts["%s candidate (candidates off)" % kind] += 1
                    continue
                if i in read:
                    counts["%s candidate in a read room (not used)" % kind] += 1
                    continue
            elif trust != "sure":
                counts["%s trust %s (not used)" % (kind, trust)] += 1
                continue
            rank = (TRUST_RANK[trust], SOURCE_RANK.get(e["source"], 0), float(e.get("confidence") or 0))
            quote = e.get("quote", "")
            base = {"source": "catalogue " + e["source"], "basis": e.get("basis", ""), "quote": quote,
                    "sentence": sf.sentence_of(desc, quote)[:200], "land_feature": kind, "trust": trust, "seed": e.get("seed")}
            took = 0

            def shape(slot, item, what):
                if slot in LETTER.values() and slot in have:
                    counts["%s: side_facts.py has the side" % what] += 1
                    return False
                item.setdefault("walked", sorted(walked))
                offer(shapes, rid, slot, dict(base, **item), rank, what)
                return True

            def wall(letter, way, h, what):
                """A wall or drop on a compass side, for SIDE_FACTS; False when the side is side_facts.py's or the walk's."""
                if letter in have:
                    counts["%s: side_facts.py has the side" % what] += 1
                    return False
                fact = dict(base, way=way, height=round(h, 1), angle=ANGLE[kind][0], kind=kind, height_why=e.get("size_why", ""))
                if letter in deaths:
                    counts["%s on a death step (the fall's lip)" % what] += 1
                    return False
                if letter in walked and way == "up":
                    # the peak a trail bends round, or a cleft's rim across the way: the walk keeps its tube and the wall stands on its
                    # two flanks at full height (FEAT.91 package 9), not across the way (K7) nor nowhere
                    counts["%s on a walked side: flanks beside the walk" % what] += 1
                    return shape(letter, {"shape": "flank", "side": letter, "way": "up", "height": round(h, 1), "angle": ANGLE[kind][0],
                                          "bridge": True}, what + " flanks")
                if letter in walked and not sf.walked_order(fact, counts, what):
                    return False
                if not fact.get("walked") and set(ENDS[letter]) & walked:
                    # a side beside a walk (a cleft's or a ravine's rims along the way through it): the stage's strip eases its ends
                    # out past the corners, onto the walked side (a cliff letter across the walk); drawn here instead, its ends
                    # stopping at the walked corner (tile_targets)
                    # (tile_targets); its order toward a room across the side stays the stage's: the fact goes into SIDE_FACTS marked
                    # `walked` (room_planes orders it, the stage draws no strip for it) and `order_only`
                    counts["%s: beside a walk (order in SIDE_FACTS, strip here)" % what] += 1
                    rim = dict(fact, walked=True, order_only=True)
                    if way == "up" and h >= CUT_RIM_LEAST and trust == "sure":
                        rim["cut_rim"] = True                # tools/word_cliffs.py cuts it as a real face (FEAT.91 package 9)
                        counts["%s: beside a walk, cut as a face" % what] += 1
                    offer(walls, rid, letter, rim, rank, what)
                    return shape(letter, {"shape": "wall", "side": letter, "way": way, "height": round(h, 1), "angle": ANGLE[kind][0]},
                                 what + " beside a walk")
                offer(walls, rid, letter, fact, rank, what)
                return True

            if kind in ("cliff", "drop"):
                way = e.get("way") or ("down" if kind == "drop" else None)
                if side in ("here", "up", "down"):
                    counts["%s %s (not used: the exits make it)" % (kind, side)] += 1
                    continue
                if way not in ("up", "down"):
                    counts["%s with no way said (not used)" % kind] += 1
                    continue
                h = min(size_of(e, "h", "d"), CLEFT_MOST if side in DIAGONAL else 40.0)
                if side in LETTER:
                    took = wall(LETTER[side], way, h, "%s %s" % (kind, way))
                elif side in DIAGONAL:
                    took = shape(side, {"shape": "corner", "corner": DIAGONAL[side], "way": way, "height": round(h, 1),
                                        "angle": ANGLE[kind][0]}, "%s on a diagonal" % kind)
                else:
                    counts["%s on side %s (not used)" % (kind, side)] += 1
                    continue
            elif kind == "cleft":
                if rid in canyons:
                    counts["cleft on a canyon member: its body's walls"] += 1
                    continue
                d = min(size_of(e, "d", "h"), CLEFT_MOST)
                w = min(max(float((e.get("size") or {}).get("w") or 3.0), TRENCH_W[0]), TRENCH_W[1])
                if side == "here":
                    rims = [LETTER[s] for s in e.get("rims") or [] if s in LETTER]
                    if not rims and walked and all(l in "ns" for l in walked):
                        rims = list("ew")
                    elif not rims and walked and all(l in "ew" for l in walked):
                        rims = list("ns")
                    if not rims:
                        # the room's closed sides (no exit at all) are the cleft's rims: two or more the cleft's walls, one a wall
                        rims = [l for l in closed_sides(mm[i]) if l not in walked]
                        if not rims:
                            counts["cleft here: no rims named, no walked axis and no closed side (not used)"] += 1
                            continue
                        counts["cleft here: its closed sides as rims (%s)" % ("walls" if len(rims) > 1 else "a wall")] += 1
                    for letter in rims:
                        took += wall(letter, "up", d, "cleft rim")
                elif side in LETTER:
                    letter = LETTER[side]
                    item = {"shape": "trench", "side": letter, "way": "down", "height": round(d, 1), "width": round(w, 1),
                            "angle": ANGLE["cleft"][0]}
                    if letter in walked:
                        # the path crosses the cleft on a natural bridge: the trench either side of the walk (FEAT.91 package 9)
                        counts["cleft on a walked side: the path on a natural bridge"] += 1
                        item["bridge"] = True
                    took = shape(letter, item, "cleft trench")
                elif side in DIAGONAL:
                    took = shape(side, {"shape": "corner", "corner": DIAGONAL[side], "way": "down", "height": round(d, 1),
                                        "angle": ANGLE["cleft"][0]}, "cleft on a diagonal")
                else:
                    counts["cleft on side %s (not used)" % side] += 1
                    continue
            elif kind == "pass":
                h = min(size_of(e, "h"), PASS_MOST)
                for letter in [LETTER[s] for s in e.get("rims") or [] if s in LETTER]:
                    if letter in walked:
                        counts["pass: a rim a walk crosses (skipped)"] += 1
                        continue
                    took += wall(letter, "up", h, "pass rim")
            elif kind == "ledge":
                letter = LETTER.get(side)
                if letter and letter in walked:
                    counts["ledge on a walked side (skipped)"] += 1
                    continue
                took = shape("ledge", {"shape": "ledge", "side": letter, "walked": sorted(walked), "way": "up",
                                       "height": round(max(LEDGE_WALL, size_of(e, "h")), 1), "shelf": LEDGE_SHELF,
                                       "angle": ANGLE["ledge"][0]}, "ledge")
            else:
                counts["%s (not a land kind here)" % kind] += 1
                continue
            if took and trust == "candidate":
                candidates.append({"room": i, "name": room.get("name"), "kind": kind, "side": side, "source": e["source"],
                                   "quote": quote[:100]})
    for store in (walls, shapes):
        for by in store.values():
            for item in by.values():
                item.pop("_rank", None)
                item.pop("_what", None)
    walls = {k: v for k, v in walls.items() if v}
    shapes = {k: sorted(v.values(), key=lambda s: (s["shape"], str(s.get("side")), str(s.get("corner")))) for k, v in shapes.items() if v}
    report = {"features": os.path.relpath(features_path, ROOT) if features_path.startswith(ROOT) else features_path,
              "catalogue_counts": {k: cat.get("counts", {}).get(k) for k in ("entries", "layer land", "trust sure", "trust candidate")},
              "rooms_read": len(read), "walls": sum(len(v) for v in walls.values()), "wall_rooms": len(walls),
              "walls_by_kind": dict(collections.Counter(f["land_feature"] for v in walls.values() for f in v.values())),
              "shapes": dict(collections.Counter(s["shape"] for v in shapes.values() for s in v)), "shape_rooms": len(shapes),
              "counts": dict(sorted(counts.items())), "candidates_used": len(candidates), "candidates": candidates}
    return {"walls": walls, "shapes": shapes, "report": report}


def _shared_side(ra, rb):
    """planes_faces.shared_side: the letter of a's side toward b if the rects (w, s, ww, hh cells) share a stretch of side."""
    aw, as_, aww, ahh = ra
    bw, bs, bww, bhh = rb
    e = 1e-6
    oy = min(as_ + ahh, bs + bhh) - max(as_, bs)
    ox = min(aw + aww, bw + bww) - max(aw, bw)
    if abs((aw + aww) - bw) < e and oy > e:
        return "e"
    if abs(aw - (bw + bww)) < e and oy > e:
        return "w"
    if abs((as_ + ahh) - bs) < e and ox > e:
        return "n"
    if abs(as_ - (bs + bhh)) < e and ox > e:
        return "s"
    return None


def fit_to_bake(lf, rooms, bridges=None):
    """Once before merge_walls(), with the stage's surface inputs (or its rooms and bridge ids): no land feature on a bridge deck (a
    natural bridge's "fissure" is under it, not its rims), and none on a side that meets a side another room walks (a face there
    is a face against that walk: 17898's rims beside 13811's and 13813's walks into the fissure; 14720, a miniature in 14875's
    cell, against 14876's walk; 2026-10-20). Rooms across a side are the stage's pairs (the same rects and rule). Changes lf in
    place; returns the counts (also lf["report"]["fit_to_bake"])."""
    bridges = {str(b) for b in bridges or ()}
    walks = {}
    for k, v in rooms.items():
        walks[str(k)] = {LETTER[d] for d, ts, fl in v.get("exits") or [] if d in LETTER and ts and exit_rule.is_exit(fl)
                         and "CLIMB" not in fl}
    wanted = set(lf["walls"]) | set(lf["shapes"])
    ids = sorted(str(k) for k in rooms)
    across = collections.defaultdict(list)
    cells = collections.defaultdict(list)
    for k in ids:
        w_, s_, ww, hh = rooms[k]["rect"]
        for cx in range(int(math.floor(w_)), int(math.ceil(w_ + ww)) + 1):
            for cy in range(int(math.floor(s_)), int(math.ceil(s_ + hh)) + 1):
                cells[(cx, cy)].append(k)
    for a in wanted:
        if a not in rooms:
            continue
        w_, s_, ww, hh = rooms[a]["rect"]
        near = set()
        for cx in range(int(math.floor(w_)) - 1, int(math.ceil(w_ + ww)) + 2):
            for cy in range(int(math.floor(s_)) - 1, int(math.ceil(s_ + hh)) + 2):
                near.update(cells.get((cx, cy), ()))
        for b in near:
            if b != a:
                la = _shared_side(rooms[a]["rect"], rooms[b]["rect"])
                if la:
                    across[(a, la)].append(b)
    counts = collections.Counter()
    meets = {"e": "w", "w": "e", "n": "s", "s": "n"}

    def against_a_walk(rid, letter):
        return any(meets[letter] in walks.get(o, ()) for o in across.get((rid, letter), ()))

    for rid in list(lf["walls"]):
        if rid in bridges:
            counts["walls on a bridge deck (dropped)"] += len(lf["walls"].pop(rid))
            continue
        for letter in list(lf["walls"][rid]):
            if not lf["walls"][rid][letter].get("walked") or lf["walls"][rid][letter].get("order_only"):
                if against_a_walk(rid, letter):
                    del lf["walls"][rid][letter]
                    counts["walls meeting another room's walked side (dropped)"] += 1
        if not lf["walls"][rid]:
            del lf["walls"][rid]
    for rid in list(lf["shapes"]):
        if rid in bridges:
            counts["shapes on a bridge deck (dropped)"] += len(lf["shapes"].pop(rid))
            continue
        keep = []
        for x in lf["shapes"][rid]:
            # a bridged trench or a flank stands on a walked side by design: the walk across it keeps its tube (tile_targets())
            if x.get("side") in OPP_OK and against_a_walk(rid, x["side"]) and not x.get("bridge"):
                counts["shapes meeting another room's walked side (dropped)"] += 1
            else:
                keep.append(x)
        if keep:
            lf["shapes"][rid] = keep
        else:
            del lf["shapes"][rid]
    lf["report"]["fit_to_bake"] = dict(counts)
    lf["report"]["walls_kept"] = sum(len(v) for v in lf["walls"].values())
    lf["report"]["shapes_kept"] = dict(collections.Counter(x["shape"] for v in lf["shapes"].values() for x in v))
    return dict(counts)


OPP_OK = ("n", "e", "s", "w")


def merge_walls(side_facts, walls):
    """Hook A: the catalogue's walls into the stage's SIDE_FACTS (before room_planes.solve()), never over a side it has."""
    n = 0
    for rid, by in walls.items():
        have = side_facts.setdefault(rid, {})
        for letter, f in by.items():
            if letter not in have:
                have[letter] = f
                n += 1
    return n


# ------------------------------------------------------------------------------------------------------------------ one tile's land
def _dilate(mask, k):
    import numpy as np
    out = mask.copy()
    for _ in range(k):
        g = out.copy()
        g[1:, :] |= out[:-1, :]
        g[:-1, :] |= out[1:, :]
        g[:, 1:] |= out[:, :-1]
        g[:, :-1] |= out[:, 1:]
        out = g
    return out


def _dist_points(mask, most):
    """planes_faces.dist_points: rings of 4-neighbours from a mask, up to `most` points."""
    import numpy as np
    d = np.full(mask.shape, float(most))
    grown = mask.copy()
    d[grown] = 0.0
    for k in range(1, most):
        grown = _dilate(grown, 1)
        d = np.where(grown & (d >= most), float(k), d)
    return d


def tile_targets(shapes, ctx):
    """Hook B: the soft targets of the catalogue's shapes over one tile's window, by the stage's strip rules.

    ctx (the stage's names): reg_ids (the tile's rooms), rooms {id: {"rect": (w, s, ww, hh) cells, "cx", "cy"}}, planes {id: (h, gx,
    gy)}, ex, ny (each window point's place in cells, east and north), owner (plate index a point's stand area is, else -1), oid
    {plate index: room id}, plates (C.plates: "ci", "cj", "reach", "f", "tilt", ...), plate_index {room id: plate index}, kidx (the
    window's plate indices), win (j0, j1, i0, i1), land (the window's land before: a wall never digs it, a drop never raises it),
    walk (bool: the walk tube), wet (bool: water), shared {room id: letters another room shares}, keep (bool, optional: points the
    stage's own targets hold -- face bands, shelves, side strips -- which this leaves alone).
    Returns (w, t, recs): weights (0 = no target) and absolute heights per point, and a record per shape (with "_probe" for
    measure())."""
    import numpy as np
    owner, land = ctx["owner"], ctx["land"]
    H, W = owner.shape
    ex, ny = ctx["ex"], ctx["ny"]
    j0, _j1, i0, _i1 = ctx["win"]
    rooms, planes = ctx["rooms"], ctx["planes"]
    w_out = np.zeros((H, W))
    t_out = np.zeros((H, W))
    recs = []
    free = (owner < 0) & ~ctx["wet"]
    if ctx.get("keep") is not None:
        free &= ~ctx["keep"]
    walk_d = _dist_points(ctx["walk"], int(CLEAR) + 1)
    walk_fade = noise.smoothstep(0.5, CLEAR, walk_d)
    # a bridged shape (a trench or a flank on a walked side) comes in whole BRIDGE_SHOULDER off the tube: a natural bridge, its faces
    # cut down (up) either side, not a broad ramp
    bridge_fade = noise.smoothstep(BRIDGE_SHOULDER[0], BRIDGE_SHOULDER[1], walk_d)
    others_cache = {}
    lines = {}          # face_line.line_by(): the natural face line by side letter, made once a tile

    def line_of(L):
        return face_line.line_by(lines, ex, ny, L)

    def pv(i, x, y):
        f, gx, gy = planes[i]
        r = rooms[i]
        return f + gx * (x - r["cx"]) * 16.0 + gy * (y - r["cy"]) * 16.0

    def side_frame(r, L):
        w_, s_, ww, hh = r["rect"]
        if L in "ns":
            along = (ex - w_) / ww
            out = ((s_ - ny) if L == "s" else (ny - (s_ + hh))) * 16.0
            return along, out, (r["cx"], s_ if L == "s" else s_ + hh), ww * 16.0
        along = (ny - s_) / hh
        out = ((w_ - ex) if L == "w" else (ex - (w_ + ww))) * 16.0
        return along, out, (w_ if L == "w" else w_ + ww, r["cy"]), hh * 16.0

    def cone_clip(t_, sel, way, k_i, base_f):
        """The clearance cone of the other rooms' stand areas: the land rises at most CONE a unit over their planes (falls under)."""
        ys_, xs_ = np.nonzero(sel)
        if not len(ys_):
            return t_
        ya, yb, xa, xb = int(ys_.min()), int(ys_.max()) + 1, int(xs_.min()), int(xs_.max()) + 1
        Xc, Yc = np.meshgrid(np.arange(xa, xb), np.arange(ya, yb))
        cone = np.full(Xc.shape, np.inf if way == "up" else -np.inf)
        for k_o in ctx["kidx"]:
            if k_o == k_i:
                continue
            p_o = ctx["plates"][k_o]
            cx0, cy0 = p_o["ci"] - i0, p_o["cj"] - j0
            rr_ = p_o["reach"] / UNIT + 8.0
            if cx0 < xa - rr_ or cx0 > xb + rr_ or cy0 < ya - rr_ or cy0 > yb + rr_:
                continue
            dx_, dy_ = (Xc - cx0) * UNIT, -(Yc - cy0) * UNIT
            sd_ = np.maximum(surface_plates.plate_sd(p_o, dx_, dy_), 0.0)
            v_ = surface_plates.plate_plane(p_o, dx_, dy_)
            cone = np.minimum(cone, v_ + CONE * sd_) if way == "up" else np.maximum(cone, v_ - CONE * sd_)
        sub = (slice(ya, yb), slice(xa, xb))
        t_ = t_.copy()
        t_[sub] = np.minimum(t_[sub], np.maximum(cone, base_f)) if way == "up" else np.maximum(t_[sub], np.minimum(cone, base_f))
        return t_

    def others_near(k_i):
        if k_i not in others_cache:
            m = (owner >= 0) & (owner != k_i)
            others_cache[k_i] = noise.smoothstep(0.5, CLEAR, _dist_points(m, int(CLEAR) + 1))
        return others_cache[k_i]

    def stands_beyond(i, k_i, mask, base_f, hgt, way, mid):
        """The rooms standing where the shape would hold the land, not over its top (under its foot): the layout put them there."""
        there = []
        for k_o in np.unique(owner[mask & (owner >= 0) & (owner != k_i)]):
            o_id = ctx["oid"].get(int(k_o))
            if o_id is None or o_id not in planes:
                continue
            v_o = pv(o_id, *mid)
            if (v_o < base_f + MET * hgt) if way == "up" else (v_o > base_f - MET * hgt):
                there.append(o_id)
        return there

    def put(rec, sel, t_, k_i, probe, base_f, fade_end=None, bridge=False):
        wgt = W_SHAPE * others_near(k_i) * (bridge_fade if bridge else walk_fade)
        if fade_end is not None:
            wgt = wgt * fade_end
        sel = sel & (wgt > 0) & free
        better = sel & ((w_out == 0) | ((t_ > t_out) if rec["way"] == "up" else (t_ < t_out)))
        w_out[better], t_out[better] = np.maximum(wgt[better], w_out[better]), t_[better]
        rec["points"] = int(sel.sum())
        rec["floor_at_side"] = round(float(base_f), 2)
        rec["_probe"] = probe & sel
        recs.append(rec)

    for i in ctx["reg_ids"]:
        if i not in planes or i not in shapes:
            continue
        r = rooms[i]
        k_i = ctx["plate_index"].get(i, -1)
        sh_i = ctx["shared"].get(i, set())
        for s in shapes[i]:
            rec = {"room": i, "shape": s["shape"], "kind": s["land_feature"], "way": s["way"], "height": s["height"],
                   "trust": s["trust"], "quote": s["quote"][:100]}
            hgt = float(s["height"])
            wf = min(max(hgt / math.tan(math.radians(min(s["angle"], 84.0))), UNIT), FACE_MOST)
            if s["shape"] == "corner":
                w_, s_, ww, hh = r["rect"]
                sx, sy = s["corner"]
                if {"e" if sx > 0 else "w", "n" if sy > 0 else "s"} & set(s.get("walked") or ()):
                    rec["side"] = "corner %+d%+d" % (sx, sy)
                    rec["skipped"] = "beside a walked side"
                    recs.append(rec)
                    continue
                cxr, cyr = (w_ + ww if sx > 0 else w_), (s_ + hh if sy > 0 else s_)
                dx = (ex - cxr) * 16.0 * sx                   # units beyond the corner, east (west) and north (south)
                dy = (ny - cyr) * 16.0 * sy
                # the two sides' feet on the natural face line (bake/land/face_line.py), meeting where the lines cross at the corner
                o = np.minimum(dx - line_of("e" if sx > 0 else "w"), dy - line_of("n" if sy > 0 else "s")) + FOOT_IN
                depth = float(np.clip(6.0 + hgt, *DEPTH))
                reach = min(wf + depth, REACH_MOST)
                sel = (o >= 0.0) & (np.maximum(dx, dy) <= reach + 4.0)
                rec["side"] = "corner %+d%+d" % (sx, sy)
                mid = (cxr, cyr)
                base_f = pv(i, *mid)
                bump = np.clip(o / wf, 0.0, 1.0) * (1.0 - noise.smoothstep(reach - 4.0, reach, np.maximum(dx, dy)))
                t_ = np.maximum(land, base_f + hgt * bump) if s["way"] == "up" else np.minimum(land, base_f - hgt * bump)
                there = stands_beyond(i, k_i, (o >= 0.0) & (o <= wf + LOOK) & (np.maximum(dx, dy) <= wf + LOOK), base_f, hgt, s["way"], mid)
                if there:
                    rec["skipped"] = "a room stands beyond: " + ",".join(sorted(there))
                    recs.append(rec)
                    continue
                probe = (o >= wf + 1.0) & (o <= wf + 4.0)
                put(rec, sel, cone_clip(t_, sel, s["way"], k_i, base_f), k_i, probe, base_f)
                continue
            L = s.get("side")
            if s["shape"] == "ledge" and not L:
                w_, s_, ww, hh = r["rect"]
                best = None
                for l in "nesw":
                    if l in s["walked"]:
                        continue
                    ox, oy = {"n": (0, hh / 2 + 0.4), "s": (0, -hh / 2 - 0.4), "e": (ww / 2 + 0.4, 0), "w": (-ww / 2 - 0.4, 0)}[l]
                    d2 = (ex - (r["cx"] + ox)) ** 2 + (ny - (r["cy"] + oy)) ** 2   # the window's land at that place
                    j_, i_ = np.unravel_index(int(np.argmin(d2)), d2.shape)
                    v = float(land[j_, i_]) - planes[i][0]
                    if best is None or v > best[0]:
                        best = (v, l)
                L = best[1] if best and best[0] > 1.0 else None
                if not L:
                    rec["skipped"] = "no unwalked side with higher land"
                    recs.append(rec)
                    continue
            rec["side"] = L
            along, out, mid, run = side_frame(r, L)
            base_f = pv(i, *mid)
            wob = line_of(L)          # the foot on the natural face line (bake/land/face_line.py)
            e_ = max(END * run, hgt, 4.0) / run
            # the ends ease out past the corners (no cut-off end), but an end at a walked side stops at its corner, easing inside
            w0, w1 = (c in (s.get("walked") or ()) for c in ENDS[L])
            lo = noise.smoothstep(0.0, min(e_, 0.45), along) if w0 else noise.smoothstep(-e_, 0.0, along)
            hi = (1.0 - noise.smoothstep(1.0 - min(e_, 0.45), 1.0, along)) if w1 else (1.0 - noise.smoothstep(1.0, 1.0 + e_, along))
            taper = lo * hi
            inside = (along >= (0.0 if w0 else -e_)) & (along <= (1.0 if w1 else 1.0 + e_))
            if s["shape"] == "wall":
                if L in sh_i:
                    rec["skipped"] = "a room shares the side (its order is the stage's)"
                    recs.append(rec)
                    continue
                o = out + FOOT_IN - wob
                depth = DEPTH[1] if hgt >= 14.0 else float(np.clip(6.0 + hgt, *DEPTH))
                end_ = min(wf + depth, REACH_MOST)
                sel = inside & (o >= 0.0) & (o <= end_)
                ramp = np.clip(o / wf, 0.0, 1.0) * taper
                t_ = np.maximum(land, base_f + hgt * ramp) if s["way"] == "up" else np.minimum(land, base_f - hgt * ramp)
                there = stands_beyond(i, k_i, inside & (o >= 0.0) & (o <= wf + LOOK), base_f, hgt, s["way"], mid)
                if there:
                    rec["skipped"] = "a room stands beyond: " + ",".join(sorted(there))
                    recs.append(rec)
                    continue
                probe = (o >= wf + 1.0) & (o <= wf + 4.0) & (along >= 0.2) & (along <= 0.8)
                put(rec, sel, cone_clip(t_, sel, s["way"], k_i, base_f), k_i, probe, base_f, 1.0 - noise.smoothstep(end_ - 4.0, end_, o))
                continue
            if s["shape"] == "ledge":
                if L in sh_i:
                    rec["skipped"] = "the higher side is another room's (its face holds the shelf)"
                    recs.append(rec)
                    continue
                o = out + FOOT_IN - wob - s["shelf"]           # 0 at the face's foot, the shelf before it
                depth = float(np.clip(6.0 + hgt, *DEPTH))
                end_ = min(wf + depth, REACH_MOST)
                sel = inside & (o >= -s["shelf"]) & (o <= end_)
                t_ = np.maximum(land, base_f + hgt * np.clip(o / wf, 0.0, 1.0) * taper)
                t_ = np.where(o < 0.0, base_f, t_)            # the shelf itself at the floor
                there = stands_beyond(i, k_i, inside & (o >= 0.0) & (o <= wf + LOOK), base_f, hgt, "up", mid)
                if there:
                    rec["skipped"] = "a room stands beyond: " + ",".join(sorted(there))
                    recs.append(rec)
                    continue
                probe = (o >= wf + 1.0) & (o <= wf + 4.0) & (along >= 0.2) & (along <= 0.8)
                put(rec, sel, cone_clip(t_, sel, "up", k_i, base_f), k_i, probe, base_f, 1.0 - noise.smoothstep(end_ - 4.0, end_, o))
                continue
            if s["shape"] == "flank":
                # a ridge about the side's line, both flanks of the walk at full height, the walk between (bridge_fade)
                g = FLANK_HALF + wf - np.abs(out - wob)
                sel = inside & (g >= 0.0)
                t_ = np.maximum(land, base_f + hgt * np.clip(g / wf, 0.0, 1.0) * taper)
                probe = (g >= FLANK_HALF + wf - 1.5) & (along >= 0.1) & (along <= 0.9) & (bridge_fade > 0.99)
                put(rec, sel, cone_clip(t_, sel, "up", k_i, base_f), k_i, probe, base_f, bridge=True)
                continue
            # a trench: on a shared side a groove centred on the cell edge; on a free side out from the foot and back up
            shared_ = L in sh_i
            half = min(float(s["width"]) / 2.0 + wf, GROOVE_HALF if shared_ else REACH_MOST / 2.0)
            g = half - np.abs(out - wob - (0.0 if shared_ else half - FOOT_IN))       # >= 0 in the trench, half at its middle
            sel = inside & (g >= 0.0)
            t_ = np.minimum(land, base_f - hgt * np.clip(g / wf, 0.0, 1.0) * taper)
            rec["groove"] = shared_
            bridged = bool(s.get("bridge"))
            rec["bridge"] = bridged
            probe = (g >= half - 1.5) & (along >= 0.2) & (along <= 0.8)
            if bridged:
                probe &= bridge_fade > 0.99
            put(rec, sel, cone_clip(t_, sel, "down", k_i, base_f), k_i, probe, base_f, bridge=bridged)
    return w_out, t_out, recs


def measure(recs, surface, floor_of=None):
    """After the solve: each shape met where the land at its probe stands MET of its height over (under) the floor at its side
    (floor_of(rec), by default the room's plane at the side's middle as tile_targets() read it). The counts by shape; drops the
    probes."""
    floor_of = floor_of or (lambda rec: rec["floor_at_side"])
    import numpy as np
    out = collections.defaultdict(collections.Counter)
    for rec in recs:
        pr = rec.pop("_probe", None)
        if "skipped" in rec:
            out[rec["shape"]]["skipped: " + rec["skipped"].split(":")[0]] += 1
            continue
        if pr is None or not pr.any():
            out[rec["shape"]]["no probe"] += 1
            continue
        got = float(np.median(surface[pr])) - floor_of(rec)
        rec["got"] = round(got, 2)
        ok = got >= MET * rec["height"] if rec["way"] == "up" else got <= -MET * rec["height"]
        out[rec["shape"]]["met" if ok else "unmet"] += 1
    return {k: dict(v) for k, v in sorted(out.items())}
