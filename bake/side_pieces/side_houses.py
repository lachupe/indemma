"""A settlement's own side on the open land (FEAT.271 step 1b, decided by Fable 2026-11-25, option (c); unparked by the user for open-world
settlements only, 2026-11-25: "In the outside world, I'd like not to use kit walls. For the houses we should use some models and proper socketing").

FIX.530 closed a town's side with no way out (MapPresentation.boundary() `town_side`) with a room-high town wall, "its houses' backs": KitFace.of()
gave it cause "building" and the bake laid room-high kit modules there (bake/side_pieces/side_kits.py). On the world's land such a side is never a kit wall now.
KitFace marks the face `town` (a town's side with no roofed room at it); here the bake decides its look, one rule for every such side (decide()):

  1. a wall: a sentence of either room about this side names a wall (city_ring.WALL_NAMED: 1365 Beside Massive Walls, "High walls rise up in the
     north", across 1122 Harlond East Gate): the land's wall course (WALL_COURSE) on the line, no kit. Never the ring's own modules: a ring piece
     stands only on a town's ring (tests/test_place_walls.py ring_inner; s1125t laid them on 1122 S, which no ring holds);
  2. the side's own words name its course (side_compose's `named`: a fence, a hedge, a wall course): that course, as on any side (returns None);
  3. ruins: the town room's words name ruins (13453 Ancient Settlement, "only the rundown ruins of the village remain"): the ruin course;
  4. houses: the town room's words name houses or a village (2744 Witfurrows, "formed by little houses of hobbits"; 110560 "a small elven
     village"): a row of house models along the side on the room's own floor, their fronts to the room, their backs on the side line (lay());
     never in a city (bake/side_pieces/town_houses.py, FEAT.116, ADR 0128: no small cottages in cities), whose side is open;
  5. else open (Fable E1): nothing stands on the side (OPEN, held by the bake so the room's old builders stand down).

The town's ring (bake/side_pieces/city_ring.py, ADR 0127) is untouched: it stands OUT units beyond the outline, so a row of houses on an outline side has the
ring behind its backs (city_ring.plan_ring() keeps a row's pieces and lays the ring under its own key, as behind a building), and an open side has the
ring alone where the town has one. Open places (a balcony, a terrace, a garden: the face's `low`) keep FIX.530's low parapet; a room of a frame
(an instance, a miniature: world["framed"]), a room drawn smaller than its cell and the rooms HELD (Hobbiton, the user's) keep what side_kits gives.

A house is an installed whole model (no door cut: nobody enters a row house; its painted door is shut) by the people the area and the words name
(PICKS): hobbit houses only in the Shire (ADR 0126: never by a word like "hobbit" elsewhere), Dunlending round houses in Dunland, elven or dwarven
by the words, Mannish otherwise; a dwarven place takes the Mannish stand-in (STAND_IN); an elven place takes the elven cottage and the two-storey
elven house (FIX.734, 2026-11-30: ADR 0126's "the spot stays empty until an elvish piece exists" is met; the request building:house-elven-village),
never a Mannish one. Every house
is one size (WIDTH along the side, its own proportions), a stable pick by the side's key (ADR 0133), never more than fit the side with GAP between.
"""
from __future__ import annotations

import json
import os
import re

from bake.room_rules import model_pool

ROW = "town_row"            # decide(): a row of house models or the town wall's modules (record(): a kit record with `row`, laid by lay())
OPEN = "town_open"          # decide() and the side's reason: nothing stands on the side (Fable E1); the bake holds it (side_pieces' `held`)
HOUSES = "houses"
WALL_COURSE = "drystone_wall"    # side_compose.CATALOGUE's wall run: a wall the side's words name, where no ring stands
RUIN_COURSE = "ruined_wall"
HELD_SPACES = ("space:north-farthing-lane",)       # Hobbiton (the user, 2026-11-25: he redoes it; its patch is rejected by hand): its sides stay as they are
WIDTH = 7.2                 # units along the side a house takes (house_spaces.SHARE's hut, 0.45 of a cell): two to a side of one cell
GAP = 0.8                   # units between two houses and, halved, at a side's ends: under side_checks.GAP_MOST
BACK = 0.25                 # units a house's back stands short of the side line (building_fronts.BACK_IN: "literally at the edge")
SINK = 0.15                 # units a house's foot stands under the lowest ground under it (no air under a corner)
FENCE = "fence"             # the course in the corner a perpendicular row's house takes (lay(): a yard fence on the line, no gap)
RUIN_SAID = re.compile(r"\b(?:ruin\w*|rundown|run-down|crumbl\w*|derelict)\b", re.I)
HOUSES_SAID = re.compile(r"\b(?:houses?|homes?|cottages?|dwellings?|smials?|hobbit[- ]holes?|villages?|hamlets?)\b", re.I)
ELVEN_SAID = re.compile(r"\b(?:elven|elvish|elves|elf)\b", re.I)
DWARVEN_SAID = re.compile(r"\b(?:dwarven|dwarvish|dwarves|dwarf)\b", re.I)
PEOPLE_OF_AREA = {"the Shire": "hobbit", "Dunland": "dunland"}      # the area's people first (ADR 0126: hobbits by the Shire only)
# The installed whole models, under assets/ without the extension, each with its door on +Z (tools/house_models.py `turn` 0; data/props/hobbit_holes.json
# `door.front` > 0) and its foot at its origin (side_checks T1 reads the origin: not Timbered_House, centred). Not the two Shire houses whose doorway is
# an open hole (Hobbit_Thatched_Cottage, Hobbit_Small_Hole_A), nor a model with its door cut (meshy-houses: the side kit draws a file's first mesh).
PICKS = {"hobbit": ("town/meshy-shire/Hobbit_Stone_Cottage", "town/meshy-shire/Hobbit_Thatched_House", "town/meshy-shire/Hobbit_Small_Hole_B",
                    "town/meshy-shire/Hobbit_Mossy_House"),
         "dunland": ("props/meshy-next/Dunland_Round_House",),
         "mannish": ("town/meshy-mannish/Tudor_Cottage", "props/meshy-urgent/Village_House_Timber_Mannish"),
         # the elven models whole, their doors shut (the uncut stood files of tools/house_models.py; meshy-houses holds them with the leaf cut)
         "elven": ("town/meshy-elven/Elven_Cottage", "town/meshy-elven/Elven_House")}
STAND_IN = {"dwarven": "mannish"}         # PICKS has a row for every other people


def held_rooms(map_path, overlays_dir):
    """The map ids (str) of the rooms of HELD_SPACES (layout_hand.json `members`, overlay keys), whose sides stay as side_kits gives them."""
    path = os.path.join(overlays_dir, "layout_hand.json")
    if not os.path.exists(path):
        return set()
    with open(path, encoding="utf-8") as handle:
        spaces = json.load(handle).get("spaces") or {}
    members = {k for s in HELD_SPACES for k in (spaces.get(s) or {}).get("members") or ()}
    if not members:
        return set()
    from bake.inputs import pandora_match as pm
    mm = pm.load_mmapper(map_path)
    return {str(i) for i, key in pm.overlay_keys(mm).items() if key in members}


def city_rooms(map_path):
    """The map ids (str) of the rooms of a city (bake/town_houses.cities(): FEAT.116, ADR 0128)."""
    from bake.side_pieces import town_houses
    from bake.inputs import room_reading
    return {str(i) for i in town_houses.cities(room_reading.load(map_path))}


def prepare(world, map_path, overlays_dir, table):
    """world["town_rows"]: the rooms held (held_rooms()), those drawn smaller than their cell (side_small.scales_of()) and a city's (city_rooms()):
    no row there."""
    from bake.side_pieces import side_small
    world["town_rows"] = {"held": held_rooms(map_path, overlays_dir), "small": set(side_small.scales_of(table)), "city": city_rooms(map_path)}


def faces(e):
    return [(k, e.get(k), e.get("kit_" + k)) for k in ("a", "b") if e.get(k)]


def town_side(world, e):
    """Whether closed edge `e` of the world's land is a settlement's own side: every face of it has KitFace's `town` and no `low` (an open place's
    parapet), both rooms are full rooms of the land, none of them held or drawn small, and one is a CITY room (the town's)."""
    if world.get("framed") or e.get("kind") not in ("closed", "void"):
        return False
    rooms, rows = world["rooms"], world.get("town_rows") or {}
    fs = faces(e)
    if not fs or any(rid not in rooms or not f or not f.get("town") or f.get("low") for _, rid, f in fs):
        return False
    if any(rid in (rows.get("held") or ()) or rid in (rows.get("small") or ()) for _, rid, _ in fs):
        return False
    return bool(town_faces(world, e))


def town_faces(world, e):
    """The faces ("a"/"b", room) of `e` whose room is the town's (CITY): the rooms a row of houses stands in."""
    return [(k, rid) for k, rid, f in faces(e) if (world["rooms"].get(rid) or {}).get("terrain") == "CITY"]


def text_of(room):
    return "%s. %s" % (room.get("name") or "", room.get("text") or "")


def what(world, e, named=()):
    """WALL_COURSE, None (the side's own words: `named`, side_compose's), RUIN_COURSE, HOUSES or OPEN for town side `e` (the module's order)."""
    from bake.side_pieces import city_ring as cr
    from bake.coarse_plan import plan_world as pw
    rooms = world["rooms"]
    for k, rid, _ in faces(e):
        side = e.get("dir_" + k) or (pw.OPPOSITE.get(e.get("dir_a")) if k == "b" else e.get("dir_a"))
        if cr.WALL_NAMED.search(pw.side_sentences(cr.COMPOUND_SIDE.sub("corner", rooms[rid].get("text") or ""), side)):
            return WALL_COURSE
    if named:
        return None
    texts = [text_of(rooms[rid]) for _, rid in town_faces(world, e)]
    if any(RUIN_SAID.search(t) for t in texts):
        return RUIN_COURSE
    if any(HOUSES_SAID.search(t) for t in texts) and all(people_of(world, rid) for _, rid in town_faces(world, e)):
        return HOUSES
    return OPEN


def decide(world, e, named=()):
    """side_kits.decide() for every edge but a town side (town_side()), where it is ROW (a row of houses: record()), OPEN, a course side_compose
    lays (WALL_COURSE, RUIN_COURSE) or None (the side's own words: side_compose's named course)."""
    from bake.side_pieces import side_kits as sk
    if not town_side(world, e):
        return sk.decide(world, e)
    got = what(world, e, named)
    return ROW if got == HOUSES else got


def people_of(world, rid):
    """The people whose houses stand in town room `rid` (a key of PICKS): its area's (PEOPLE_OF_AREA), else its words' (elven, dwarven), else
    Mannish; a people with none of its own takes its stand-in (STAND_IN); "" for a city's room (FEAT.116)."""
    if rid in ((world.get("town_rows") or {}).get("city") or ()):
        return ""       # a city's (bake/side_pieces/town_houses.py, ADR 0128): never a row of cottages; its houses are its own rooms, the side open
    text = text_of(world["rooms"].get(rid) or {})
    area = ((world.get("town_edge") or ({}, {}))[0] or {}).get(rid, "")
    who = PEOPLE_OF_AREA.get(area) or ("elven" if ELVEN_SAID.search(text) else "dwarven" if DWARVEN_SAID.search(text) else "mannish")
    return STAND_IN.get(who, who)


def busy(world, e, k, rid):
    """The ends ("lo" at the stretch's start, "hi" at its end) of town face `k` of `e` (room `rid`) that meet a north or south side of the same room
    whose words give it houses too: a north or south row keeps its corners, an east or west one leaves them to it (lay(): a fence there)."""
    from bake.coarse_plan import plan_world as pw
    side = e.get("dir_" + k) or pw.OPPOSITE[e["dir_a"]]
    if side not in ("east", "west") or not HOUSES_SAID.search(text_of(world["rooms"][rid])):
        return []
    rows = (world.get("town_rows") or {}).get("sides") or {}
    p, q = pw.stretch_of(world["rooms"], e)
    out = []
    for other in ("north", "south"):
        if not rows.get((rid, other)):
            continue
        a, b = pw.corners_of(world["rooms"][rid], other)
        line = a[1]
        out += [end for end, pt in (("lo", p), ("hi", q)) if abs(pt[1] - line) < 1e-6 and abs(a[1] - b[1]) < 1e-6]
    return sorted(set(out))


def index(world, edges):
    """world["town_rows"]["sides"]: {(room, side): True} of the town sides of `edges` whose town room's words give them houses (busy())."""
    from bake.coarse_plan import plan_world as pw
    rows = world.setdefault("town_rows", {}).setdefault("sides", {})
    for e in edges:
        if e.get("dir_a") in pw.SIDES and town_side(world, e):
            for k, rid in town_faces(world, e):
                if HOUSES_SAID.search(text_of(world["rooms"][rid])) and not RUIN_SAID.search(text_of(world["rooms"][rid])):
                    rows[(rid, e.get("dir_" + k) or pw.OPPOSITE[e["dir_a"]])] = True


def record(world, e, named=()):
    """The kit record (side_kits.record()) of a ROW side, with its `row`: {"kind": HOUSES, "faces": [{"face", "room",
    "people", "files", "busy"}]}; side_kits.lay() hands it to lay(). The faces' facts are kept whole (the words read stay in the record)."""
    from bake.side_pieces import side_kits as sk
    rec = sk.record(world, e)
    tf = town_faces(world, e)
    rows = []
    for k, rid in tf:
        who = people_of(world, rid)
        picks = sorted(PICKS[who])
        # the row's first house is model_pool.pool_pick()'s, the one pick (FIX.797 step 3c); the rest follow it round its people's set
        start = picks.index(model_pool.pool_pick(picks, "%s|%s" % (e["key"], k)))
        rows.append({"face": k, "room": rid, "people": who, "files": [picks[(start + i) % len(picks)] for i in range(len(picks))],
                     "busy": busy(world, e, k, rid)})
    rec["row"] = {"kind": HOUSES, "faces": rows}
    return rec


def scale_of(file):
    """The uniform scale a house model is drawn at (WIDTH along x) and its (width, height, depth) there."""
    from bake.side_pieces import side_kits as sk
    lo, hi = sk.box(file)
    s = WIDTH / max(hi[0] - lo[0], 0.01)
    return s, (WIDTH, (hi[1] - lo[1]) * s, (hi[2] - lo[2]) * s)


def is_row_piece(p):
    """Whether piece `p` is a house of a row (PICKS): city_ring.plan_ring() keeps such a side's own pieces and stands the ring behind them."""
    return any(str(p.mesh) == "kit:" + f for files in PICKS.values() for f in files)


def lay(P, g, rec, ground, index=None):
    """The pieces of ROW record `rec` on side frame `g` (side_kits.lay() hands them here): each town face's row of houses (houses()); none in an
    exit's way (city_ring.clear())."""
    from bake.side_pieces import city_ring as cr
    row = rec["row"]
    ps = [p for face in row["faces"] for p in houses(P, g, face, ground)]
    ways = [w for w in (P.corridors_near(index, *P.box_of(g)) if index is not None else ()) if w["key"] != g.key]
    return cr.clear(ps, ways, ground)


def slots(length, lo_busy=0.0, hi_busy=0.0):
    """The middles along a side `length` long of the houses of a row (WIDTH each, GAP between, GAP / 2 at the ends), within the span the busy ends
    leave: as many as fit, centred in it. Pure."""
    lo, hi = lo_busy, length - hi_busy
    n = int((hi - lo + 1e-6) // (WIDTH + GAP))
    if n < 1:
        return []
    first = (lo + hi) / 2.0 - (n - 1) * (WIDTH + GAP) / 2.0
    return [first + i * (WIDTH + GAP) for i in range(n)]


def houses(P, g, face, ground):
    """One town face's row: each house WIDTH along the side at its slot, its back BACK short of the line and its front (the model's +Z, its door) to
    the room, its foot under the lowest ground of its footprint and its origin (SINK; side_checks T1: no air under it); a busy end (busy()) leaves
    the corner to the perpendicular row and closes the line there with a yard fence (FENCE, city_ring.lay_course())."""
    import numpy as np
    from bake.side_pieces import city_ring as cr, side_kits as sk
    into = -1.0 if face["face"] == "a" else 1.0                 # g's normal points out of face a's room
    front = (g.nx * into, g.ny * into)
    depth = max(scale_of(f)[1][2] for f in face["files"])
    ends = {"lo": depth + GAP / 2.0 if "lo" in face["busy"] else 0.0, "hi": depth + GAP / 2.0 if "hi" in face["busy"] else 0.0}
    ps = []
    for i, u in enumerate(slots(g.L, ends["lo"], ends["hi"])):
        file = face["files"][i % len(face["files"])]
        s, (w, h, d) = scale_of(file)
        sk.PROPS[file] = round(s, 4)                            # its depth across at the same scale as along (side_kits.table(): drawn in its own colours)
        X, Y = g.xy(u, into * (BACK + d / 2.0))
        p = cr.place(P, g, file, "kit_wall", X, Y, front, (w, h, d), 0.0)
        pts = [g.xy(u + a * w / 2.0, into * (BACK + b * d)) for a in (-1.0, -0.5, 0.0, 0.5, 1.0) for b in (0.0, 0.5, 1.0)] + [(p.x, p.y)]
        p.z = round(p.z + float(np.min(np.asarray(ground.at([q[0] for q in pts], [q[1] for q in pts]), float))) - SINK, 3)
        ps.append(p)
    for end, (a, b) in (("lo", (0.0, ends["lo"])), ("hi", (g.L - ends["hi"], g.L))):
        if ends[end]:
            ps += cr.lay_course(P, {}, g, FENCE, front, 0.0, ground, (g.xy(a, 0.0), g.xy(b, 0.0)))
    return ps
